import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/order_model.dart';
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
      return (label: 'Shipped', color: AppColors.blue);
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
        backgroundColor: AppColors.dark,
        title: const Text('My Orders',
            style: TextStyle(color: Colors.white, fontSize: 18)),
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
    final chip = statusChip(order.status);
    final date = order.createdAt != null
        ? DateFormat('d MMM yyyy').format(DateTime.parse(order.createdAt!).toLocal())
        : '';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: _thumb(order.firstItemImage),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: chip.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(chip.label,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: chip.color,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const Spacer(),
                        Text(date,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textGrey)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Order #${order.orderNumber}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      '${order.itemCount} item${order.itemCount == 1 ? '' : 's'} · ${order.paymentMethod == 'COD' ? 'Cash on Delivery' : 'Paid online'}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
                    ),
                    const SizedBox(height: 4),
                    Text('₹${_rupee.format(order.totalAmount.round())}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textGrey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb(String? url) {
    const size = 56.0;
    if (url == null || url.isEmpty) {
      return Container(
        width: size,
        height: size,
        color: const Color(0xFFF5F5F5),
        child: const Icon(Icons.inventory_2_outlined, color: Color(0xFFCCCCCC)),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(width: size, height: size, color: const Color(0xFFF0F0F0)),
      errorWidget: (_, _, _) => Container(
        width: size,
        height: size,
        color: const Color(0xFFF5F5F5),
        child: const Icon(Icons.image_outlined, color: Color(0xFFCCCCCC)),
      ),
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
