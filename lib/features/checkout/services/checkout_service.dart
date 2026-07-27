import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../orders/models/order_model.dart';
import '../models/coupon_models.dart';

/// Thin API layer for placing an order and confirming its payment.
class CheckoutService {
  const CheckoutService._();

  /// Preview a coupon against the current cart total.
  static Future<CouponResult> previewCoupon(String code, double cartTotal) async {
    final res = await ApiClient.dio.post('${ApiConstants.coupons}/apply',
        data: {'code': code, 'cartTotal': cartTotal});
    return CouponResult.fromJson(res.data as Map<String, dynamic>);
  }

  /// Offers the user can currently apply.
  static Future<List<AvailableCoupon>> availableCoupons() async {
    final res = await ApiClient.dio.get(ApiConstants.coupons);
    return (res.data as List)
        .map((e) => AvailableCoupon.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/orders — creates the order from the current cart.
  static Future<PlaceOrderResult> placeOrder({
    required int addressId,
    required String paymentMethod, // COD | ONLINE
    String? couponCode,
  }) async {
    final res = await ApiClient.dio.post(ApiConstants.orders, data: {
      'addressId': addressId,
      'paymentMethod': paymentMethod,
      if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode,
    });
    return PlaceOrderResult.fromJson(res.data as Map<String, dynamic>);
  }

  /// POST /api/orders/{id}/payment/verify — confirm an online payment.
  static Future<void> verifyPayment(
    int orderId, {
    required String razorpayPaymentId,
    String? razorpaySignature,
  }) async {
    await ApiClient.dio.post('${ApiConstants.orders}/$orderId/payment/verify', data: {
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
    });
  }
}
