import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/brand.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/order_model.dart';
import '../providers/orders_provider.dart';
import '../providers/return_provider.dart';
import 'return_request_screen.dart';
import '../../checkout/services/payment_flow.dart';
import '../../../core/widgets/brand_widgets.dart';
import 'package:dio/dio.dart';
import '../widgets/live_tracking_card.dart';
import '../../support/services/support_service.dart';
import '../../support/screens/support_chat_screen.dart';
import 'orders_screen.dart' show statusChip;
import '../../../core/widgets/async_view.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '../../cart/providers/cart_provider.dart';
import '../../product/models/product_detail_model.dart';
import '../../reviews/rating_sheets.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

// Canonical forward flow used to render the tracking stepper.
const _flow = [
  ('PLACED', 'Order Placed'),
  ('CONFIRMED', 'Confirmed'),
  ('SHIPPED', 'Packed'),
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
        title: const Text('Order Details',
            style: TextStyle(color: AppColors.textDark, fontSize: 18)),
      ),
      body: async.view(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load this order", onRetry: () => ref.invalidate(orderDetailProvider(orderId))),
        data: (o) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // While the order is moving, refresh quietly so status and the
            // delivery code appear without the customer pulling to refresh.
            if (const ['PLACED', 'CONFIRMED', 'SHIPPED', 'OUT_FOR_DELIVERY'].contains(o.status))
              _AutoRefresh(onTick: () => ref.invalidate(orderDetailProvider(orderId))),
            _header(o),
            const SizedBox(height: 12),
            if (o.status == 'DELIVERED') ...[
              _ReturnSection(orderId: o.id),
            ],
            if (o.status == 'OUT_FOR_DELIVERY' && o.deliveryOtp != null) ...[
              _DeliveryCode(code: o.deliveryOtp!),
              const SizedBox(height: 12),
            ],
            if (o.hasActiveDelivery) ...[
              _card('Live Tracking', LiveTrackingCard(
                orderId: o.id,
                onDelivered: () => ref.invalidate(orderDetailProvider(orderId)),
              )),
              const SizedBox(height: 12),
            ],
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
              _card('Status', _CancelledBanner(reason: o.cancelReason, by: o.cancelledBy,
                  refundPending: o.refundStatus == 'PENDING')),
            const SizedBox(height: 12),
            _card('Items (${o.items.length})', _items(context, ref, o)),
            if (o.status == 'DELIVERED' && (o.canRateDelivery || o.deliveryRating != null)) ...[
              const SizedBox(height: 12),
              _DeliveryRatingCard(order: o, onRated: () => ref.invalidate(orderDetailProvider(orderId))),
            ],
            const SizedBox(height: 12),
            if (o.shop != null) ...[
              _card('Sold by', _seller(o.shop!)),
              const SizedBox(height: 12),
            ],
            if (o.customerNote != null && o.customerNote!.isNotEmpty) ...[
              _card('Your note', Text(o.customerNote!, style: const TextStyle(fontSize: 13.5, height: 1.4))),
              const SizedBox(height: 12),
            ],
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

  Widget _items(BuildContext context, WidgetRef ref, OrderDetail o) => Column(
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
                            if (it.note != null) ...[
                              const SizedBox(height: 4),
                              Text('Note: ${it.note}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                            ],
                            // After delivery: rate each item, or see and edit the rating.
                            if (o.status == 'DELIVERED') ...[
                              const SizedBox(height: 6),
                              _RateItem(
                                item: it,
                                onSaved: () => ref.invalidate(orderDetailProvider(orderId)),
                              ),
                            ],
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

  Widget _seller(OrderShop shop) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: const Color(0xFFEFE6FF), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.storefront_outlined, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(shop.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            if ((shop.address ?? '').isNotEmpty || (shop.city ?? '').isNotEmpty)
              Text([shop.address, shop.city].where((e) => e != null && e.isNotEmpty).join(', '),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textGrey, height: 1.4)),
            if ((shop.gstin ?? '').isNotEmpty)
              Text('GSTIN ${shop.gstin}', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
          ]),
        ),
      ]);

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
          // Items, then the restaurant's GST and packaging, then delivery.
          _row('Items total', '₹${_rupee.format(o.subtotal.round())}'),
          if (o.foodGst > 0) _row('GST', '₹${_rupee.format(o.foodGst.round())}'),
          if (o.packingCharge > 0) _row('Packaging charges', '₹${_rupee.format(o.packingCharge.round())}'),
          _row('Delivery fee',
              o.deliveryCharge == 0 ? 'FREE' : '₹${_rupee.format(o.deliveryCharge.round())}',
              valueColor: o.deliveryCharge == 0 ? AppColors.success : null),
          if (o.discountAmount > 0)
            _row(o.couponCode != null ? 'Promo code ${o.couponCode}' : 'Discount', '- ₹${_rupee.format(o.discountAmount.round())}',
                valueColor: AppColors.success),
          const Divider(height: 16),
          _row('Total', '₹${_rupee.format(o.totalAmount.round())}', bold: true),
        ],
      );

  Widget _paymentBlock(OrderDetail o) {
    final paid = o.paymentStatus == 'PAID';
    return Column(
      children: [
        _row('Method', o.paymentMethod == 'COD' ? 'Cash on Delivery' : 'Online (Cashfree)'),
        if (o.paymentMethod == 'COD' && o.codMode != null)
          _row('Paid by', o.codMode == 'UPI' ? 'UPI at delivery' : 'Cash at delivery', valueColor: AppColors.success),
        _row('Status', _paymentLabel(o.paymentStatus),
            valueColor: paid
                ? AppColors.success
                : o.paymentStatus == 'FAILED'
                    ? AppColors.error
                    : AppColors.textGrey),
        if (o.refundStatus != null)
          _row('Refund', '${_refundLabel(o.refundStatus!)}${o.refundAmount != null ? ' · ₹${_rupee.format(o.refundAmount!.round())}' : ''}',
              valueColor: o.refundStatus == 'SUCCESS' ? AppColors.success : o.refundStatus == 'FAILED' ? AppColors.error : AppColors.textGrey),
        if (o.refundStatus == 'PENDING')
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Approved refunds are initiated within 3 days. Then UPI takes 1–3 working days and cards 5–7.',
                style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
          ),
      ],
    );
  }

  String _refundLabel(String s) => switch (s) {
        'SUCCESS' => 'Refunded',
        'FAILED' => 'Refund failed — support is on it',
        _ => 'Refund in progress',
      };

  String _paymentLabel(String s) => switch (s) {
        'PAID' => 'Paid',
        'FAILED' => 'Failed',
        'REFUNDED' => 'Refunded',
        _ => 'Pending',
      };

  Widget _actions(BuildContext context, WidgetRef ref, OrderDetail o) {
    return Column(
      children: [
        if (o.canRetryPayment && o.checkoutRef != null) ...[
          GradientButton(
            label: 'Pay ${'₹'}${_rupee.format(o.totalAmount.round())} now',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () => _payNow(context, ref, o),
          ),
          const SizedBox(height: 6),
          const Text('Unpaid orders are cancelled automatically after 30 minutes.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
          const SizedBox(height: 10),
        ],
        if (o.status == 'DELIVERED' && (ref.watch(orderReturnProvider(o.id)).valueOrNull?.open ?? false)) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.assignment_return_outlined, size: 18),
              label: const Text('Return items'),
              onPressed: () => _openReturn(context, o),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (o.status == 'DELIVERED' || o.status == 'CANCELLED') ...[
          _BuyAgainButton(orderId: o.id),
          const SizedBox(height: 10),
        ],
        if (o.status == 'DELIVERED') ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Download receipt'),
              onPressed: () => _downloadReceipt(context, o),
            ),
          ),
          const SizedBox(height: 10),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.support_agent, size: 18),
            label: const Text('Need help with this order?'),
            onPressed: () => _showHelp(context, o),
          ),
        ),
        if (o.canCancel) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: Color(0xFFF5C2C2)),
              ),
              onPressed: () => _confirmCancel(context, ref, o),
              child: const Text('Cancel order'),
            ),
          ),
        ],
      ],
    );
  }

  /// Gets a short-lived link to the PDF and opens it, so the phone downloads it.
  Future<void> _downloadReceipt(BuildContext context, OrderDetail o) async {
    try {
      final r = await ApiClient.dio.get('/api/orders/${o.id}/receipt-link');
      final url = Uri.parse((r.data as Map)['url'] as String);
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) showSnack(context, "Couldn't open the receipt. Try again.", error: true);
    } catch (e) {
      if (context.mounted) showSnack(context, apiMessage(e), error: true);
    }
  }

  Future<void> _payNow(BuildContext context, WidgetRef ref, OrderDetail o) async {
    try {
      final r = await PaymentFlow.retry(o.checkoutRef!);
      await ref.read(orderDetailProvider(orderId).notifier).reload();
      if (!context.mounted) return;
      showSnack(context, switch (r) {
        PayResult.paid => 'Payment received — the shop will confirm your order shortly',
        PayResult.pending => 'Waiting for your bank to confirm the payment',
        PayResult.cancelled => 'Payment not completed',
        PayResult.failed => 'Payment failed. No money was taken.',
      }, error: r == PayResult.failed || r == PayResult.cancelled);
    } catch (e) {
      if (context.mounted) showSnack(context, 'Couldn\'t start the payment. Try again.', error: true);
    }
  }

  void _confirmCancel(BuildContext context, WidgetRef ref, OrderDetail o) {
    const reasons = [
      'Ordered by mistake',
      'Found a better price elsewhere',
      'Delivery is taking too long',
      'Need to change the address or items',
      'Other',
    ];
    var selected = reasons.first;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Why are you cancelling?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(o.paymentStatus == 'PAID'
                      ? 'Your payment of ₹${_rupee.format(o.totalAmount.round())} will be refunded to the original method.'
                      : 'Nothing will be charged.',
                  style: const TextStyle(fontSize: 13, color: AppColors.textGrey)),
              const SizedBox(height: 8),
              for (final r in reasons)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: r,
                  groupValue: selected,
                  onChanged: (v) => setSheet(() => selected = v!),
                  title: Text(r, style: const TextStyle(fontSize: 14)),
                ),
              const SizedBox(height: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await ref.read(orderDetailProvider(o.id).notifier).cancel(selected);
                    if (context.mounted) showSnack(context, 'Order cancelled');
                  } catch (e) {
                    if (context.mounted) showSnack(context, _apiError(e), error: true);
                  }
                },
                child: const Text('Cancel order'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  static String _apiError(Object e) {
    if (e is DioException && e.response?.data is Map) {
      final m = (e.response!.data as Map)['message'];
      if (m != null) return m.toString();
    }
    return "Couldn't cancel. Try again.";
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
              ('Return items for a refund', 'RETURN'),
              ('Payment or refund issue', 'ISSUE'),
              ('Something else', 'ISSUE'),
            ])
              ListTile(
                leading: const Icon(Icons.help_outline, color: AppColors.primary),
                title: Text(issue.$1, style: const TextStyle(fontSize: 14)),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (issue.$2 == 'RETURN') {
                    _openReturn(context, o);
                    return;
                  }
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

  void _openReturn(BuildContext context, OrderDetail o) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReturnRequestScreen(orderId: o.id, orderNumber: o.orderNumber)));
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
          color: AppColors.fill,
          child: const Icon(Icons.image_outlined, color: AppColors.textGrey));
    }
    return CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      placeholder: (_, _) =>
          Container(width: size, height: size, color: AppColors.fill),
      errorWidget: (_, _, _) => Container(
          width: size,
          height: size,
          color: AppColors.fill,
          child: const Icon(Icons.image_outlined, color: AppColors.textGrey)),
    );
  }
}

