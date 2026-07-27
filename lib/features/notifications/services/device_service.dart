import 'dart:io' show Platform;

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';

/// Registers the device's push token with the backend so the user can receive
/// order notifications.
///
/// The token itself comes from FCM (firebase_messaging). That plugin is added
/// once the Firebase project + google-services.json / GoogleService-Info.plist
/// are in place (see backend docs/INTEGRATIONS.md §4). Until then, call
/// [register] with a token from whatever source you wire up; the backend side
/// (POST /api/devices/token) is already live.
class DeviceService {
  const DeviceService._();

  static Future<void> register(String token) async {
    if (token.isEmpty) return;
    final platform = Platform.isIOS ? 'IOS' : 'ANDROID';
    try {
      await ApiClient.dio.post(ApiConstants.deviceToken,
          data: {'token': token, 'platform': platform});
    } catch (_) {
      // Non-critical: retried on next app launch.
    }
  }

  static Future<void> unregister(String token) async {
    if (token.isEmpty) return;
    try {
      await ApiClient.dio
          .delete(ApiConstants.deviceToken, data: {'token': token});
    } catch (_) {}
  }
}
