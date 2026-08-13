import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/order_model.dart';
import '../providers/orders_provider.dart';
import '../../support/services/support_service.dart';
import '../../support/screens/support_chat_screen.dart';
import 'orders_screen.dart' show statusChip;

final _rupee = NumberFormat('#,##,##0', 'en_IN');

// Canonical forward flow used to render the tracking stepper.
const _flow = [
  ('PLACED', 'Order Placed'),
  ('CONFIRMED', 'Confirmed'),
  ('SHIPPED', 'Shipped'),
  ('OUT_FOR_DELIVERY', 'Out for Delivery'),
  ('DELIVERED', 'Delivered'),
];

class OrderDetailScreen extends ConsumerWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        title: const Text('Order Details',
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
                  onPressed: () => ref.invalidate(orderDetailProvider(orderId)),
                  child: const Text('Retry')),
            ],
          ),
        ),
        data: (o) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _header(o),
            const SizedBox(height: 12),
            if (o.status != 'CANCELLED')
              _card('Track Order', Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (o.status != 'DELIVERED' && o.estimatedDeliveryAt != null) ...[
                    _EtaBanner(iso: o.estimatedDeliveryAt!),
                    const SizedBox(height: 14),
                  ],
                  _Timeline(reached: o.statusTimeline.toSet()),
                ],
              ))
            else
              _card('Status', const _CancelledBanner()),
            const SizedBox(height: 12),
            _card('Items (${o.items.length})', _items(o)),
            const SizedBox(height: 12),
            if (o.shippingAddress != null)
              _card('Delivery Address', _address(o)),
            const SizedBox(height: 12),
            _card('Price Details', _priceBlock(o)),
            const SizedBox(height: 12),
            _card('Payment', _paymentBlock(o)),
            const SizedBox(height: 16),
            _actions(context, ref, o),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ── Sections ────────────────────────────────────────────────────────────────

  Widget _header(OrderDetail o) {
    final chip = statusChip(o.status);
    final date = o.createdAt != null
        ? DateFormat('d MMM yyyy, h:mm a').format(DateTime.parse(o.createdAt!).toLocal())
        : '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Order #${o.orderNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                Text('Placed on $date',
                    style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: chip.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(chip.label,
                style: TextStyle(
                    fontSize: 11, color: chip.color, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _items(OrderDetail o) => Column(
        children: o.items
            .map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: _thumb(it.imageUrl),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13)),
                            const SizedBox(height: 2),
                            Text('Sold by ${it.shopName}',
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textGrey)),
                            const SizedBox(height: 2),
                            Text('Qty ${it.quantity}  ·  ₹${_rupee.format(it.price.round())}',
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                      Text('₹${_rupee.format(it.lineTotal.round())}',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ))
            .toList(),
      );

  Widget _address(OrderDetail o) {
    final a = o.shippingAddress!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${a.name}  ·  ${a.phone}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 4),
        Text(a.shortLine,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 13, height: 1.4)),
      ],
    );
  }

  Widget _priceBlock(OrderDetail o) => Column(
        children: [
          _row('Product fee', '₹${_rupee.format(o.productFee.round())}'),
          if (o.gst > 0) _row('GST', '₹${_rupee.format(o.gst.round())}'),
          _row('Delivery fee',
              o.deliveryCharge == 0 ? 'FREE' : '₹${_rupee.format(o.deliveryCharge.round())}',
              valueColor: o.deliveryCharge == 0 ? AppColors.success : null),
          if (o.discountAmount > 0)
            _row('Discount', '- ₹${_rupee.format(o.discountAmount.round())}',
                valueColor: AppColors.success),
          const Divider(height: 16),
          _row('Total', '₹${_rupee.format(o.totalAmount.round())}', bold: true),
        ],
      );

  Widget _paymentBlock(OrderDetail o) {
    final paid = o.paymentStatus == 'PAID';
    return Column(
      children: [
        _row('Method', o.paymentMethod == 'COD' ? 'Cash on Delivery' : 'Online (Razorpay)'),
        _row('Status', _paymentLabel(o.paymentStatus),
            valueColor: paid
                ? AppColors.success
                : o.paymentStatus == 'FAILED'
                    ? AppColors.error
                    : AppColors.textGrey),
      ],
    );
  }

  String _paymentLabel(String s) => switch (s) {
        'PAID' => 'Paid',
        'FAILED' => 'Failed',
        'REFUNDED' => 'Refunded',
        _ => 'Pending',
      };

  Widget _actions(BuildContext context, WidgetRef ref, OrderDetail o) {
    // Cancellable until the order is handed to a delivery agent (out for delivery).
    final canCancel = o.status == 'PLACED' ||
        o.status == 'CONFIRMED' ||
        o.status == 'SHIPPED';
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.support_agent, size: 18),
            label: const Text('Need help with this order?'),
            onPressed: () => _showHelp(context, o),
          ),
        ),
        if (canCancel) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: () => _confirmCancel(context, ref, o.id),
              child: const Text('Cancel Order'),
            ),
          ),
        ],
      ],
    );
  }

  void _confirmCancel(BuildContext context, WidgetRef ref, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
            'The order will be cancelled and any paid amount refunded.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Keep')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(orderDetailProvider(id).notifier).cancel();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not cancel. Try again.')),
                  );
                }
              }
            },
            child: const Text('Cancel Order', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _showHelp(BuildContext context, OrderDetail o) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text('Help with order #${o.orderNumber}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 8),
            for (final issue in const [
              ('Where is my order?', 'ISSUE'),
              ('Item damaged or wrong', 'ISSUE'),
              ('Request return / exchange', 'RETURN'),
              ('Payment or refund issue', 'ISSUE'),
              ('Something else', 'ISSUE'),
            ])
              ListTile(
                leading: const Icon(Icons.help_outline, color: AppColors.primary),
                title: Text(issue.$1, style: const TextStyle(fontSize: 14)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    final ticketId = await SupportService.createTicket(
                        orderId: o.id, type: issue.$2, subject: issue.$1);
                    navigator.push(MaterialPageRoute(
                      builder: (_) => SupportChatScreen(
                          ticketId: ticketId, subject: issue.$1),
                    ));
                  } catch (_) {
                    messenger.showSnackBar(const SnackBar(
                        content: Text('Could not start chat. Try again.')));
                  }
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Small helpers ─────────────────────────────────────────────────────────

  Widget _card(String title, Widget child) => Container(
        decoration:
            BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Text(title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            const Divider(height: 1),
            Padding(padding: const EdgeInsets.all(14), child: child),
          ],
        ),
      );

  Widget _row(String label, String value, {bool bold = false, Color? valueColor}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: bold ? 15 : 13,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.normal)),
            Text(value,
                style: TextStyle(
                    fontSize: bold ? 16 : 13,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                    color: valueColor ?? AppColors.textDark)),
          ],
        ),
      );

  Widget _thumb(String? url) {
    const size = 52.0;
    if (url == null || url.isEmpty) {
      return Container(
          width: size,
          height: size,
          color: const Color(0xFFF5F5F5),
          child: const Icon(Icons.image_outlined, color: Color(0xFFCCCCCC)));
    }
    return CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      placeholder: (_, _) =>
          Container(width: size, height: size, color: const Color(0xFFF0F0F0)),
      errorWidget: (_, _, _) => Container(
          width: size,
          height: size,
          color: const Color(0xFFF5F5F5),
          child: const Icon(Icons.image_outlined, color: Color(0xFFCCCCCC))),
    );
  }
}

