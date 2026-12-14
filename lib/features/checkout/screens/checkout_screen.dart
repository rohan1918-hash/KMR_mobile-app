import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../address/models/address_model.dart';
import '../../address/providers/address_provider.dart';
import '../../address/screens/address_form_screen.dart';
import '../../address/screens/address_list_screen.dart';
import '../../cart/models/cart_model.dart';
import '../../cart/providers/cart_provider.dart';
import '../../legal/screens/legal_center_screen.dart';
import '../../orders/models/order_model.dart';
import '../../orders/providers/orders_provider.dart';
import '../models/coupon_models.dart';
import '../services/checkout_service.dart';
import '../services/payment_flow.dart';
import 'order_confirmation_screen.dart';
import '../../../core/widgets/async_view.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  AddressModel? _address;
  String _method =
      'COD'; // COD | ONLINE (online only when the server turns it on)
  bool _placing = false;
  final _couponCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  CouponResult? _appliedCoupon;
  bool _applyingCoupon = false;

  @override
  void dispose() {
    _couponCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _ensureAddress(List<AddressModel> list) {
    if (_address != null && list.any((a) => a.id == _address!.id)) return;
    _address = list.isEmpty
        ? null
        : list.firstWhere((a) => a.isDefault, orElse: () => list.first);
  }

  double get _discount => (_appliedCoupon != null && _appliedCoupon!.valid)
      ? _appliedCoupon!.discount
      : 0;

  String _error(Object e) {
    if (e is DioException && e.response?.data is Map) {
      final m = (e.response!.data as Map)['message'];
      if (m != null && m.toString().isNotEmpty) return m.toString();
    }
    if (e is DioException && e.type == DioExceptionType.connectionError)
      return "You're offline. Check your connection.";
    return "Couldn't place your order. Please try again.";
  }

  Future<void> _placeOrder() async {
    if (_address == null) {
      showSnack(context, 'Add a delivery address first', error: true);
      return;
    }
    if (_address!.latitude == null) {
      final fix = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Pin your address on the map'),
          content: const Text(
            'This address has no map pin, so the delivery fee and route may be less accurate. Add the pin now?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continue anyway'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Add pin'),
            ),
          ],
        ),
      );
      if (fix == true && mounted) {
        final saved = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => AddressFormScreen(existing: _address),
          ),
        );
        if (saved == true) ref.invalidate(addressProvider);
        return;
      }
    }
    setState(() => _placing = true);
    try {
      final result = await CheckoutService.placeOrder(
        addressId: _address!.id,
        paymentMethod: _method,
        couponCode: (_appliedCoupon != null && _appliedCoupon!.valid)
            ? _appliedCoupon!.code
            : null,
        note: _noteCtrl.text,
      );
      ref.invalidate(ordersProvider);
      if (!result.isOnline) {
        ref.invalidate(cartProvider);
        _goToConfirmation(result, paid: false);
        return;
      }
      final status = await PaymentFlow.run(
        checkoutRef: result.checkoutRef,
        gateway: result.gateway,
        environment: result.environment,
        gatewayOrderId: result.gatewayOrderId,
        paymentSessionId: result.paymentSessionId,
      );
      if (!mounted) return;
      ref.invalidate(ordersProvider);
      switch (status) {
        case PayResult.paid:
          ref.invalidate(cartProvider);
          _goToConfirmation(result, paid: true);
        case PayResult.pending:
          ref.invalidate(cartProvider);
          _goToConfirmation(result, paid: false, pending: true);
        case PayResult.failed:
        case PayResult.cancelled:
          setState(() => _placing = false);
          await _paymentIncomplete(result, status == PayResult.cancelled);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      showSnack(context, _error(e), error: true);
      if (e is DioException && e.response?.statusCode == 409)
        ref.invalidate(cartProvider);
    }
  }

  Future<void> _paymentIncomplete(PlaceOrderResult r, bool cancelled) async {
    final retry = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(cancelled ? 'Payment not completed' : 'Payment failed'),
        content: Text(
          cancelled
              ? 'You left the payment screen. Your order is saved for 30 minutes — pay now to confirm it.'
              : 'The payment didn\'t go through. No money was taken. Try again, or choose another method.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pay now'),
          ),
        ],
      ),
    );
    if (retry != true || !mounted) return;
    setState(() => _placing = true);
    try {
      final status = await PaymentFlow.retry(r.checkoutRef);
      if (!mounted) return;
      ref.invalidate(ordersProvider);
      if (status == PayResult.paid || status == PayResult.pending) {
        ref.invalidate(cartProvider);
        _goToConfirmation(
          r,
          paid: status == PayResult.paid,
          pending: status == PayResult.pending,
        );
      } else {
        setState(() => _placing = false);
        showSnack(
          context,
          'Payment still not complete. You can pay from My Orders within 30 minutes.',
          error: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      showSnack(context, _error(e), error: true);
    }
  }

  void _goToConfirmation(
    PlaceOrderResult r, {
    required bool paid,
    bool pending = false,
  }) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderConfirmationScreen(
          result: r,
          paid: paid,
          paymentPending: pending,
        ),
      ),
    );
  }

  Future<void> _applyCoupon(double cartTotal) async {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _applyingCoupon = true);
    try {
      final res = await CheckoutService.previewCoupon(code, cartTotal);
      setState(() {
        _applyingCoupon = false;
        _appliedCoupon = res;
      });
      if (!res.valid && mounted) showSnack(context, res.message, error: true);
    } catch (_) {
      setState(() => _applyingCoupon = false);
      if (mounted)
        showSnack(
          context,
          "Couldn't apply the coupon. Try again.",
          error: true,
        );
    }
  }

  Future<void> _showOffers(double cartTotal) async {
    List<AvailableCoupon> offers;
    try {
      offers = await CheckoutService.availableCoupons();
    } catch (_) {
      if (mounted) showSnack(context, "Couldn't load offers.", error: true);
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: offers.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(28),
                child: Text('No offers available right now'),
              )
            : ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  const Text(
                    'Available offers',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                  ),
                  const SizedBox(height: 10),
                  for (final o in offers)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Brand.lavender,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Brand.lavenderLine),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_offer_rounded,
                            color: Brand.violet,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  o.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                if (o.description != null)
                                  Text(
                                    o.description!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Brand.muted,
                                    ),
                                  ),
                                if (o.minCartValue > 0)
                                  Text(
                                    'On orders above ${rupees(o.minCartValue)}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Brand.faint,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _couponCtrl.text = o.code;
                              _applyCoupon(cartTotal);
                            },
                            child: const Text('Apply'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final addressAsync = ref.watch(addressProvider);
    final addresses = addressAsync.valueOrNull;
    if (addresses != null) _ensureAddress(addresses);
    final baseCart = ref.watch(cartProvider).valueOrNull;
    final quote = _address == null
        ? null
        : ref.watch(cartQuoteProvider(_address!.id)).valueOrNull;
    final cart = quote ?? baseCart;
    final cfg = ref.watch(appConfigProvider).valueOrNull;

    final empty = cart == null || cart.items.isEmpty;
    final subtotal = cart?.subtotal ?? 0;
    final delivery = cart?.deliveryCharge ?? 0;
    final payable = ((cart?.totalAmount ?? 0) - _discount)
        .clamp(0, double.infinity)
        .toDouble();
    final codAllowed =
        cfg == null || (cfg.codEnabled && payable <= cfg.codMaxAmount);
    final onlineAllowed = cfg?.onlinePaymentsEnabled == true;
    if (!onlineAllowed) _method = 'COD';
    if (!codAllowed && onlineAllowed && _method == 'COD') _method = 'ONLINE';
    // Cash on delivery only, and this order is over its limit (or COD is paused): can't place it.
    final blocked = !onlineAllowed && !codAllowed;
    final closed = cart?.closedShops ?? const [];
    // Outside the delivery area: known at once from the pin, confirmed by the server's quote.
    final a = _address;
    final areaProblem = (a == null || a.latitude == null || a.longitude == null)
        ? null
        : ServiceArea.current?.problem(
            a.latitude!,
            a.longitude!,
            pincode: a.pincode,
          );
    final notDeliverable =
        areaProblem ??
        (quote != null && !quote.deliverable ? quote.deliveryNotice : null);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: empty
          ? const EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                if (notDeliverable != null) ...[
                  NoticeBox(
                    icon: Icons.location_off_outlined,
                    fg: Brand.danger,
                    bg: Brand.dangerBg,
                    text:
                        '$notDeliverable Choose or add an address inside our delivery area to place this order.',
                  ),
                  const SizedBox(height: 12),
                ],
                if (closed.isNotEmpty) ...[
                  NoticeBox(
                    icon: Icons.storefront_outlined,
                    fg: Brand.danger,
                    bg: Brand.dangerBg,
                    text:
                        '${closed.join(', ')} ${closed.length == 1 ? "isn't" : "aren't"} taking orders right now. '
                        'Remove ${closed.length == 1 ? 'its' : 'their'} items from your cart to continue.',
                  ),
                  const SizedBox(height: 12),
                ],
                _Section(
                  title: 'Delivery address',
                  icon: Icons.location_on_outlined,
                  child: addressAsync.view(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(8),
                      child: LinearProgressIndicator(),
                    ),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(addressProvider),
                      child: const Text('Retry loading addresses'),
                    ),
                    data: (_) => _address == null
                        ? _addAddressPrompt()
                        : _addressBlock(_address!),
                  ),
                ),
                if (cart.deliveries.length > 1) ...[
                  const SizedBox(height: 12),
                  NoticeBox(
                    icon: Icons.local_shipping_outlined,
                    text:
                        'Your items come from ${cart.deliveries.length} shops, so they arrive in '
                        '${cart.deliveries.length} separate deliveries.',
                  ),
                ],
                const SizedBox(height: 12),
                _Section(
                  title: 'Payment',
                  icon: Icons.account_balance_wallet_outlined,
                  child: Column(
                    children: [
                      if (onlineAllowed) ...[
                        _paymentOption(
                          'ONLINE',
                          Icons.bolt_rounded,
                          'Pay online',
                          'UPI, cards, net banking & wallets — secured by Cashfree',
                        ),
                        const Divider(),
                      ],
                      _paymentOption(
                        'COD',
                        Icons.payments_outlined,
                        'Cash on delivery',
                        codAllowed
                            ? 'Pay by cash or UPI QR to the delivery partner when it arrives'
                            : !cfg.codEnabled
                            ? 'Not available right now'
                            : 'Available for orders up to ${rupees(cfg.codMaxAmount)}',
                        enabled: codAllowed,
                      ),
                      if (blocked)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            !cfg.codEnabled
                                ? 'Ordering is paused right now. Please try again later.'
                                : 'Orders can be up to ${rupees(cfg.codMaxAmount)} for now. Remove some items to continue.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Brand.danger,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Section(
                  title: 'Offers',
                  icon: Icons.local_offer_outlined,
                  child: _couponBlock(subtotal),
                ),
                const SizedBox(height: 12),
                _Section(
                  title: 'Note for the shop (optional)',
                  icon: Icons.edit_note_rounded,
                  child: TextField(
                    controller: _noteCtrl,
                    maxLength: 300,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Ring the bell twice, gift wrap please',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _Section(
                  title: 'Bill details',
                  icon: Icons.receipt_long_outlined,
                  child: Column(
                    children: [
                      _row(
                        'Price (${cart.totalItems} ${cart.totalItems == 1 ? 'item' : 'items'})',
                        cart.subtotal + cart.totalSavings,
                      ),
                      if (cart.totalSavings > 0)
                        _row(
                          'Discount',
                          -cart.totalSavings,
                          color: Brand.success,
                        ),
                      if (cart.deliveries.isNotEmpty)
                        for (final d in cart.deliveries) ...[
                          _row(
                            'Delivery · ${d.shopName}${d.distanceKm != null ? ' (${d.distanceKm!.toStringAsFixed(1)} km)' : ''}',
                            (d.deliveryCharge - d.lateNightFee - d.surgeFee)
                                .clamp(0, double.infinity)
                                .toDouble(),
                          ),
                          if (d.lateNightFee > 0)
                            _row(
                              'Late-night fee · ${d.shopName}',
                              d.lateNightFee,
                            ),
                          if (d.surgeFee > 0)
                            _row('Surge fee · ${d.shopName}', d.surgeFee),
                        ]
                      else ...[
                        _row(
                          'Delivery fee',
                          (delivery - cart.lateNightFee - cart.surgeFee)
                              .clamp(0, double.infinity)
                              .toDouble(),
                          valueLabel: delivery == 0 ? 'FREE' : null,
                        ),
                        if (cart.lateNightFee > 0)
                          _row('Late-night fee', cart.lateNightFee),
                        if (cart.surgeFee > 0) _row('Surge fee', cart.surgeFee),
                      ],
                      if (_discount > 0)
                        _row(
                          'Promo code ${_appliedCoupon!.code}',
                          -_discount,
                          color: Brand.success,
                        ),
                      const Divider(height: 22),
                      _row('To pay', payable, bold: true),
                      if (cart.totalSavings + _discount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'You save ₹${(cart.totalSavings + _discount).round()} on this order',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Brand.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Brand.muted,
                      height: 1.5,
                    ),
                    children: [
                      const TextSpan(
                        text: 'By placing this order you agree to the ',
                      ),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LegalCenterScreen(),
                            ),
                          ),
                          child: const Text(
                            'Terms, Privacy, Refund & Shipping policies',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Brand.violet,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const TextSpan(
                        text:
                            '. Products are sold by the shops listed on each order.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: empty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Brand.line)),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'To pay',
                          style: TextStyle(fontSize: 11.5, color: Brand.muted),
                        ),
                        Text(
                          rupees(payable),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GradientButton(
                        label: _method == 'COD'
                            ? 'Place order'
                            : 'Pay ${rupees(payable)}',
                        trailingIcon: Icons.arrow_forward_rounded,
                        loading: _placing,
                        onPressed:
                            (_placing ||
                                closed.isNotEmpty ||
                                _address == null ||
                                blocked ||
                                notDeliverable != null)
                            ? null
                            : _placeOrder,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // ── pieces ──────────────────────────────────────────────────────────────────

  Widget _couponBlock(double cartTotal) {
    if (_appliedCoupon != null && _appliedCoupon!.valid) {
      return Row(
        children: [
          const Icon(Icons.verified_rounded, color: Brand.success, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "'${_appliedCoupon!.code}' applied",
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Brand.success,
                  ),
                ),
                Text(
                  'You save ${rupees(_discount)}',
                  style: const TextStyle(fontSize: 12.5, color: Brand.muted),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _appliedCoupon = null;
              _couponCtrl.clear();
            }),
            child: const Text('Remove'),
          ),
        ],
      );
    }
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _couponCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Enter coupon code',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: _applyingCoupon ? null : () => _applyCoupon(cartTotal),
              child: _applyingCoupon
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Apply'),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => _showOffers(cartTotal),
            icon: const Icon(Icons.local_offer_outlined, size: 16),
            label: const Text('View available offers'),
          ),
        ),
      ],
    );
  }

  Widget _addressBlock(AddressModel a) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusPill(
                  label: a.type,
                  fg: Brand.violet,
                  bg: Brand.lavenderTile,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${a.name} · ${a.phone}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              a.shortLine,
              style: const TextStyle(
                color: Brand.muted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            if (a.latitude == null)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'No map pin — tap Change to add one',
                  style: TextStyle(color: Brand.warning, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      TextButton(
        onPressed: () async {
          final picked = await Navigator.push<AddressModel>(
            context,
            MaterialPageRoute(
              builder: (_) => const AddressListScreen(selectable: true),
            ),
          );
          if (picked != null) setState(() => _address = picked);
        },
        child: const Text('Change'),
      ),
    ],
  );

  Widget _addAddressPrompt() => Row(
    children: [
      const Expanded(
        child: Text(
          'No delivery address yet',
          style: TextStyle(color: Brand.muted),
        ),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
        onPressed: () async {
          final added = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AddressFormScreen()),
          );
          if (added == true) ref.invalidate(addressProvider);
        },
        child: const Text('Add address'),
      ),
    ],
  );

  Widget _paymentOption(
    String value,
    IconData icon,
    String title,
    String subtitle, {
    bool enabled = true,
  }) {
    final selected = _method == value;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => setState(() => _method = value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? Brand.lavenderTile : Brand.page,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: selected ? Brand.violet : Brand.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Brand.muted),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? Brand.violet : Brand.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(
    String label,
    double value, {
    bool bold = false,
    String? valueLabel,
    Color? color,
  }) {
    final text = valueLabel ?? '${value < 0 ? '− ' : ''}${rupees(value.abs())}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: bold ? 15.5 : 13.5,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: bold ? Brand.ink : Brand.inkSoft,
              ),
            ),
          ),
          Text(
            text,
            style: TextStyle(
              fontSize: bold ? 17 : 13.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: color ?? Brand.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: Brand.violet),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}
