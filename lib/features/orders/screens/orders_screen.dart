import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/order_model.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../providers/orders_provider.dart';
import 'order_detail_screen.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

/// Maps an order status to a display label + color. Shared with the detail screen.
({String label, Color color}) statusChip(String status) {
  switch (status) {
    case 'DELIVERED':
      return (label: 'Delivered', color: AppColors.success);
    case 'CANCELLED':
      return (label: 'Cancelled', color: AppColors.error);
    case 'OUT_FOR_DELIVERY':
      return (label: 'Out for delivery', color: AppColors.blue);
    case 'SHIPPED':
      return (label: 'Packed', color: AppColors.blue);
    case 'CONFIRMED':
      return (label: 'Confirmed', color: AppColors.primary);
    default:
      return (label: 'Placed', color: AppColors.primary);
  }
}

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ordersProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('My Orders',
            style: TextStyle(color: AppColors.textDark, fontSize: 18)),
      ),
      body: async.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_outlined, size: 48, color: AppColors.textGrey),
              const SizedBox(height: 12),
              ElevatedButton(
                  onPressed: () => ref.invalidate(ordersProvider),
                  child: const Text('Retry')),
            ],
          ),
        ),
        data: (orders) {
          if (orders.isEmpty) return const _NoOrders();
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.read(ordersProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _OrderTile(order: orders[i]),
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
    final date = order.createdAt == null
        ? ''
        : DateFormat('d MMM yyyy, h:mm a').format(DateTime.parse(order.createdAt!).toLocal());
    final awaitingPayment = order.paymentMethod == 'ONLINE' &&
        order.status == 'PLACED' && (order.paymentStatus == 'PENDING' || order.paymentStatus == 'FAILED');
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(12)),
          clipBehavior: Clip.antiAlias,
          child: order.firstItemImage == null
              ? const Icon(Icons.shopping_bag_outlined, color: AppColors.primary)
              : CachedNetworkImage(imageUrl: order.firstItemImage!, fit: BoxFit.cover,
                  errorWidget: (_, _, _) => const Icon(Icons.shopping_bag_outlined, color: AppColors.primary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(order.shopName ?? 'Order #${order.orderNumber}',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              Text('₹${_rupee.format(order.totalAmount.round())}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 2),
            Text('#${order.orderNumber} · ${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            Text(date, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (awaitingPayment)
                const StatusPill(label: 'Payment due', fg: Brand.warning, bg: Brand.warningBg, icon: Icons.schedule_rounded)
              else
                StatusPill.forOrder(order.status),
              if (order.refundStatus == 'PENDING')
                const StatusPill(label: 'Refund in progress', fg: Brand.info, bg: Brand.infoBg)
              else if (order.refundStatus == 'SUCCESS')
                const StatusPill(label: 'Refunded', fg: Brand.success, bg: Brand.successBg),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _NoOrders extends StatelessWidget {
  const _NoOrders();
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            const Text('No orders yet',
                style: TextStyle(color: AppColors.textGrey, fontSize: 15)),
          ],
        ),
      );
}
