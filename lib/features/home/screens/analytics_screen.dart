import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/brand.dart';
import '../../auth/providers/home_provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final async = ref.watch(analyticsProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(analyticsProvider),
          ),
        ],
      ),
      body: VrConstrained(
        maxWidth: 820,
        child: async.view(
          loading: () => const VrProductGridSkeleton(count: 4, cardHeight: 144),
          error: (e, _) => ErrorView(error: e, title: "Couldn't load analytics", onRetry: () => ref.invalidate(analyticsProvider)),
          data: (data) => RefreshIndicator(
            onRefresh: () async => ref.invalidate(analyticsProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Role badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.accentTile,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.accentLine),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.verified_user_rounded, color: c.accent, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${data.role} VIEW',
                        style: TextStyle(
                          color: c.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Stat grid
                LayoutBuilder(
                  builder: (_, constraints) => GridView.count(
                    crossAxisCount: vrGridColumns(constraints.maxWidth, min: 2, max: 3),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    children: [
                      _StatCard(
                        label: 'Active Products',
                        value: '${data.totalProducts}',
                        icon: Icons.inventory_2_outlined,
                        color: const Color(0xFF2196F3),
                      ),
                      _StatCard(
                        label: 'Categories',
                        value: '${data.totalCategories}',
                        icon: Icons.category_outlined,
                        color: c.accent,
                      ),
                      _StatCard(
                        label: 'Active Shops',
                        value: '${data.totalShops}',
                        icon: Icons.store_outlined,
                        color: Brand.success,
                      ),
                      if (data.totalUsers >= 0)
                        _StatCard(
                          label: 'Registered Users',
                          value: '${data.totalUsers}',
                          icon: Icons.people_outline_rounded,
                          color: c.accentDeep,
                        ),
                      _StatCard(
                        label: 'Total Orders',
                        value: '${data.totalOrders}',
                        icon: Icons.receipt_long_outlined,
                        color: const Color(0xFFEA580C),
                      ),
                      _StatCard(
                        label: 'Revenue',
                        value: data.totalRevenue > 0
                            ? '₹${_rupee.format(data.totalRevenue.round())}'
                            : '—',
                        icon: Icons.currency_rupee_rounded,
                        color: Brand.success,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.ink, letterSpacing: -0.3),
              ),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontSize: 11.5, color: c.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
