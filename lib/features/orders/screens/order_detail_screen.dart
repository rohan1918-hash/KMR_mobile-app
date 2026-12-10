import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_modals.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../../cart/providers/cart_provider.dart';
import '../../checkout/services/payment_flow.dart';
import '../../product/models/product_detail_model.dart';
import '../../reviews/rating_sheets.dart';
import '../../support/screens/support_chat_screen.dart';
import '../../support/services/support_service.dart';
import '../models/order_model.dart';
import '../providers/orders_provider.dart';
import '../providers/return_provider.dart';
import '../widgets/live_tracking_card.dart';
import 'return_request_screen.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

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
    final c = context.vr;
    final async = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Order Details')),
      body: async.view(
        loading: () => const VrDetailSkeleton(),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load this order", onRetry: () => ref.invalidate(orderDetailProvider(orderId))),
        data: (o) => VrConstrained(
          maxWidth: 760,
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              if (const ['PLACED', 'CONFIRMED', 'SHIPPED', 'OUT_FOR_DELIVERY'].contains(o.status))
                _AutoRefresh(onTick: () => ref.invalidate(orderDetailProvider(orderId))),
              _header(context, o),
              const SizedBox(height: 12),
              if (o.status == 'DELIVERED') _ReturnSection(orderId: o.id),
              if (o.status == 'OUT_FOR_DELIVERY' && o.deliveryOtp != null) ...[
                _DeliveryCode(code: o.deliveryOtp!),
                const SizedBox(height: 12),
              ],
              if (o.hasActiveDelivery) ...[
                _card(
                  context,
                  'Live Tracking',
                  LiveTrackingCard(orderId: o.id, onDelivered: () => ref.invalidate(orderDetailProvider(orderId))),
                ),
                const SizedBox(height: 12),
              ],
              if (o.status != 'CANCELLED')
                _card(
                  context,
                  'Track Order',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (o.status != 'DELIVERED' && o.estimatedDeliveryAt != null) ...[
                        _EtaBanner(iso: o.estimatedDeliveryAt!),
                        const SizedBox(height: 14),
                      ],
                      _Timeline(reached: o.statusTimeline.toSet()),
                    ],
                  ),
                )
              else
                _card(
                  context,
                  'Status',
                  _CancelledBanner(reason: o.cancelReason, by: o.cancelledBy, refundPending: o.refundStatus == 'PENDING'),
                ),
              const SizedBox(height: 12),
              _card(context, 'Items (${o.items.length})', _items(context, ref, o)),
              if (o.status == 'DELIVERED' && (o.canRateDelivery || o.deliveryRating != null)) ...[
                const SizedBox(height: 12),
                _DeliveryRatingCard(order: o, onRated: () => ref.invalidate(orderDetailProvider(orderId))),
              ],
              const SizedBox(height: 12),
              if (o.shop != null) ...[
                _card(context, 'Sold by', _seller(context, o.shop!)),
                const SizedBox(height: 12),
              ],
              if (o.customerNote != null && o.customerNote!.isNotEmpty) ...[
                _card(context, 'Your note', Text(o.customerNote!, style: TextStyle(fontSize: 13.5, height: 1.4, color: c.ink))),
                const SizedBox(height: 12),
              ],
              if (o.shippingAddress != null) _card(context, 'Delivery Address', _address(context, o)),
              const SizedBox(height: 12),
              _card(context, 'Price Details', _priceBlock(context, o)),
              const SizedBox(height: 12),
              _card(context, 'Payment', _paymentBlock(context, o)),
              const SizedBox(height: 16),
              _actions(context, ref, o),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, OrderDetail o) {
    final c = context.vr;
    final date = o.createdAt != null ? DateFormat('d MMM yyyy, h:mm a').format(DateTime.parse(o.createdAt!).toLocal()) : '';
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Order #${o.orderNumber}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: c.ink)),
            const SizedBox(height: 4),
            Text('Placed on $date', style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        ),
        StatusPill.forOrder(o.status),
      ]),
    );
  }

  Widget _items(BuildContext context, WidgetRef ref, OrderDetail o) {
    final c = context.vr;
    return Column(
      children: o.items
          .map((it) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  VrImage(url: it.imageUrl, width: 56, height: 56, fit: BoxFit.contain, radius: 12, padding: const EdgeInsets.all(4), studioWell: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(it.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: c.ink)),
                      const SizedBox(height: 2),
                      Text('Sold by ${it.shopName}', style: TextStyle(fontSize: 11.5, color: c.muted)),
                      const SizedBox(height: 2),
                      Text('Qty ${it.quantity}  ·  ₹${_rupee.format(it.price.round())}', style: TextStyle(fontSize: 12, color: c.inkSoft)),
                      if (it.variantName != null && it.variantName!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(6)),
                          child: Text('Size: ${it.variantName}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.inkSoft)),
                        ),
                      ],
                      if (it.note != null) ...[
                        const SizedBox(height: 4),
                        Text('Note: ${it.note}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.ink)),
                      ],
                      if (o.status == 'DELIVERED') ...[
                        const SizedBox(height: 6),
                        _RateItem(item: it, onSaved: () => ref.invalidate(orderDetailProvider(orderId))),
                      ],
                    ]),
                  ),
                  Text('₹${_rupee.format(it.lineTotal.round())}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.ink)),
                ]),
              ))
          .toList(),
    );
  }

  Widget _seller(BuildContext context, OrderShop shop) {
    final c = context.vr;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(12)),
        child: Icon(Icons.storefront_outlined, color: c.accentDeep),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(shop.name, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.ink)),
          if ((shop.address ?? '').isNotEmpty || (shop.city ?? '').isNotEmpty)
            Text([shop.address, shop.city].where((e) => e != null && e.isNotEmpty).join(', '),
                style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.4)),
          if ((shop.gstin ?? '').isNotEmpty) Text('GSTIN ${shop.gstin}', style: TextStyle(fontSize: 12, color: c.muted)),
        ]),
      ),
    ]);
  }

  Widget _address(BuildContext context, OrderDetail o) {
    final c = context.vr;
    final a = o.shippingAddress!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${a.name}  ·  ${a.phone}', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: c.ink)),
      const SizedBox(height: 4),
      Text(a.shortLine, style: TextStyle(color: c.muted, fontSize: 13, height: 1.4)),
    ]);
  }

  Widget _priceBlock(BuildContext context, OrderDetail o) => Column(children: [
        _row(context, 'Items total', '₹${_rupee.format(o.subtotal.round())}'),
        if (o.foodGst > 0) _row(context, 'GST', '₹${_rupee.format(o.foodGst.round())}'),
        if (o.packingCharge > 0) _row(context, 'Packaging charges', '₹${_rupee.format(o.packingCharge.round())}'),
        _row(context, 'Delivery fee', o.deliveryCharge == 0 ? 'FREE' : '₹${_rupee.format(o.deliveryCharge.round())}',
            valueColor: o.deliveryCharge == 0 ? Brand.success : null),
        if (o.discountAmount > 0)
          _row(context, o.couponCode != null ? 'Promo code ${o.couponCode}' : 'Discount', '- ₹${_rupee.format(o.discountAmount.round())}',
              valueColor: Brand.success),
        const Divider(height: 18),
        _row(context, 'Total', '₹${_rupee.format(o.totalAmount.round())}', bold: true),
      ]);

  Widget _paymentBlock(BuildContext context, OrderDetail o) {
    final c = context.vr;
    final paid = o.paymentStatus == 'PAID';
    return Column(children: [
      _row(context, 'Method', o.paymentMethod == 'COD' ? 'Cash on Delivery' : 'Online (Cashfree)'),
      if (o.paymentMethod == 'COD' && o.codMode != null)
        _row(context, 'Paid by', o.codMode == 'UPI' ? 'UPI at delivery' : 'Cash at delivery', valueColor: Brand.success),
      _row(
        context,
        'Status',
        _paymentLabel(o.paymentStatus),
        valueColor: paid ? Brand.success : o.paymentStatus == 'FAILED' ? Brand.danger : c.muted,
      ),
      if (o.refundStatus != null)
        _row(
          context,
          'Refund',
          '${_refundLabel(o.refundStatus!)}${o.refundAmount != null ? ' · ₹${_rupee.format(o.refundAmount!.round())}' : ''}',
          valueColor: o.refundStatus == 'SUCCESS' ? Brand.success : o.refundStatus == 'FAILED' ? Brand.danger : c.muted,
        ),
      if (o.refundStatus == 'PENDING')
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Approved refunds are initiated within 3 days. Then UPI takes 1–3 working days and cards 5–7.',
              style: TextStyle(fontSize: 12, color: c.muted)),
        ),
    ]);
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
    final c = context.vr;
    return Column(children: [
      if (o.canRetryPayment && o.checkoutRef != null) ...[
        GradientButton(
          label: 'Pay ₹${_rupee.format(o.totalAmount.round())} now',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => _payNow(context, ref, o),
        ),
        const SizedBox(height: 6),
        Text('Unpaid orders are cancelled automatically after 30 minutes.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.muted)),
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
          icon: const Icon(Icons.support_agent_rounded, size: 18),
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
              foregroundColor: Brand.danger,
              side: BorderSide(color: Brand.danger.withValues(alpha: 0.45)),
            ),
            onPressed: () => _confirmCancel(context, ref, o),
            child: const Text('Cancel order'),
          ),
        ),
      ],
    ]);
  }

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
      showSnack(
        context,
        switch (r) {
          PayResult.paid => 'Payment received — the shop will confirm your order shortly',
          PayResult.pending => 'Waiting for your bank to confirm the payment',
          PayResult.cancelled => 'Payment not completed',
          PayResult.failed => 'Payment failed. No money was taken.',
        },
        error: r == PayResult.failed || r == PayResult.cancelled,
      );
    } catch (_) {
      if (context.mounted) showSnack(context, "Couldn't start the payment. Try again.", error: true);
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
    showVrModalSheet<void>(
      context: context,
      title: 'Why are you cancelling?',
      subtitle: o.paymentStatus == 'PAID'
          ? 'Your payment of ₹${_rupee.format(o.totalAmount.round())} will be refunded to the original method.'
          : 'Nothing will be charged.',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final c = ctx.vr;
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Divider(height: 1),
                for (final r in reasons)
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(
                      selected == r ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected == r ? c.accent : c.faint,
                      size: 20,
                    ),
                    title: Text(r, style: TextStyle(fontSize: 14, color: c.ink)),
                    onTap: () => setSheet(() => selected = r),
                  ),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Brand.danger, foregroundColor: Colors.white),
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
          );
        },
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
    showVrModalSheet<void>(
      context: context,
      title: 'Help with order #${o.orderNumber}',
      builder: (ctx) {
        final c = ctx.vr;
        return SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Divider(height: 1),
            for (final issue in const [
              ('Where is my order?', 'ISSUE'),
              ('Item damaged or wrong', 'ISSUE'),
              ('Return items for a refund', 'RETURN'),
              ('Payment or refund issue', 'ISSUE'),
              ('Something else', 'ISSUE'),
            ])
              ListTile(
                leading: Icon(Icons.help_outline_rounded, color: c.accentDeep),
                title: Text(issue.$1, style: TextStyle(fontSize: 14, color: c.ink)),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (issue.$2 == 'RETURN') {
                    _openReturn(context, o);
                    return;
                  }
                  final navigator = Navigator.of(context);
                  try {
                    final ticketId = await SupportService.createTicket(orderId: o.id, type: issue.$2, subject: issue.$1);
                    navigator.push(MaterialPageRoute(builder: (_) => SupportChatScreen(ticketId: ticketId, subject: issue.$1)));
                  } catch (_) {
                    if (context.mounted) showSnack(context, 'Could not start chat. Try again.', error: true);
                  }
                },
              ),
            const SizedBox(height: 10),
          ]),
        );
      },
    );
  }

  void _openReturn(BuildContext context, OrderDetail o) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReturnRequestScreen(orderId: o.id, orderNumber: o.orderNumber)));
  }

  Widget _card(BuildContext context, String title, Widget child) {
    final c = context.vr;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 8),
          child: Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.ink)),
        ),
        const Divider(height: 1),
        Padding(padding: const EdgeInsets.all(16), child: child),
      ]),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool bold = false, Color? valueColor}) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(fontSize: bold ? 15 : 13, fontWeight: bold ? FontWeight.w700 : FontWeight.normal, color: bold ? c.ink : c.inkSoft)),
        Text(value, style: TextStyle(fontSize: bold ? 16 : 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: valueColor ?? c.ink)),
      ]),
    );
  }
}

