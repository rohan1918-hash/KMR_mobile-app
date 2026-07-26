import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../orders/models/order_model.dart';

/// Thin API layer for placing an order and confirming its payment.
class CheckoutService {
  const CheckoutService._();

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
