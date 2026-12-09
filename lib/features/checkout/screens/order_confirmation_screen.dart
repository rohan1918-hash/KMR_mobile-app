import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../../home/screens/home_screen.dart';
import '../../orders/models/order_model.dart';
import '../../orders/screens/order_detail_screen.dart';
import '../../orders/screens/orders_screen.dart';

class OrderConfirmationScreen extends ConsumerWidget {
  final PlaceOrderResult result;
  final bool paid;
  final bool paymentPending;
  const OrderConfirmationScreen({super.key, required this.result, required this.paid, this.paymentPending = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.vr;
    final cod = !result.isOnline;
    final multi = result.orders.length > 1;
    final title = paymentPending ? 'Confirming your payment' : 'Order placed!';
    final message = paymentPending
        ? "We're waiting for your bank to confirm the payment. Your order will be confirmed automatically — check My Orders in a minute."
        : cod
            ? 'Pay ${rupees(result.amountPayable)} by cash or UPI QR when it arrives.'
            : 'Payment of ${rupees(result.amountPayable)} received. The shop will confirm your order shortly.';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goShopping(context, ref);
      },
      child: Scaffold(
        backgroundColor: c.page,
        body: SafeArea(
          child: VrConstrained(
            maxWidth: 600,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 44, 24, 24), children: [
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: paymentPending ? null : Brand.hero,
                    color: paymentPending ? c.warningBg : null,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: paymentPending ? Brand.warning.withValues(alpha: 0.35) : Brand.saffron.withValues(alpha: 0.5),
                      width: 2,
                    ),
                    boxShadow: paymentPending
                        ? null
                        : [BoxShadow(color: c.accent.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 10))],
                  ),
                  child: Icon(
                    paymentPending ? Icons.hourglass_top_rounded : Icons.check_rounded,
                    color: paymentPending ? Brand.warning : Brand.saffronBright,
                    size: 52,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 14, height: 1.5)),
              const SizedBox(height: 24),
              if (multi)
                NoticeBox(
                  icon: Icons.local_shipping_outlined,
                  bg: c.infoBg,
                  text: 'Your items come from ${result.orders.length} shops, so they arrive as ${result.orders.length} separate deliveries.',
                ),
              const SizedBox(height: 12),
              for (final o in result.orders.isEmpty
                  ? [ShopOrderSummary(result.orderId, result.orderNumber, '', result.amountPayable)]
                  : result.orders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.orderId))),
                    child: Row(children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: c.accentTile, borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.storefront_outlined, color: c.accentDeep),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(o.shopName.isEmpty ? 'Order' : o.shopName, style: TextStyle(fontWeight: FontWeight.w600, color: c.ink)),
                          Text('#${o.orderNumber}', style: TextStyle(fontSize: 12, color: c.muted)),
                        ]),
                      ),
                      Text(rupees(o.total), style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
                      Icon(Icons.chevron_right_rounded, color: c.faint),
                    ]),
                  ),
                ),
              const SizedBox(height: 20),
              GradientButton(
                label: multi ? 'Track my orders' : 'Track my order',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => multi || result.orders.isEmpty
                    ? Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OrdersScreen()))
                    : Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: result.orders.first.orderId))),
              ),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: () => goShopping(context, ref), child: const Text('Continue shopping')),
            ]),
          ),
        ),
      ),
    );
  }
}
