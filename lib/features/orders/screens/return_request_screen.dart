import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../../core/widgets/vr_skeletons.dart';
import '../models/return_model.dart';
import '../providers/return_provider.dart';

final _rupee = NumberFormat('#,##,##0.##', 'en_IN');

/// Choose the items (and how many) to return, say why, and send the request.
class ReturnRequestScreen extends ConsumerStatefulWidget {
  final int orderId;
  final String orderNumber;
  const ReturnRequestScreen({super.key, required this.orderId, required this.orderNumber});

  @override
  ConsumerState<ReturnRequestScreen> createState() => _ReturnRequestScreenState();
}

class _ReturnRequestScreenState extends ConsumerState<ReturnRequestScreen> {
  static const _reasons = [
    'Damaged or broken',
    'Defective or not working',
    'Expired or spoiled',
    'Wrong item sent',
    'Item missing from the order',
    'Other',
  ];

  final _qty = <int, int>{};
  String? _reason;
  final _details = TextEditingController();
  final _upi = TextEditingController();
  double? _refund;
  bool _quoting = false;
  bool _busy = false;
  String? _error;
  Timer? _debounce;

  @override
  void dispose() {
    _details.dispose();
    _upi.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  bool get _anySelected => _qty.values.any((q) => q > 0);

  void _setQty(int id, int q) {
    setState(() {
      _qty[id] = q;
      _refund = null;
    });
    _debounce?.cancel();
    if (!_anySelected) return;
    _debounce = Timer(const Duration(milliseconds: 350), _quote);
  }

  Future<void> _quote() async {
    setState(() => _quoting = true);
    try {
      final v = await ReturnApi.quote(widget.orderId, Map.of(_qty));
      if (mounted) setState(() => _refund = v);
    } catch (e) {
      if (mounted) setState(() => _error = apiMessage(e));
    } finally {
      if (mounted) setState(() => _quoting = false);
    }
  }

  Future<void> _submit(OrderReturnState s) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ReturnApi.create(
        widget.orderId,
        qty: Map.of(_qty),
        reason: _reason!,
        details: _details.text.trim(),
        refundUpi: s.paymentMethod == 'COD' ? _upi.text.trim() : null,
      );
      ref.invalidate(orderReturnProvider(widget.orderId));
      if (!mounted) return;
      showSnack(context, "Return requested. We'll let you know once it's reviewed.");
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = apiMessage(e, "Couldn't send your return. Try again."));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    final async = ref.watch(orderReturnProvider(widget.orderId));
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: const Text('Return items')),
      body: async.when(
        loading: () => const VrListSkeleton(count: 3, itemHeight: 140),
        error: (e, _) => ErrorView(error: e, title: "Couldn't load this order", onRetry: () => ref.invalidate(orderReturnProvider(widget.orderId))),
        data: (s) => s.open
            ? _form(s)
            : EmptyState(
                icon: Icons.assignment_return_outlined,
                title: 'Return window closed',
                message: s.message ?? "This order can't be returned.",
              ),
      ),
    );
  }

  Widget _form(OrderReturnState s) {
    final c = context.vr;
    final cod = s.paymentMethod == 'COD';
    final upiOk = !cod || RegExp(r'^[A-Za-z0-9._-]{2,64}@[A-Za-z][A-Za-z0-9.]{1,32}$').hasMatch(_upi.text.trim());
    final ready = _anySelected && _reason != null && upiOk && _refund != null && !_quoting;
    return VrConstrained(
      maxWidth: 720,
      child: ListView(padding: const EdgeInsets.all(14), children: [
        _card(
          'Which items?',
          Column(children: [for (final it in s.items) _itemRow(it)]),
        ),
        const SizedBox(height: 12),
        _card(
          'Why are you returning it?',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final r in _reasons)
                ChoiceChip(
                  label: Text(r),
                  selected: _reason == r,
                  onSelected: (_) => setState(() => _reason = r),
                ),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: _details,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(hintText: 'Tell us more (optional)', counterText: ''),
            ),
          ]),
        ),
        if (cod) ...[
          const SizedBox(height: 12),
          _card(
            'Where should we send your refund?',
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('You paid cash, so we send the refund to your UPI ID.', style: TextStyle(fontSize: 12.5, color: c.muted)),
              const SizedBox(height: 10),
              TextField(
                controller: _upi,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'yourname@okbank'),
                onChanged: (_) => setState(() {}),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        _card(
          'How it works',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _step('1', 'Customer care reviews your request.'),
            _step('2', 'A delivery partner comes to collect the item and checks it.'),
            _step('3', 'Give them the pickup code shown in this app once they have it.'),
            _step('4', cod ? 'Your refund is approved and sent to your UPI ID, within 3 days.' : 'Your refund is approved and sent to your original payment method, within 3 days.'),
          ]),
        ),
        const SizedBox(height: 16),
        if (_anySelected)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Refund if approved', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.ink)),
              _quoting || _refund == null
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent))
                  : Text('₹${_rupee.format(_refund)}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.ink)),
            ]),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_error!, style: const TextStyle(color: Brand.danger, fontSize: 13)),
          ),
        GradientButton(
          label: !_anySelected
              ? 'Choose the items'
              : _reason == null
                  ? 'Choose a reason'
                  : !upiOk
                      ? 'Enter your UPI ID'
                      : 'Request return',
          loading: _busy,
          onPressed: ready ? () => _submit(s) : null,
        ),
        const SizedBox(height: 8),
        Text(
          'Returns are accepted within ${s.windowDays} days of delivery. Promo-code savings are shared across the items, '
          'so a returned item is refunded at what you paid for it.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: c.muted),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _itemRow(ReturnLine it) {
    final c = context.vr;
    final q = _qty[it.orderItemId] ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Checkbox(value: q > 0, onChanged: (v) => _setQty(it.orderItemId, v == true ? it.quantity : 0)),
        VrImage(url: it.imageUrl, width: 46, height: 46, fit: BoxFit.cover, radius: 10),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(it.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.ink)),
            Text('₹${_rupee.format(it.price)} each · bought ${it.quantity}', style: TextStyle(fontSize: 11.5, color: c.muted)),
          ]),
        ),
        if (it.quantity > 1 && q > 0)
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: q > 1 ? () => _setQty(it.orderItemId, q - 1) : null,
              icon: const Icon(Icons.remove_circle_outline, size: 20),
            ),
            Text('$q', style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: q < it.quantity ? () => _setQty(it.orderItemId, q + 1) : null,
              icon: const Icon(Icons.add_circle_outline, size: 20),
            ),
          ]),
      ]),
    );
  }

  Widget _step(String n, String text) {
    final c = context.vr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: c.accentTile,
          child: Text(n, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c.accentDeep)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, height: 1.4, color: c.inkSoft))),
      ]),
    );
  }

  Widget _card(String title, Widget child) {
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
}

