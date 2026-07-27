import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';

/// Thin API client for support tickets.
class SupportService {
  const SupportService._();

  /// Raise a support ticket. Returns true on success.
  static Future<bool> createTicket({
    int? orderId,
    required String type, // ISSUE | RETURN | EXCHANGE
    required String subject,
    String? message,
  }) async {
    final res = await ApiClient.dio.post(ApiConstants.support, data: {
      if (orderId != null) 'orderId': orderId,
      'type': type,
      'subject': subject,
      if (message != null) 'message': message,
    });
    return res.statusCode == 201 || res.statusCode == 200;
  }
}