class _Timeline extends StatelessWidget {
  final Set<String> reached;
  const _Timeline({required this.reached});

  @override
  Widget build(BuildContext context) {
    // A step is done when it, or any later step, was reached (a skipped step
    // never shows as a gap in the middle).
    var furthest = -1;
    for (int i = 0; i < _flow.length; i++) {
      if (reached.contains(_flow[i].$1)) furthest = i;
    }
    return Column(
      children: [
        for (int i = 0; i < _flow.length; i++)
          _step(
            label: _flow[i].$2,
            done: i <= furthest,
            isLast: i == _flow.length - 1,
          ),
      ],
    );
  }

  Widget _step({required String label, required bool done, required bool isLast}) {
    final color = done ? AppColors.success : AppColors.textGrey;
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
  final String? reason;
  final String? by;
  final bool refundPending;
  const _CancelledBanner({this.reason, this.by, this.refundPending = false});

  @override
  Widget build(BuildContext context) {
    final who = switch (by) {
      'CUSTOMER' => 'You cancelled this order',
      'VENDOR' => 'The shop cancelled this order',
      'SYSTEM' => 'This order was cancelled automatically',
      _ => 'This order was cancelled',
    };
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.cancel_rounded, color: AppColors.error, size: 20),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(who, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          if (reason != null && reason!.isNotEmpty)
            Text('Reason: $reason', style: const TextStyle(fontSize: 13, color: AppColors.textGrey)),
          if (refundPending)
            const Text('Your refund is on its way.', style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
        ]),
      ),
    ]);
  }
}

