import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';
import '../theme/brand.dart';
import '../widgets/brand_widgets.dart';

const kAppKey = 'customer';

/// Where Valley Rush delivers (admin → Settings → Delivery area): a circle around
/// a centre, optionally limited to some PIN codes. The server enforces it; the app
/// checks pins early so nobody is led on about a place we don't deliver to.
class ServiceArea {
  final bool enabled;
  final String name;        // "Bandipora"
  final String centerLabel; // "Bandipora Main Market"
  final double centerLat;
  final double centerLng;
  final double radiusKm;
  final String pincode;     // the centre's PIN, "193502"
  final List<String> pincodes; // when set, addresses must also have one of these
  final String description; // "within 28 km of Bandipora Main Market (PIN 193502)"

  const ServiceArea({
    required this.enabled,
    required this.name,
    required this.centerLabel,
    required this.centerLat,
    required this.centerLng,
    required this.radiusKm,
    required this.pincode,
    required this.pincodes,
    required this.description,
  });

  /// The latest area from the server; null until the app config has loaded.
  static ServiceArea? current;

  static ServiceArea? fromJson(Map<String, dynamic>? j) {
    if (j == null || j['centerLat'] == null) return null;
    return ServiceArea(
      enabled: j['enabled'] != false,
      name: (j['name'] ?? '').toString(),
      centerLabel: (j['centerLabel'] ?? '').toString(),
      centerLat: (j['centerLat'] as num).toDouble(),
      centerLng: (j['centerLng'] as num).toDouble(),
      radiusKm: (j['radiusKm'] as num?)?.toDouble() ?? 0,
      pincode: (j['pincode'] ?? '').toString(),
      pincodes: (j['pincodes'] as List? ?? []).map((e) => e.toString()).toList(),
      description: (j['description'] ?? '').toString(),
    );
  }

  String get radiusText => _num(radiusKm);

  /// "We deliver within 28 km of Bandipora Main Market (PIN 193502)".
  String get promise => 'We deliver $description';

  /// Straight-line km from the centre (same formula as the server).
  double distanceKm(double lat, double lng) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat - centerLat), dLng = rad(lng - centerLng);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(centerLat)) * math.cos(rad(lat)) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Null when we deliver to this pin (and PIN code); otherwise why not.
  /// [pincode] is only checked when an allowed-PIN list is set and the PIN is known.
  String? problem(double lat, double lng, {String? pincode}) {
    if (!enabled) return null;
    final km = distanceKm(lat, lng);
    if (km > radiusKm) {
      return "Sorry, we don't deliver here yet. Valley Rush currently delivers within $radiusText km of "
          '$centerLabel, and this location is ${_num((km * 10).round() / 10)} km away.';
    }
    final pin = pincode?.trim() ?? '';
    if (pincodes.isNotEmpty && pin.isNotEmpty && !pincodes.contains(pin)) {
      return "Sorry, we don't deliver to PIN $pin yet. Valley Rush currently delivers to PIN ${pincodes.join(', ')}.";
    }
    return null;
  }

  static String formatKm(double v) => _num(v);

  static String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

/// Release gates and commerce switches from /api/public/app-config.
class AppConfig {
  final String minVersion;
  final String latestVersion;
  final String androidUrl;
  final String iosUrl;
  final bool maintenance;
  final String maintenanceMessage;
  final bool codEnabled;
  final double codMaxAmount;
  /// Online payment at checkout; off until the payment gateway is live (cash on delivery only).
  final bool onlinePaymentsEnabled;
  final String paymentGateway; // CASHFREE | DEV
  final String paymentEnvironment; // SANDBOX | PRODUCTION | DEV
  final String currentVersion;

  const AppConfig({
    required this.minVersion,
    required this.latestVersion,
    required this.androidUrl,
    required this.iosUrl,
    required this.maintenance,
    required this.maintenanceMessage,
    required this.codEnabled,
    required this.codMaxAmount,
    this.onlinePaymentsEnabled = false,
    required this.paymentGateway,
    required this.paymentEnvironment,
    required this.currentVersion,
  });

