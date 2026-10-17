import 'checkout_service.dart';
import 'payment_gateway.dart';

/// Final state of a payment attempt as confirmed by the server.
enum PayResult { paid, pending, failed, cancelled }

/// Runs the Cashfree sheet (or nothing in DEV mode) and then asks the server
/// for the verified status — the app never decides "paid" on its own.
class PaymentFlow {
  PaymentFlow._();

  static Future<PayResult> run({
    required String checkoutRef,
    required String? gateway,
    required String? environment,
    required String? gatewayOrderId,
    required String? paymentSessionId,
  }) async {
    final live = gateway == 'CASHFREE' && paymentSessionId != null && paymentSessionId.isNotEmpty;
    if (live) {
      final r = await PaymentGateway.pay(
        gatewayOrderId: gatewayOrderId ?? checkoutRef,
        paymentSessionId: paymentSessionId,
        environment: environment ?? 'SANDBOX',
      );
      if (r.outcome == CheckoutOutcome.cancelled) {
        // The customer may have paid in a UPI app before backing out — check anyway.
        final s = await _verifySafely(checkoutRef);
        return s == PayResult.paid ? s : PayResult.cancelled;
      }
    }
    return _verifySafely(checkoutRef);
  }

  /// Pay again for an order whose payment didn't complete.
  static Future<PayResult> retry(String checkoutRef) async {
    final r = await CheckoutService.retryPayment(checkoutRef);
    return run(
      checkoutRef: checkoutRef,
      gateway: r.gateway,
      environment: r.environment,
      gatewayOrderId: r.gatewayOrderId,
      paymentSessionId: r.paymentSessionId,
    );
  }

  static Future<PayResult> _verifySafely(String checkoutRef) async {
    // UPI confirmations can lag a few seconds behind the app returning.
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final s = await CheckoutService.verify(checkoutRef);
        if (s == 'PAID') return PayResult.paid;
        if (s == 'FAILED') return PayResult.failed;
      } catch (_) {
        // network hiccup — retry
      }
      await Future<void>.delayed(Duration(seconds: 2 + attempt * 2));
    }
    return PayResult.pending;
  }
}
