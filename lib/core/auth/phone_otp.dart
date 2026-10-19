import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// SMS codes for sign-up and password reset, sent and checked by Firebase Phone
/// Auth. The result is a Firebase ID token that our server reads the verified
/// phone number from — the app never signs in to Firebase for anything else.
///
/// Flow: [send] → user types the 6-digit code → [confirm] → ID token.
/// On Android the code can be read automatically: then [send] (or
/// [onAutoVerified], if it happens after the code screen opened) delivers the
/// token without the user typing anything.
class PhoneOtp {
  PhoneOtp._();

  static String? _verificationId;
  static int? _resendToken;
  static String? _phone;

  /// Called when Android reads the SMS by itself after [send] returned.
  static void Function(String idToken)? onAutoVerified;

  /// Sends the SMS to a 10-digit Indian number. Returns an ID token if the number
  /// was verified instantly (no code needed), otherwise null once the SMS is sent.
  /// Throws a user-facing message on failure.
  static Future<String?> send(String phone) async {
    await _ready();
    final sameNumber = _phone == phone;
    _phone = phone;
    final done = Completer<String?>();
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91$phone',
        forceResendingToken: sameNumber ? _resendToken : null,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          try {
            final token = await _exchange(credential);
            if (!done.isCompleted) {
              done.complete(token);
            } else {
              onAutoVerified?.call(token);
            }
          } catch (_) {/* the user can still type the code */}
        },
        verificationFailed: (e) {
          if (!done.isCompleted) done.completeError(message(e));
        },
        codeSent: (verificationId, resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          if (!done.isCompleted) done.complete(null);
        },
        codeAutoRetrievalTimeout: (verificationId) => _verificationId = verificationId,
      );
    } on FirebaseAuthException catch (e) {
      throw message(e);
    }
    return done.future;
  }

  /// Checks the code the user typed; returns the ID token for our server.
  static Future<String> confirm(String code) async {
    final id = _verificationId;
    if (id == null) throw 'Request a new code and try again.';
    try {
      return await _exchange(PhoneAuthProvider.credential(verificationId: id, smsCode: code));
    } on FirebaseAuthException catch (e) {
      throw message(e);
    }
  }

  static Future<String> _exchange(PhoneAuthCredential credential) async {
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    final token = await result.user?.getIdToken();
    await FirebaseAuth.instance.signOut(); // proof only — no Firebase session kept
    if (token == null) throw 'Couldn\'t verify the code. Please try again.';
    return token;
  }

  static Future<void> _ready() async {
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    } catch (_) {
      throw 'SMS verification isn\'t available in this version of the app. Please use your email instead.';
    }
  }

  /// A sentence the user can act on, for any Firebase phone-auth error.
  static String message(Object e) {
    if (e is String) return e;
    final code = e is FirebaseAuthException ? e.code : '';
    return switch (code) {
      'invalid-phone-number' => 'Enter a valid 10-digit mobile number.',
      'invalid-verification-code' => 'That code is wrong. Check the SMS and try again.',
      'session-expired' || 'code-expired' => 'The code has expired. Request a new one.',
      'too-many-requests' => 'Too many attempts from this phone. Please try again later or use email.',
      'quota-exceeded' => 'We can\'t send more SMS right now. Please use email instead.',
      'network-request-failed' => 'You\'re offline. Check your internet connection and try again.',
      'app-not-authorized' || 'missing-client-identifier' || 'operation-not-allowed' || 'invalid-app-credential' =>
        'SMS verification isn\'t set up yet. Please use your email instead.',
      _ => 'Couldn\'t send the SMS code. Please try again or use email.',
    };
  }
}
