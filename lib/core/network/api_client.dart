import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../constants/api_constants.dart';
import '../storage/token_storage.dart';
import 'session_events.dart';

class ApiClient {
  ApiClient._();

  /// Identifies this app to the server (sessions, "use the right app" check).
  static const client = 'customer';

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    headers: {'Content-Type': 'application/json', 'X-Client': client},
  ))
    ..interceptors.add(_AuthInterceptor());

  static Dio get dio => _dio;

  static String? _device;

  /// "Pixel 8 · Android 15 · v1.0.0 (12)" — shown in the signed-in devices list.
  static Future<String> deviceLabel() async {
    if (_device != null) return _device!;
    var label = Platform.operatingSystem;
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        label = '${a.manufacturer} ${a.model} · Android ${a.version.release}';
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        label = '${i.utsname.machine} · iOS ${i.systemVersion}';
      }
    } catch (_) {}
    try {
      final p = await PackageInfo.fromPlatform();
      label = '$label · v${p.version} (${p.buildNumber})';
    } catch (_) {}
    return _device = label;
  }
}

/// Paths where a 401 means "wrong password" etc., not "session over".
const _authPaths = [
  '/api/auth/login',
  '/api/auth/register',
  '/api/auth/logout',
  '/api/auth/forgot-password',
  '/api/auth/reset-password',
];

class _AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await TokenStorage.getToken();
    if (token != null && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['X-Device'] ??= await ApiClient.deviceLabel();
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final status = err.response?.statusCode;
    final sentToken = err.requestOptions.headers['Authorization'] != null;
    final isAuthCall = _authPaths.any((p) => err.requestOptions.path.endsWith(p));
    final data = err.response?.data;
    final code = data is Map ? data['code']?.toString() : null;
    final message = data is Map ? data['message']?.toString() : null;

    if (sentToken && !isAuthCall) {
      if (status == 401) {
        await TokenStorage.clear();
        SessionEvents.ended(message ?? 'Your session has expired. Please sign in again.');
      } else if (status == 403 && code == 'ACCOUNT_BLOCKED') {
        await TokenStorage.clear();
        SessionEvents.ended(message ?? 'Your account has been blocked. Please contact support.');
      }
    }
    handler.next(err);
  }
}
