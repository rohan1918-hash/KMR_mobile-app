import 'dart:async';

import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cftheme/cftheme.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';

/// Outcome of the Cashfree checkout sheet. The server always re-checks the
/// payment with Cashfree, so `completed` only means "the customer finished the
/// flow" — not proof of payment.
enum CheckoutOutcome { completed, failed, cancelled }

class CheckoutResult {
  final CheckoutOutcome outcome;
  final String? message;
  const CheckoutResult(this.outcome, [this.message]);
}

/// Opens Cashfree's hosted checkout (UPI apps, cards, net banking, wallets).
class PaymentGateway {
  PaymentGateway._();

  static Future<CheckoutResult> pay({
    required String gatewayOrderId,
    required String paymentSessionId,
    required String environment, // SANDBOX | PRODUCTION
  }) {
    final done = Completer<CheckoutResult>();
    final service = CFPaymentGatewayService();
    service.setCallback(
      (orderId) {
        if (!done.isCompleted) done.complete(const CheckoutResult(CheckoutOutcome.completed));
      },
      (CFErrorResponse error, String orderId) {
        if (done.isCompleted) return;
        final code = (error.getCode() ?? '').toLowerCase();
        final cancelled = code.contains('cancel') || (error.getMessage() ?? '').toLowerCase().contains('cancel');
        done.complete(CheckoutResult(
          cancelled ? CheckoutOutcome.cancelled : CheckoutOutcome.failed,
          error.getMessage(),
        ));
      },
    );
    try {
      final session = CFSessionBuilder()
          .setEnvironment(environment == 'PRODUCTION' ? CFEnvironment.PRODUCTION : CFEnvironment.SANDBOX)
          .setOrderId(gatewayOrderId)
          .setPaymentSessionId(paymentSessionId)
          .build();
      final theme = CFThemeBuilder()
          .setNavigationBarBackgroundColorColor('#5B21B6')
          .setNavigationBarTextColor('#FFFFFF')
          .setButtonBackgroundColor('#7C3AED')
          .setButtonTextColor('#FFFFFF')
          .setPrimaryTextColor('#120E2E')
          .setSecondaryTextColor('#6E6987')
          .setBackgroundColor('#FFFFFF')
          .build();
      final payment = CFWebCheckoutPaymentBuilder().setSession(session).setTheme(theme).build();
      service.doPayment(payment);
    } catch (e) {
      if (!done.isCompleted) done.complete(const CheckoutResult(CheckoutOutcome.failed, 'Could not open the payment page. Please try again.'));
    }
    return done.future;
  }
}
