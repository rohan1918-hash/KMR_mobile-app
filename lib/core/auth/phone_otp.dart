import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// SMS codes for sign-up and password reset, sent and checked by Firebase Phone
/// Auth. The result is a Firebase ID token that our server reads the verified
/// phone number from — the app never signs in to Firebase for anything else.
///
/// Flow: [send] → user types the 6-digit code → [confirm] → ID token.
/// On Android the code can be read automatically (a second or two after the SMS
/// arrives). Firebase then uses the code up itself, so typing it afterwards would
/// fail with "expired": we keep that result ([autoToken]) and [confirm] returns it
/// instead of asking Firebase again. A screen that is open gets it at once
/// through [listen].
class PhoneOtp {
  PhoneOtp._();

  static String? _verificationId;
  static int? _resendToken;
  static String? _phone;

  /// The ID token from Android's automatic check of the latest code, if any.
  static String? get autoToken => _autoToken;
  static String? _autoToken;
  /// The automatic check while it is still talking to Firebase.
  static Future<String?>? _autoPending;

  static void Function(String idToken)? _listener;

  /// [onVerified] runs when Android verifies the number by itself. One screen
  /// listens at a time; the newest one wins.
  static void listen(void Function(String idToken) onVerified) => _listener = onVerified;

  /// Stops [onVerified] only — never a listener a newer screen has set (a screen
  /// that is replaced closes after its successor has opened).
  static void unlisten(void Function(String idToken) onVerified) {
    if (identical(_listener, onVerified)) _listener = null;
  }

  /// Sends the SMS to a 10-digit Indian number. Returns an ID token if the number
  /// was verified instantly (no code needed), otherwise null once the SMS is sent.
  /// Throws a user-facing message on failure.
  static Future<String?> send(String phone) async {
    await _ready();
    final sameNumber = _phone == phone;
    _phone = phone;
    _autoToken = null;
    _autoPending = null;
    final done = Completer<String?>();
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91$phone',
        forceResendingToken: sameNumber ? _resendToken : null,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          final pending = _exchange(credential).then<String?>((t) => t, onError: (_) => null);
          _autoPending = pending;
          final token = await pending;
          if (token == null || !identical(_autoPending, pending)) return; // failed, or a newer code was sent
          _autoVerified(token, done);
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

  static void _autoVerified(String token, Completer<String?>? done) {
    _autoToken = token;
    if (done != null && !done.isCompleted) {
      done.complete(token);
    } else {
      _listener?.call(token);
    }
  }

  /// Tests: Android read the SMS and Firebase verified the number by itself.
  @visibleForTesting
  static void debugAutoVerified(String token) => _autoVerified(token, null);

  /// Tests: forget any code sent before.
  @visibleForTesting
  static void debugReset() {
    _autoToken = null;
    _autoPending = null;
    _verificationId = null;
    _listener = null;
  }

  /// Checks the code the user typed; returns the ID token for our server.
  static Future<String> confirm(String code) async {
    // Android may already have checked this code by itself (which uses it up).
    final auto = _autoToken ?? await _autoPending;
    if (auto != null) return auto;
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
      throw 'SMS codes aren\'t available in this version of the app yet (no Firebase config). Please contact Valley Rush support.';
    }
  }

  /// A sentence the user can act on, for any Firebase phone-auth error. Setup
  /// problems include Firebase's code so support can tell what to fix.
  static String message(Object e) {
    if (e is String) return e;
    final code = e is FirebaseAuthException ? e.code : '';
    return switch (code) {
      'invalid-phone-number' => 'Enter a valid 10-digit mobile number.',
      'invalid-verification-code' => 'That code is wrong. Check the SMS and try again.',
      'session-expired' || 'code-expired' => 'The code has expired. Request a new one.',
      'too-many-requests' => 'Too many attempts from this phone. Please try again later.',
      'quota-exceeded' => 'We can\'t send more SMS codes right now. Please try again later.',
      'network-request-failed' => 'You\'re offline. Check your internet connection and try again.',
      'app-not-authorized' || 'missing-client-identifier' || 'operation-not-allowed' || 'invalid-app-credential' =>
        'SMS codes aren\'t available in this version of the app yet ($code). Please contact Valley Rush support.',
      _ => 'Couldn\'t send the SMS code${code.isEmpty ? '' : ' ($code)'}. Please try again.',
    };
  }
}