class _Timeline extends StatelessWidget {
  final Set<String> reached;
  const _Timeline({required this.reached});

  @override
  Widget build(BuildContext context) {
    var furthest = -1;
    for (int i = 0; i < _flow.length; i++) {
      if (reached.contains(_flow[i].$1)) furthest = i;
    }
    return Column(children: [
      for (int i = 0; i < _flow.length; i++)
        _step(context, label: _flow[i].$2, done: i <= furthest, isLast: i == _flow.length - 1),
    ]);
  }

  Widget _step(BuildContext context, {required String label, required bool done, required bool isLast}) {
    final c = context.vr;
    final color = done ? Brand.success : c.faint;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(done ? Icons.check : Icons.circle, size: done ? 13 : 8, color: Colors.white),
          ),
          if (!isLast) Expanded(child: Container(width: 2, color: done ? Brand.success : c.line)),
        ]),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(label,
              style: TextStyle(fontSize: 13.5, color: done ? c.ink : c.muted, fontWeight: done ? FontWeight.w600 : FontWeight.normal)),
        ),
      ]),
    );
  }
}

class _EtaBanner extends StatelessWidget {
  final String iso;
  const _EtaBanner({required this.iso});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final eta = DateTime.tryParse(iso)?.toLocal();
    if (eta == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final sameDay = eta.year == now.year && eta.month == now.month && eta.day == now.day;
    final label = sameDay
        ? 'Arriving today by ${DateFormat('h:mm a').format(eta)}'
        : 'Arriving by ${DateFormat('EEE, d MMM, h:mm a').format(eta)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.accentLine)),
      child: Row(children: [
        Icon(Icons.local_shipping_outlined, size: 20, color: c.accentDeep),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink))),
      ]),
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
    final c = context.vr;
    final who = switch (by) {
      'CUSTOMER' => 'You cancelled this order',
      'VENDOR' => 'The shop cancelled this order',
      'SYSTEM' => 'This order was cancelled automatically',
      _ => 'This order was cancelled',
    };
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.cancel_rounded, color: Brand.danger, size: 20),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(who, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.ink)),
          if (reason != null && reason!.isNotEmpty) Text('Reason: $reason', style: TextStyle(fontSize: 13, color: c.muted)),
          if (refundPending) Text('Your refund is on its way.', style: TextStyle(fontSize: 13, color: c.muted)),
        ]),
      ),
    ]);
  }
}

