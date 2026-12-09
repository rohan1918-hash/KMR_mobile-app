import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../home/screens/home_screen.dart';
import '../models/order_model.dart';
import '../providers/orders_provider.dart';
import 'order_detail_screen.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

/// Maps an order status to a display label + color. Shared with the detail screen.
({String label, Color color}) statusChip(String status) {
  switch (status) {
    case 'DELIVERED':
      return (label: 'Delivered', color: Brand.success);
    case 'CANCELLED':
      return (label: 'Cancelled', color: Brand.danger);
    case 'OUT_FOR_DELIVERY':
      return (label: 'Out for delivery', color: Brand.info);
    case 'SHIPPED':
      return (label: 'Packed', color: Brand.info);
    case 'CONFIRMED':
      return (label: 'Confirmed', color: Brand.saffronDeep);
    default:
      return (label: 'Placed', color: Brand.saffronDeep);
  }
}

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final async = ref.watch(ordersProvider);

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('My Orders')),
      body: async.view(
        loading: () => const VrListSkeleton(count: 5, itemHeight: 112),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load your orders", onRetry: () => ref.invalidate(ordersProvider)),
        data: (orders) {
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'When you place an order, you can track every step right here.',
              actionLabel: 'Start shopping',
              onAction: () => goShopping(context, ref),
            );
          }
          return RefreshIndicator(
            color: c.accent,
            onRefresh: () => ref.read(ordersProvider.notifier).refresh(),
            child: VrConstrained(
              maxWidth: 760,
              child: ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _OrderTile(order: orders[i]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final OrderSummary order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final date = order.createdAt == null ? '' : DateFormat('d MMM yyyy, h:mm a').format(DateTime.parse(order.createdAt!).toLocal());
    final awaitingPayment =
        order.paymentMethod == 'ONLINE' && order.status == 'PLACED' && (order.paymentStatus == 'PENDING' || order.paymentStatus == 'FAILED');
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        VrImage(
          url: order.firstItemImage,
          width: 64,
          height: 64,
          fit: BoxFit.cover,
          radius: 12,
          fallbackIcon: Icons.shopping_bag_outlined,
          fallbackSize: 26,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(order.shopName ?? 'Order #${order.orderNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: c.ink)),
              ),
              Text('₹${_rupee.format(order.totalAmount.round())}',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: c.ink)),
            ]),
            const SizedBox(height: 3),
            Text('#${order.orderNumber} · ${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 12, color: c.muted)),
            Text(date, style: TextStyle(fontSize: 12, color: c.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (awaitingPayment)
                StatusPill(label: 'Payment due', fg: Brand.warning, bg: c.warningBg, icon: Icons.schedule_rounded)
              else
                StatusPill.forOrder(order.status),
              if (order.refundStatus == 'PENDING')
                StatusPill(label: 'Refund in progress', fg: Brand.info, bg: c.infoBg)
              else if (order.refundStatus == 'SUCCESS')
                StatusPill(label: 'Refunded', fg: Brand.success, bg: c.successBg),
            ]),
          ]),
        ),
      ]),
    );
  }
}
