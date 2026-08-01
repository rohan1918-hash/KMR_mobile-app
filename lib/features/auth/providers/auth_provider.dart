import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../models/auth_models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/storage/token_storage.dart';
import '../../notifications/services/notification_service.dart';

class AuthNotifier extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    final token = await TokenStorage.getToken();
    if (token == null) return null;
    final user = await TokenStorage.getUser();
    if (user['email'] == null) return null;
    return AuthUser(
      name:  user['name']  ?? '',
      email: user['email'] ?? '',
      role:  user['role']  ?? 'CUSTOMER',
    );
  }

  // ── OTP ──────────────────────────────────────────────────────

  Future<void> sendOtp(String phone) async {
    try {
      await ApiClient.dio.post(ApiConstants.sendOtp, data: {'phone': phone});
    } on DioException catch (e) {
      throw _parseError(e);
    }
  }

  Future<void> verifyOtp(String phone, String otp) async {
    try {
      await ApiClient.dio.post(ApiConstants.verifyOtp, data: {
        'phone': phone,
        'otp': otp,
      });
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
      String name, String email, String password, String phone) async {
    state = const AsyncValue.loading();
    try {
      final res = await ApiClient.dio.post(ApiConstants.register, data: {
        'name':     name,
        'email':    email,
        'password': password,
        'phone':    phone,
      });
      final auth = AuthResponse.fromJson(res.data as Map<String, dynamic>);
      await TokenStorage.save(
        token: auth.token,
        name:  auth.name,
        email: auth.email,
        role:  auth.role,
      );
      state = AsyncValue.data(
          AuthUser(name: auth.name, email: auth.email, role: auth.role));
      NotificationService.syncToken();
    } on DioException catch (e) {
      final msg = _parseError(e);
      state = AsyncValue.error(msg, StackTrace.current);
      throw msg;
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final res = await ApiClient.dio.post(ApiConstants.login, data: {
        'email': email,
        'password': password,
      });
      final auth = AuthResponse.fromJson(res.data as Map<String, dynamic>);
      await TokenStorage.save(
        token: auth.token,
        name:  auth.name,
        email: auth.email,
        role:  auth.role,
      );
      state = AsyncValue.data(
          AuthUser(name: auth.name, email: auth.email, role: auth.role));
      NotificationService.syncToken();
    } on DioException catch (e) {
      final msg = _parseError(e);
      state = AsyncValue.error(msg, StackTrace.current);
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

  String _parseError(DioException e) {
    if (e.response?.data is Map) {
      return (e.response!.data['message'] ??
              e.response!.data['error'] ??
              'Something went wrong')
          .toString();
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Check your network.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Cannot reach server. Is it running?';
    }
    return e.message ?? 'Something went wrong';
  }
}

final authProvider =
    AsyncNotifierProvider<AuthNotifier, AuthUser?>(() => AuthNotifier());
