import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../models/auth_models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/network/api_error.dart';
import '../../../core/auth/phone_otp.dart';
import '../../notifications/services/notification_service.dart';

class AuthNotifier extends AsyncNotifier<AuthUser?> {
  /// Message for the login screen after a session ended (shown once).
  String? endedMessage;

  @override
  Future<AuthUser?> build() async {
    final token = await TokenStorage.getToken();
    if (token == null) return null;
    final user = await TokenStorage.getUser();
    if (user['email'] == null) return null;
    final expiry = await TokenStorage.expiresAt();
    if (expiry != null && expiry.isBefore(DateTime.now().toUtc())) {
      await TokenStorage.clear();
      endedMessage = 'Your session has expired. Please sign in again.';
      return null;
    }
    // Renew the session in the background: active users stay signed in.
    Future.microtask(refreshSession);
    // Make sure this phone is registered for order alerts (tokens can change).
    Future.microtask(NotificationService.syncToken);
    return AuthUser(
      name:  user['name']  ?? '',
      email: user['email'] ?? '',
      role:  user['role']  ?? 'CUSTOMER',
    );
  }

  /// Slide the session forward (server gives a fresh 30-day token). Called at
  /// launch and when the app returns to the foreground. Offline? Try later.
  /// A 401 here is handled by the API client (signs out to the login screen).
  Future<void> refreshSession({bool force = false}) async {
    if (await TokenStorage.getToken() == null) return;
    final last = await TokenStorage.lastRefreshed();
    if (!force && last != null && DateTime.now().toUtc().difference(last) < const Duration(hours: 6)) return;
    try {
      final res = await ApiClient.dio.post('/api/auth/refresh');
      final auth = AuthResponse.fromJson(res.data as Map<String, dynamic>);
      await TokenStorage.updateToken(auth.token, auth.expiresAt);
    } catch (_) {
      // Network trouble: keep the current session and retry next time.
    }
  }

  /// The server ended the session. Clear everything local; the app shell
  /// navigates to the login screen and shows [message].
  Future<void> sessionEnded(String message) async {
    endedMessage = message;
    await NotificationService.clear();
    await TokenStorage.clear();
    state = const AsyncValue.data(null);
  }

  // ── Sign-up checks & SMS codes (Firebase Phone Auth) ─────────

  /// Before sending any code: are this email and phone free to sign up with?
  Future<void> signupCheck(String email, String phone) async {
    try {
      await ApiClient.dio.post(ApiConstants.signupCheck, data: {'email': email, 'phone': phone});
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  /// Sends the SMS code. Returns an ID token if the phone was verified instantly.
  Future<String?> sendOtp(String phone) => PhoneOtp.send(phone);

  /// Checks the SMS code and tells the server the number is verified.
  Future<void> verifyOtp(String phone, String otp) async {
    await verifyPhoneToken(await PhoneOtp.confirm(otp));
  }

  /// The phone was verified (typed code or read automatically): tell the server.
  Future<void> verifyPhoneToken(String idToken) async {
    try {
      await ApiClient.dio.post(ApiConstants.verifyPhone, data: {'idToken': idToken});
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  // ── Email verification ───────────────────────────────────────

  Future<void> sendEmailOtp(String email) async {
    try {
      await ApiClient.dio.post(ApiConstants.sendEmailOtp, data: {'email': email});
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  Future<void> verifyEmailOtp(String email, String otp) async {
    try {
      await ApiClient.dio.post(ApiConstants.verifyEmailOtp, data: {
        'email': email,
        'otp': otp,
      });
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  // ── Forgot / reset password ──────────────────────────────────

  Future<String> forgotPassword(String identifier) async {
    try {
      final res = await ApiClient.dio.post(ApiConstants.forgotPassword,
          data: {'identifier': identifier});
      return (res.data as Map)['message']?.toString() ??
          'If an account exists, a reset code has been sent.';
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  /// Reset after verifying the account's phone number by SMS.
  Future<void> resetPasswordWithPhone(String idToken, String newPassword) async {
    try {
      await ApiClient.dio.post(ApiConstants.resetPassword, data: {
        'phoneToken': idToken,
        'newPassword': newPassword,
      });
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  Future<void> resetPassword(String identifier, String otp, String newPassword) async {
    try {
      await ApiClient.dio.post(ApiConstants.resetPassword, data: {
        'identifier': identifier,
        'otp': otp,
        'newPassword': newPassword,
      });
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  // ── Auth ─────────────────────────────────────────────────────

  Future<void> register(
      String name, String email, String password, String phone, {bool acceptTerms = false}) async {
    state = const AsyncValue.loading();
    try {
      final res = await ApiClient.dio.post(ApiConstants.register, data: {
        'name':     name,
        'email':    email,
        'password': password,
        'phone':    phone,
        'acceptTerms': acceptTerms,
      });
      final auth = AuthResponse.fromJson(res.data as Map<String, dynamic>);
      await TokenStorage.save(
        token: auth.token,
        name:  auth.name,
        email: auth.email,
        role:  auth.role,
        expiresAt: auth.expiresAt,
      );
      endedMessage = null;
      state = AsyncValue.data(
          AuthUser(name: auth.name, email: auth.email, role: auth.role));
      NotificationService.syncToken();
    } catch (e) {
      // Any failure (network, storage, bad data) leaves the user signed out
      // on the form with a readable message — never a stuck spinner.
      final msg = apiMessage(e);
      state = const AsyncValue.data(null);
      throw msg;
    }
  }

  /// [identifier] is the email or the 10-digit mobile number.
  Future<void> login(String identifier, String password) async {
    state = const AsyncValue.loading();
    try {
      final res = await ApiClient.dio.post(ApiConstants.login, data: {
        'identifier': identifier,
        'password': password,
      });
      final auth = AuthResponse.fromJson(res.data as Map<String, dynamic>);
      await TokenStorage.save(
        token: auth.token,
        name:  auth.name,
        email: auth.email,
        role:  auth.role,
        expiresAt: auth.expiresAt,
      );
      endedMessage = null;
      state = AsyncValue.data(
          AuthUser(name: auth.name, email: auth.email, role: auth.role));
      NotificationService.syncToken();
    } catch (e) {
      // Any failure (network, storage, bad data) leaves the user signed out
      // on the form with a readable message — never a stuck spinner.
      final msg = apiMessage(e);
      state = const AsyncValue.data(null);
      throw msg;
    }
  }

  Future<void> logout() async {
    final token = await TokenStorage.getToken();
    if (token != null) {
      try {
        await ApiClient.dio.post(
          ApiConstants.logout,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } catch (_) {}
    }
    await NotificationService.clear();
    await TokenStorage.clear();
    state = const AsyncValue.data(null);
  }

  // ── Helpers ──────────────────────────────────────────────────

  String _parseError(DioException e) => apiMessage(e);
}

final authProvider =
    AsyncNotifierProvider<AuthNotifier, AuthUser?>(() => AuthNotifier());
