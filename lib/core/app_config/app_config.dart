import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';
import '../theme/brand.dart';
import '../widgets/brand_widgets.dart';

const kAppKey = 'customer';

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