class _DeliveryCode extends StatelessWidget {
  final String code;
  const _DeliveryCode({required this.code});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: Brand.hero,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.verified_user_outlined, color: Brand.saffronBright, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Delivery code', style: TextStyle(color: Brand.saffronLight.withValues(alpha: 0.92), fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Semantics(
                label: code.split('').join(' '),
                excludeSemantics: true,
                child: Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: [
                    for (final ch in code.split(''))
                      Container(
                        width: 36,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Brand.saffronLight.withValues(alpha: 0.35)),
                        ),
                        child: Text(ch, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text('Give this to your delivery partner only when you have your order.',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.35)),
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

class _ReturnSection extends ConsumerWidget {
  final int orderId;
  const _ReturnSection({required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(orderReturnProvider(orderId)).valueOrNull?.current;
    if (current == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: ReturnStatusCard(orderId: orderId, r: current));
  }
}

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
    ReviewModel? existing;
    try {
      final r = await ApiClient.dio.get('/api/products/${widget.item.productId}');
      final mine = (r.data as Map)['myReview'];
      if (mine is Map) existing = ReviewModel.fromJson(mine.cast<String, dynamic>());
    } catch (_) {}
    if (!mounted) return;
    setState(() => _opening = false);
    final saved = await showReviewSheet(
      context,
      productId: widget.item.productId,
      productName: widget.item.name,
      imageUrl: widget.item.imageUrl,
      existing: existing,
    );
    if (saved) widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final rated = widget.item.myRating;
    return InkWell(
      onTap: _opening ? null : _open,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: rated == null ? c.accentSoft : c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: rated == null ? c.accentLine : c.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (_opening)
            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent))
          else if (rated == null)
            Icon(Icons.star_outline_rounded, size: 16, color: c.accentDeep)
          else
            StarRow(value: rated, size: 14),
          const SizedBox(width: 6),
          Text(rated == null ? 'Rate this item' : 'Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.accentDeep)),
        ]),
      ),
    );
  }
}

class _DeliveryRatingCard extends StatelessWidget {
  final OrderDetail order;
  final VoidCallback onRated;
  const _DeliveryRatingCard({required this.order, required this.onRated});

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final name = (order.deliveryPartnerName ?? '').trim();
    final first = name.isEmpty ? 'your delivery partner' : name.split(' ').first;
    final rated = order.deliveryRating;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.accentTile, shape: BoxShape.circle),
          child: Icon(Icons.delivery_dining_rounded, color: c.accentDeep),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rated == null ? 'How was your delivery?' : 'You rated $first',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.ink)),
            const SizedBox(height: 3),
            rated == null
                ? Text(name.isEmpty ? 'Rate the delivery partner' : 'Delivered by $name', style: TextStyle(fontSize: 12.5, color: c.muted))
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
            content: Text(skipped.isEmpty ? "These items can't be ordered at the moment." : "These items can't be ordered at the moment:\n\n• ${skipped.join('\n• ')}"),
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
      if (mounted) showSnack(context, apiMessage(e, "Couldn't add the items. Please try again."), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => GradientButton(
        label: 'Buy again',
        leadingIcon: Icons.replay_rounded,
        loading: _busy,
        onPressed: _busy ? null : _buyAgain,
      );
}