/// The code the rider needs to complete delivery. Share it only at the door.
class _DeliveryCode extends StatelessWidget {
  final String code;
  const _DeliveryCode({required this.code});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: Brand.hero, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Delivery code', style: TextStyle(color: Colors.white70, fontSize: 13)),
              Text(code,
                  semanticsLabel: code.split('').join(' '),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 8)),
              const Text('Give this to your delivery partner only when you have your order.',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.3)),
            ]),
          ),
        ]),
      );
}

class _AutoRefresh extends StatefulWidget {
  final VoidCallback onTick;
  const _AutoRefresh({required this.onTick});
  @override
  State<_AutoRefresh> createState() => _AutoRefreshState();
}

class _AutoRefreshState extends State<_AutoRefresh> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) => widget.onTick());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The latest return on a delivered order, if any.
class _ReturnSection extends ConsumerWidget {
  final int orderId;
  const _ReturnSection({required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(orderReturnProvider(orderId)).valueOrNull?.current;
    if (current == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ReturnStatusCard(orderId: orderId, r: current),
    );
  }
}


/// "Rate" for an item not reviewed yet; the stars and "Edit" once it is.
class _RateItem extends StatefulWidget {
  final OrderItem item;
  final VoidCallback onSaved;
  const _RateItem({required this.item, required this.onSaved});
  @override
  State<_RateItem> createState() => _RateItemState();
}

class _RateItemState extends State<_RateItem> {
  bool _opening = false;

