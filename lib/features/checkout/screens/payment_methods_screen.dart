import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../address/area_gate.dart';
import '../../cart/screens/cart_screen.dart';

/// Displays live payment options supported by the Valley Rush backend
/// (`appConfigProvider`) without storing or fabricating local card credentials.
class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final async = ref.watch(appConfigProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Payment Methods')),
      body: VrConstrained(
        maxWidth: 680,
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(appConfigProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              // Obsidian & Golden Saffron security banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: Brand.hero,
                  borderRadius: BorderRadius.circular(Brand.radiusLg),
                  border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Brand.saffron.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.4)),
                      ),
                      child: const Icon(Icons.verified_user_outlined, color: Brand.saffronLight, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Protected Checkout',
                            style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Select your preferred payment method at checkout. Card and UPI credentials are never stored locally on this device.',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              Text(
                'SUPPORTED AT CHECKOUT',
                style: TextStyle(fontSize: 11.5, letterSpacing: 1.1, fontWeight: FontWeight.w700, color: c.muted),
              ),
              const SizedBox(height: 10),

              async.when(
                loading: () => const Column(
                  children: [
                    VrShimmer(child: VrSkeletonBox(height: 86, radius: 16)),
                    SizedBox(height: 10),
                    VrShimmer(child: VrSkeletonBox(height: 86, radius: 16)),
                  ],
                ),
                error: (_, _) => _FallbackMethods(onRetry: () => ref.invalidate(appConfigProvider)),
                data: (cfg) {
                  if (cfg == null) {
                    return _FallbackMethods(onRetry: () => ref.invalidate(appConfigProvider));
                  }
                  final gatewayName = cfg.paymentGateway.toUpperCase().contains('CASHFREE')
                      ? 'Cashfree Secure'
                      : cfg.paymentGateway;
                  return Column(
                    children: [
                      _MethodCard(
                        icon: Icons.payments_outlined,
                        title: 'Cash on Delivery (COD)',
                        subtitle: cfg.codEnabled
                            ? (cfg.codMaxAmount > 0
                                ? 'Pay by cash or UPI when your order arrives · Up to ${rupees(cfg.codMaxAmount)}'
                                : 'Pay when your order arrives at your doorstep')
                            : 'Currently unavailable for new orders',
                        badgeLabel: cfg.codEnabled ? 'Available' : 'Unavailable',
                        available: cfg.codEnabled,
                      ),
                      const SizedBox(height: 10),
                      _MethodCard(
                        icon: Icons.qr_code_2_rounded,
                        title: 'UPI, Cards, Netbanking & Wallets',
                        subtitle: cfg.onlinePaymentsEnabled
                            ? 'Instant checkout via $gatewayName (UPI ID, QR, RuPay/Visa/Mastercard)'
                            : 'Online checkout is temporarily disabled; use Cash on Delivery at checkout',
                        badgeLabel: cfg.onlinePaymentsEnabled ? 'Available' : 'Paused',
                        available: cfg.onlinePaymentsEnabled,
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 18),
              NoticeBox(
                icon: Icons.info_outline_rounded,
                fg: c.accentDeep,
                bg: c.accentSoft,
                text: 'Payment availability depends on live store rules and order total. Exact options appear in Checkout before placing an order.',
              ),
              const SizedBox(height: 22),
              GradientButton(
                label: 'Open Shopping Cart',
                leadingIcon: Icons.shopping_bag_outlined,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AreaGate(child: CartScreen())),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final bool available;

  const _MethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.available,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: available ? c.accentTile : c.surface,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: available ? c.accentLine : c.line),
            ),
            child: Icon(icon, color: available ? c.accent : c.muted, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(
                      label: badgeLabel,
                      fg: available ? Brand.success : c.muted,
                      bg: available ? c.successBg : c.surface,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackMethods extends StatelessWidget {
  final VoidCallback onRetry;
  const _FallbackMethods({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_off_rounded, color: c.muted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Live payment configuration could not be loaded right now.',
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.ink, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Available payment options (Cash on Delivery and supported online methods) are always verified live when you proceed to Checkout.',
            style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.45),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry loading options'),
          ),
        ],
      ),
    );
  }
}