  bool get mustUpdate => compareVersions(currentVersion, minVersion) < 0;
  bool get canUpdate => compareVersions(currentVersion, latestVersion) < 0;
  String get storeUrl => Platform.isIOS ? iosUrl : androidUrl;

  /// -1 if a < b, 0 if equal, 1 if a > b (numeric, dot-separated).
  static int compareVersions(String a, String b) {
    List<int> p(String v) => v.split('+').first.split('.').map((x) => int.tryParse(x) ?? 0).toList();
    final x = p(a), y = p(b);
    for (var i = 0; i < 3; i++) {
      final xi = i < x.length ? x[i] : 0, yi = i < y.length ? y[i] : 0;
      if (xi != yi) return xi < yi ? -1 : 1;
    }
    return 0;
  }
}

final appConfigProvider = FutureProvider<AppConfig?>((ref) async {
  final info = await PackageInfo.fromPlatform();
  try {
    final res = await ApiClient.dio.get('/api/public/app-config', queryParameters: {'app': kAppKey});
    final j = res.data as Map<String, dynamic>;
    final c = (j['commerce'] as Map?)?.cast<String, dynamic>() ?? {};
    ServiceArea.current = ServiceArea.fromJson((j['serviceArea'] as Map?)?.cast<String, dynamic>());
    return AppConfig(
      minVersion: (j['minVersion'] ?? '0.0.0').toString(),
      latestVersion: (j['latestVersion'] ?? '0.0.0').toString(),
      androidUrl: (j['androidUrl'] ?? '').toString(),
      iosUrl: (j['iosUrl'] ?? '').toString(),
      maintenance: j['maintenance'] == true,
      maintenanceMessage: (j['maintenanceMessage'] ?? '').toString(),
      codEnabled: c['codEnabled'] != false,
      codMaxAmount: (c['codMaxAmount'] as num?)?.toDouble() ?? 5000,
      onlinePaymentsEnabled: c['onlinePaymentsEnabled'] == true,
      paymentGateway: (c['paymentGateway'] ?? 'DEV').toString(),
      paymentEnvironment: (c['paymentEnvironment'] ?? 'DEV').toString(),
      currentVersion: info.version,
    );
  } catch (_) {
    // Offline or server down: don't block the app; screens show their own errors.
    return null;
  }
});

/// Wraps the app: blocks it for maintenance or an outdated version.
class AppGate extends ConsumerWidget {
  final Widget child;
  const AppGate({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = ref.watch(appConfigProvider).valueOrNull;
    if (cfg != null && cfg.maintenance) {
      return _GateScreen(
        icon: Icons.construction_rounded,
        title: "We'll be right back",
        message: cfg.maintenanceMessage,
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(appConfigProvider),
      );
    }
    if (cfg != null && cfg.mustUpdate) {
      return _GateScreen(
        icon: Icons.system_update_rounded,
        title: 'Update required',
        message: 'This version of Valley Rush is no longer supported. Update to keep shopping — it only takes a minute.',
        actionLabel: 'Update now',
        onAction: cfg.storeUrl.isEmpty
            ? null
            : () => launchUrl(Uri.parse(cfg.storeUrl), mode: LaunchMode.externalApplication),
      );
    }
    return child;
  }
}

class _GateScreen extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;
  const _GateScreen({required this.icon, required this.title, required this.message, required this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(children: [
              const SizedBox(height: 12),
              const VrLogo(height: 30),
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
                child: Icon(icon, size: 44, color: Brand.violet),
              ),
              const SizedBox(height: 22),
              Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 14.5, height: 1.5)),
              const Spacer(),
              GradientButton(label: actionLabel, onPressed: onAction),
            ]),
          ),
        ),
      );
}
