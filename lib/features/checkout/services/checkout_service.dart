import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../orders/models/order_model.dart';
import '../models/coupon_models.dart';

/// Retry details for a checkout whose payment failed or was abandoned.
class PaymentRetry {
  final String gateway;
  final String environment;
  final String gatewayOrderId;
  final String paymentSessionId;
  final double amountPayable;
  const PaymentRetry(this.gateway, this.environment, this.gatewayOrderId, this.paymentSessionId, this.amountPayable);
}

/// API layer for checkout: coupons, placing the order, confirming payment.
class CheckoutService {
  const CheckoutService._();

  static Future<CouponResult> previewCoupon(String code, double cartTotal) async {
    final res = await ApiClient.dio.post('${ApiConstants.coupons}/apply', data: {'code': code, 'cartTotal': cartTotal});
    return CouponResult.fromJson(res.data as Map<String, dynamic>);
  }

  static Future<CouponResult> previewCoupons(List<String> codes, double cartTotal) async {
    if (codes.length == 1) return previewCoupon(codes.first, cartTotal);
    final res = await ApiClient.dio.post('${ApiConstants.coupons}/apply', data: {'codes': codes, 'cartTotal': cartTotal});
    return CouponResult.fromJson(res.data as Map<String, dynamic>);
  }

  static Future<List<AvailableCoupon>> availableCoupons() async {
    final res = await ApiClient.dio.get(ApiConstants.coupons);
    return (res.data as List).map((e) => AvailableCoupon.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /api/orders — splits the cart into one order per shop.
  static Future<PlaceOrderResult> placeOrder({
    required int addressId,
    required String paymentMethod, // COD | ONLINE
    String? couponCode,
    List<String>? couponCodes,
    String? note,
    /// Just this part of the cart (one restaurant, or the shops); null = all of it.
    List<int>? shopIds,
  }) async {
    final normalizedCodes = couponCodes?.where((c) => c.trim().isNotEmpty).map((c) => c.trim().toUpperCase()).toList() ?? const [];
    final singleCode = couponCode ?? (normalizedCodes.length == 1 ? normalizedCodes.first : null);
    final res = await ApiClient.dio.post(ApiConstants.orders, data: {
      if (shopIds != null) 'shopIds': shopIds,
      'addressId': addressId,
      'paymentMethod': paymentMethod,
      if (singleCode != null && singleCode.isNotEmpty) 'couponCode': singleCode,
      if (normalizedCodes.length > 1) 'couponCodes': normalizedCodes,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
    return PlaceOrderResult.fromJson(res.data as Map<String, dynamic>);
  }

  /// Server re-checks with Cashfree. Returns PAID | PENDING | FAILED.
  static Future<String> verify(String checkoutRef) async {
    final res = await ApiClient.dio.post('${ApiConstants.orders}/checkout/$checkoutRef/verify');
    return ((res.data as Map)['paymentStatus'] ?? 'PENDING').toString();
  }

  static Future<PaymentRetry> retryPayment(String checkoutRef) async {
    final res = await ApiClient.dio.post('${ApiConstants.orders}/checkout/$checkoutRef/retry-payment');
    final j = res.data as Map<String, dynamic>;
    return PaymentRetry(
      (j['gateway'] ?? 'DEV').toString(),
      (j['environment'] ?? 'DEV').toString(),
      (j['gatewayOrderId'] ?? '').toString(),
      (j['paymentSessionId'] ?? '').toString(),
      (j['amountPayable'] as num? ?? 0).toDouble(),
    );
  }
}