class _Timeline extends StatelessWidget {
  final Set<String> reached;
  const _Timeline({required this.reached});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < _flow.length; i++)
          _step(
            label: _flow[i].$2,
            done: reached.contains(_flow[i].$1),
            isLast: i == _flow.length - 1,
          ),
      ],
    );
  }

  Widget _step({required String label, required bool done, required bool isLast}) {
    final color = done ? AppColors.success : const Color(0xFFCCCCCC);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(done ? Icons.check : Icons.circle,
                    size: done ? 13 : 8, color: Colors.white),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: color),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(label,
                style: TextStyle(
                    fontSize: 13,
                    color: done ? AppColors.textDark : AppColors.textGrey,
                    fontWeight: done ? FontWeight.w600 : FontWeight.normal)),
          ),
        ],
      ),
    );
  }
}

/// "Arriving by `date`" estimate shown above the tracking timeline.
class _EtaBanner extends StatelessWidget {
  final String iso;
  const _EtaBanner({required this.iso});

  @override
  Widget build(BuildContext context) {
    final eta = DateTime.tryParse(iso)?.toLocal();
    if (eta == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final sameDay = eta.year == now.year && eta.month == now.month && eta.day == now.day;
    final label = sameDay
        ? 'Arriving today by ${DateFormat('h:mm a').format(eta)}'
        : 'Arriving by ${DateFormat('EEE, d MMM, h:mm a').format(eta)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_shipping_outlined, size: 20, color: AppColors.dark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textDark)),
          ),
        ],
      ),
    );
  }
}

class _CancelledBanner extends StatelessWidget {
  const _CancelledBanner();
  @override
  Widget build(BuildContext context) => Row(
        children: const [
          Icon(Icons.cancel, color: AppColors.error, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text('This order was cancelled. Any payment has been refunded.',
                style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
          ),
        ],
      );
}