  Future<void> _open() async {
    setState(() => _opening = true);
    // Load their existing review (title and text) so editing starts from it.
    ReviewModel? existing;
    try {
      final r = await ApiClient.dio.get('/api/products/${widget.item.productId}');
      final mine = (r.data as Map)['myReview'];
      if (mine is Map) existing = ReviewModel.fromJson(mine.cast<String, dynamic>());
    } catch (_) {/* the sheet still works without it */}
    if (!mounted) return;
    setState(() => _opening = false);
    final saved = await showReviewSheet(context,
        productId: widget.item.productId,
        productName: widget.item.name,
        imageUrl: widget.item.imageUrl,
        existing: existing);
    if (saved) widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final rated = widget.item.myRating;
    return InkWell(
      onTap: _opening ? null : _open,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: rated == null ? Brand.lavender : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: rated == null ? Brand.lavenderLine : Brand.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (_opening)
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Brand.violet))
          else if (rated == null)
            const Icon(Icons.star_outline_rounded, size: 16, color: Brand.violet)
          else
            StarRow(value: rated, size: 14),
          const SizedBox(width: 6),
          Text(rated == null ? 'Rate this item' : 'Edit',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.violet)),
        ]),
      ),
    );
  }
}

/// After delivery: rate the delivery partner, or see the rating given.
class _DeliveryRatingCard extends StatelessWidget {
  final OrderDetail order;
  final VoidCallback onRated;
  const _DeliveryRatingCard({required this.order, required this.onRated});

  @override
  Widget build(BuildContext context) {
    final name = (order.deliveryPartnerName ?? '').trim();
    final first = name.isEmpty ? 'your delivery partner' : name.split(' ').first;
    final rated = order.deliveryRating;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Brand.lavenderTile, shape: BoxShape.circle),
          child: const Icon(Icons.delivery_dining_rounded, color: Brand.violet),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rated == null ? 'How was your delivery?' : 'You rated $first',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Brand.ink)),
            const SizedBox(height: 3),
            rated == null
                ? Text(name.isEmpty ? 'Rate the delivery partner' : 'Delivered by $name',
                    style: const TextStyle(fontSize: 12.5, color: Brand.muted))
                : StarRow(value: rated, size: 16),
          ]),
        ),
        if (rated == null)
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: () async {
              final saved = await showDeliveryRatingSheet(context, orderId: order.id, partnerName: name);
              if (saved) onRated();
            },
            child: const Text('Rate'),
          ),
      ]),
    );
  }
}

/// Puts this order's items back in the cart, then opens the cart.
class _BuyAgainButton extends ConsumerStatefulWidget {
  final int orderId;
  const _BuyAgainButton({required this.orderId});
  @override
  ConsumerState<_BuyAgainButton> createState() => _BuyAgainButtonState();
}

class _BuyAgainButtonState extends ConsumerState<_BuyAgainButton> {
  bool _busy = false;

  Future<void> _buyAgain() async {
    setState(() => _busy = true);
    try {
      final r = await ApiClient.dio.post('/api/orders/${widget.orderId}/buy-again');
      final data = (r.data as Map).cast<String, dynamic>();
      final added = (data['added'] as num? ?? 0).toInt();
      final skipped = (data['skipped'] as List? ?? const []).map((e) => e.toString()).toList();
      ref.invalidate(cartProvider);
      if (!mounted) return;
      if (added == 0) {
        await showDialog<void>(
          context: context,
          builder: (d) => AlertDialog(
            title: const Text('Not available right now'),
            content: Text(skipped.isEmpty
                ? "These items can't be ordered at the moment."
                : "These items can't be ordered at the moment:\n\n• ${skipped.join('\n• ')}"),
            actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('OK'))],
          ),
        );
        return;
      }
      if (skipped.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (d) => AlertDialog(
            title: Text('$added item${added == 1 ? '' : 's'} added to your cart'),
            content: Text("Not available right now:\n\n• ${skipped.join('\n• ')}"),
            actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Go to cart'))],
          ),
        );
      }
      if (mounted) context.push('/cart');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiMessage(e, "Couldn't add the items. Please try again."))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.replay_rounded, size: 19),
          label: const Text('Buy again'),
          onPressed: _busy ? null : _buyAgain,
        ),
      );
}
