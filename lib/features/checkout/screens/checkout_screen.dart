import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../address/models/address_model.dart';
import '../../address/providers/address_provider.dart';
import '../../address/screens/address_list_screen.dart';
import '../../address/screens/address_form_screen.dart';
import '../../cart/providers/cart_provider.dart';
import '../../orders/models/order_model.dart';
import '../../orders/providers/orders_provider.dart';
import '../models/coupon_models.dart';
import '../services/checkout_service.dart';
import '../../legal/screens/legal_hub_screen.dart';
import 'order_confirmation_screen.dart';

final _rupee = NumberFormat('#,##,##0', 'en_IN');

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  AddressModel? _address;
  String _method = 'ONLINE'; // ONLINE | COD
  bool _placing = false;
  Razorpay? _razorpay;
  int? _pendingOrderId; // order awaiting Razorpay result

  final _couponCtrl = TextEditingController();
  CouponResult? _appliedCoupon;
  bool _applyingCoupon = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  @override
  void dispose() {
    _razorpay?.clear();
    _couponCtrl.dispose();
    super.dispose();
  }

  void _ensureAddress(List<AddressModel> list) {
    if (_address != null && list.any((a) => a.id == _address!.id)) return;
    if (list.isNotEmpty) {
      _address = list.firstWhere((a) => a.isDefault, orElse: () => list.first);
    } else {
      _address = null;
    }
  }

  Future<void> _placeOrder(double amountPayable) async {
    if (_address == null) {
      _snack('Please select a delivery address');
      return;
    }
    setState(() => _placing = true);
    try {
      final result = await CheckoutService.placeOrder(
        addressId: _address!.id,
        paymentMethod: _method,
        couponCode: (_appliedCoupon != null && _appliedCoupon!.valid)
            ? _appliedCoupon!.code
            : null,
      );
      // Cart is emptied server-side once the order is created.
      ref.invalidate(cartProvider);
      ref.invalidate(ordersProvider);

      if (!result.isOnline) {
        _goToConfirmation(result); // COD — done
        return;
      }
      if (result.hasLiveGateway) {
        _pendingOrderId = result.orderId;
        _openRazorpay(result);
      } else {
        // Dev-mode: backend has no live keys, so simulate a successful payment.
        await CheckoutService.verifyPayment(result.orderId,
            razorpayPaymentId: 'pay_dev_simulated', razorpaySignature: 'dev');
        _goToConfirmation(result, simulated: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _placing = false);
        _snack('Could not place order. Please try again.');
      }
    }
  }

  void _openRazorpay(PlaceOrderResult r) {
    _razorpay?.open({
      'key': r.razorpayKeyId,
      'order_id': r.razorpayOrderId,
      'amount': (r.amountPayable * 100).round(),
      'currency': 'INR',
      'name': 'Valley Rush',
      'description': 'Order ${r.orderNumber}',
      'prefill': {'contact': _address?.phone ?? '', 'email': ''},
      'theme': {'color': '#FF9900'},
    });
    // Keep _placing true while the sheet is open; result handlers reset it.
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse resp) async {
    final orderId = _pendingOrderId;
    if (orderId == null) return;
    try {
      await CheckoutService.verifyPayment(orderId,
          razorpayPaymentId: resp.paymentId ?? '',
          razorpaySignature: resp.signature);
      ref.invalidate(ordersProvider);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OrderConfirmationScreen(
                orderId: orderId, orderNumber: null, paymentDone: true),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _placing = false);
        _snack('Payment received but confirmation failed. Check My Orders.');
      }
    }
  }

  void _onPaymentError(PaymentFailureResponse resp) {
    if (mounted) {
      setState(() => _placing = false);
      _snack('Payment failed or cancelled. Your order is saved as pending in My Orders.');
    }
  }

  void _onExternalWallet(ExternalWalletResponse resp) {/* handled by Razorpay UI */}

  void _goToConfirmation(PlaceOrderResult r, {bool simulated = false}) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderConfirmationScreen(
          orderId: r.orderId,
          orderNumber: r.orderNumber,
          paymentDone: !r.isOnline ? false : true,
          codOrder: !r.isOnline,
          simulated: simulated,
        ),
      ),
    );
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m)));

  double get _discount =>
      (_appliedCoupon != null && _appliedCoupon!.valid) ? _appliedCoupon!.discount : 0;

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
      if (!res.valid) _snack(res.message);
    } catch (_) {
      setState(() => _applyingCoupon = false);
      _snack('Could not apply coupon. Try again.');
    }
  }

  void _removeCoupon() => setState(() {
        _appliedCoupon = null;
        _couponCtrl.clear();
      });

  Future<void> _showOffers(double cartTotal) async {
    try {
      final offers = await CheckoutService.availableCoupons();
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (ctx) => SafeArea(
          child: offers.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No offers available right now'))
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(8),
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Available offers',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    ...offers.map((o) => ListTile(
                          leading: const Icon(Icons.local_offer_outlined,
                              color: AppColors.primary),
                          title: Text(o.code,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: o.description != null ? Text(o.description!) : null,
                          trailing: TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _couponCtrl.text = o.code;
                              _applyCoupon(cartTotal);
                            },
                            child: const Text('Apply'),
                          ),
                        )),
                  ],
                ),
        ),
      );
    } catch (_) {
      _snack('Could not load offers.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).value;
    final addressAsync = ref.watch(addressProvider);

    final subtotal = cart?.subtotal ?? 0;
    final productFee = cart?.productFee ?? subtotal;
    final gst = cart?.gst ?? 0;
    final delivery = cart?.deliveryCharge ?? 0;
    final total = cart?.totalAmount ?? 0;
    final savings = cart?.totalSavings ?? 0;
    final empty = cart == null || cart.items.isEmpty;
    final payable = (total - _discount).clamp(0, double.infinity).toDouble();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        title: const Text('Checkout',
            style: TextStyle(color: Colors.white, fontSize: 18)),
      ),
      body: empty
          ? const Center(
              child: Text('Your cart is empty',
                  style: TextStyle(color: AppColors.textGrey)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                // ── Delivery address ─────────────────────────────
                _sectionCard(
                  title: '1. Delivery Address',
                  child: addressAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    ),
                    error: (_, _) => TextButton(
                        onPressed: () => ref.invalidate(addressProvider),
                        child: const Text('Retry loading addresses')),
                    data: (list) {
                      _ensureAddress(list);
                      if (_address == null) {
                        return _addAddressPrompt();
                      }
                      return _addressBlock(_address!);
                    },
                  ),
                ),

                // ── Payment method ───────────────────────────────
                _sectionCard(
                  title: '2. Payment Method',
                  child: Column(
                    children: [
                      _paymentOption(
                        value: 'ONLINE',
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Pay Online',
                        subtitle: 'UPI, Cards, Net Banking & Wallets (Razorpay)',
                      ),
                      const Divider(height: 1),
                      _paymentOption(
                        value: 'COD',
                        icon: Icons.payments_outlined,
                        title: 'Cash on Delivery',
                        subtitle: 'Pay in cash when your order arrives',
                      ),
                    ],
                  ),
                ),

                // ── Coupon ───────────────────────────────────────
                _sectionCard(
                  title: '3. Coupon / Offers',
                  child: _couponBlock(subtotal),
                ),

                // ── Order summary ────────────────────────────────
                _sectionCard(
                  title: '4. Order Summary',
                  child: Column(
                    children: [
                      _row('Product fee (${cart.totalItems})', productFee),
                      if (gst > 0) _row('GST', gst),
                      _row('Delivery fee', delivery,
                          valueLabel: delivery == 0 ? 'FREE' : null,
                          valueColor: delivery == 0 ? AppColors.success : null),
                      if (savings > 0)
                        _row('You save', -savings, valueColor: AppColors.success),
                      if (_discount > 0)
                        _row('Coupon (${_appliedCoupon!.code})', -_discount,
                            valueColor: AppColors.success),
                      const Divider(height: 18),
                      _row('Total', payable, bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _method == 'COD'
                        ? 'You will pay ₹${_rupee.format(payable.round())} in cash on delivery.'
                        : 'You will be redirected to a secure payment screen.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Text(
                          'By placing this order you agree to our Terms & Conditions, Privacy Policy, '
                          'Cancellation & Refund Policy and Shipping Policy.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textGrey, height: 1.4),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const LegalHubScreen())),
                        child: const Text('View', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
      bottomNavigationBar: empty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 6)],
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Total payable',
                            style: TextStyle(fontSize: 11, color: AppColors.textGrey)),
                        Text('₹${_rupee.format(payable.round())}',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _placing ? null : () => _placeOrder(payable),
                          child: _placing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.black))
                              : Text(_method == 'COD' ? 'Place Order' : 'Pay ₹${_rupee.format(payable.round())}',
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // ── UI pieces ───────────────────────────────────────────────────────────────

  Widget _couponBlock(double cartTotal) {
    final applied = _appliedCoupon != null && _appliedCoupon!.valid;
    if (applied) {
      return Row(
        children: [
          const Icon(Icons.verified, color: AppColors.success, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("'${_appliedCoupon!.code}' applied",
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.success)),
                Text('You saved ₹${_rupee.format(_discount.round())}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
              ],
            ),
          ),
          TextButton(onPressed: _removeCoupon, child: const Text('Remove')),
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
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: _applyingCoupon ? null : () => _applyCoupon(cartTotal),
                child: _applyingCoupon
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Text('Apply'),
              ),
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

  Widget _sectionCard({required String title, required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Text(title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            const Divider(height: 1),
            Padding(padding: const EdgeInsets.all(12), child: child),
          ],
        ),
      );

  Widget _addressBlock(AddressModel a) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${a.name}  ·  ${a.phone}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 4),
                Text(a.shortLine,
                    style: const TextStyle(color: AppColors.textGrey, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          TextButton(
            onPressed: () async {
              final picked = await Navigator.push<AddressModel>(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddressListScreen(selectable: true)),
              );
              if (picked != null) setState(() => _address = picked);
            },
            child: const Text('Change', style: TextStyle(color: AppColors.blue)),
          ),
        ],
      );

  Widget _addAddressPrompt() => Row(
        children: [
          const Expanded(
            child: Text('No delivery address yet',
                style: TextStyle(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () async {
              final added = await Navigator.push<bool>(context,
                  MaterialPageRoute(builder: (_) => const AddressFormScreen()));
              if (added == true) ref.invalidate(addressProvider);
            },
            child: const Text('Add address'),
          ),
        ],
      );

  Widget _paymentOption({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _method == value;
    return InkWell(
      onTap: () => setState(() => _method = value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: selected ? AppColors.primary : AppColors.textGrey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 11, color: AppColors.textGrey)),
                ],
              ),
            ),
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.textGrey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, double value,
      {bool bold = false, String? valueLabel, Color? valueColor}) {
    final negative = value < 0;
    final text = valueLabel ??
        '${negative ? '- ' : ''}₹${_rupee.format(value.abs().round())}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: bold ? 15 : 13,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.normal)),
          Text(text,
              style: TextStyle(
                  fontSize: bold ? 16 : 13,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                  color: valueColor ?? AppColors.textDark)),
        ],
      ),
    );
  }
}