/// Return status on the order screen: what happens next, the pickup code, the refund.
class ReturnStatusCard extends ConsumerWidget {
  final int orderId;
  final OrderReturnInfo r;
  const ReturnStatusCard({super.key, required this.orderId, required this.r});

  (String, String, Color) _state(BuildContext context) {
    final c = context.vr;
    final amount = '₹${_rupee.format(r.refundAmount)}';
    return switch (r.status) {
      'REQUESTED' => ('Return requested', "Customer care is reviewing it. We'll let you know soon.", c.accentDeep),
      'PICKUP_ASSIGNED' => (
          'Pickup scheduled',
          '${r.riderName ?? 'A delivery partner'} will collect it. Give them the code below only after they have checked and taken the item.',
          c.accentDeep
        ),
      'PICKUP_FAILED' => ('Pickup not completed', '${r.failReason ?? ''} Customer care will contact you.', Brand.danger),
      'REJECTED' => ('Return not approved', r.rejectReason ?? '', Brand.danger),
      'CANCELLED' => ('Return withdrawn', 'You cancelled this return.', c.muted),
      _ => !r.refundApproved
          ? ('Item collected', 'Your refund of $amount will be approved shortly (within 3 days).', c.accentDeep)
          : r.refundStatus == 'SUCCESS'
              ? ('Refunded', '$amount has been refunded.', Brand.success)
              : r.refundStatus == 'FAILED'
                  ? ('Refund delayed', "Your refund of $amount didn't go through yet. We're retrying it.", Brand.danger)
                  : r.refundUpi != null
                      ? ('Refund approved', '$amount will be sent to ${r.refundUpi} within 3 days.', Brand.success)
                      : ('Refund approved', '$amount is on its way to your original payment method. UPI takes 1–3 working days, cards 5–7.', Brand.success),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final (title, body, color) = _state(context);
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.assignment_return_outlined, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: color))),
          Text('₹${_rupee.format(r.refundAmount)}', style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
        ]),
        const SizedBox(height: 6),
        Text(body, style: TextStyle(fontSize: 13, height: 1.4, color: c.ink)),
        const SizedBox(height: 6),
        Text(r.items.map((i) => '${i.name} × ${i.quantity}').join(', '), style: TextStyle(fontSize: 12, color: c.muted)),
        if (r.pickupCode != null) ...[
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.accentLine)),
              child: Column(children: [
                Text('Pickup code', style: TextStyle(fontSize: 11.5, color: c.muted)),
                Text(r.pickupCode!, style: TextStyle(fontSize: 28, letterSpacing: 10, fontWeight: FontWeight.w800, color: c.ink)),
              ]),
            ),
          ),
        ],
        if (r.canCancel) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () async {
                try {
                  await ReturnApi.cancel(orderId);
                  ref.invalidate(orderReturnProvider(orderId));
                  if (context.mounted) showSnack(context, 'Return withdrawn');
                } catch (e) {
                  if (context.mounted) showSnack(context, apiMessage(e), error: true);
                }
              },
              child: const Text('Withdraw return'),
            ),
          ),
        ],
      ]),
    );
  }
}
