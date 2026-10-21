import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../models/return_model.dart';

/// Return window and the latest return for one order.
final orderReturnProvider = FutureProvider.autoDispose.family<OrderReturnState, int>((ref, orderId) async {
  final r = await ApiClient.dio.get('/api/orders/$orderId/return');
  return OrderReturnState.fromJson(r.data as Map<String, dynamic>);
});

class ReturnApi {
  static List<Map<String, int>> _items(Map<int, int> qty) => [
        for (final e in qty.entries)
          if (e.value > 0) {'orderItemId': e.key, 'quantity': e.value}
      ];

  /// What the customer would get back for these items.
  static Future<double> quote(int orderId, Map<int, int> qty) async {
    final r = await ApiClient.dio.post('/api/orders/$orderId/return/quote', data: {'items': _items(qty)});
    return ((r.data as Map)['refundAmount'] as num).toDouble();
  }

  static Future<void> create(int orderId,
      {required Map<int, int> qty, required String reason, String? details, String? refundUpi}) async {
    await ApiClient.dio.post('/api/orders/$orderId/return', data: {
      'items': _items(qty),
      'reason': reason,
      if (details != null && details.isNotEmpty) 'details': details,
      if (refundUpi != null && refundUpi.isNotEmpty) 'refundUpi': refundUpi,
    });
  }

  static Future<void> cancel(int orderId) => ApiClient.dio.post('/api/orders/$orderId/return/cancel');
}
