import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'device_service.dart';

/// Background/terminated messages are delivered by the OS automatically when the
/// payload carries a `notification` block (our backend sends one). This handler
/// just needs to exist and be a top-level function.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  // Nothing to do — the system tray notification is shown by FCM.
}

/// Firebase Cloud Messaging setup + token registration.
class NotificationService {
  const NotificationService._();

  static bool _ready = false;

  /// An order whose push alert the customer tapped in the notification bar; the
  /// home screen opens it (and clears this) as soon as it is on screen.
  static final pendingOrder = ValueNotifier<int?>(null);

  static int? _orderOf(RemoteMessage? m) {
    if (m == null || m.data['type'] != 'order') return null;
    return int.tryParse('${m.data['refId'] ?? ''}');
  }

  /// Initialise Firebase and request permission. Safe to call once at startup;
  /// no-ops (and never throws) if Firebase isn't configured on the platform.
  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
      // Re-register whenever FCM rotates the token.
      messaging.onTokenRefresh.listen(DeviceService.register);
      // Tapping an order alert opens that order: from a closed app, or from the background.
      pendingOrder.value = _orderOf(await messaging.getInitialMessage());
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        final id = _orderOf(m);
        if (id != null) pendingOrder.value = id;
      });
      _ready = true;
    } catch (e) {
      debugPrint('FCM init skipped: $e');
    }
  }

  /// Fetch the current token and register it with the backend. Call after the
  /// user is authenticated (the endpoint requires a logged-in user).
  static Future<void> syncToken() async {
    if (!_ready) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await DeviceService.register(token);
    } catch (e) {
      debugPrint('FCM token sync failed: $e');
    }
  }

  /// Remove this device's token on sign-out.
  static Future<void> clear() async {
    if (!_ready) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await DeviceService.unregister(token);
    } catch (_) {}
  }
}
