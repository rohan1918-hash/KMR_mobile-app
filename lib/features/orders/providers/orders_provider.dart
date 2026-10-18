import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/order_model.dart';
import '../../auth/providers/auth_provider.dart';

// ── Orders list ───────────────────────────────────────────────────────────────

final ordersProvider =
    AsyncNotifierProvider<OrdersNotifier, List<OrderSummary>>(OrdersNotifier.new);

class OrdersNotifier extends AsyncNotifier<List<OrderSummary>> {
  @override
  Future<List<OrderSummary>> build() async {
    // Waits for the sign-in state and reloads whenever the user signs in or out.
    final user = await ref.watch(authProvider.future);
    if (user == null) return [];
    return _fetch();
  }

  Future<List<OrderSummary>> _fetch() async {
    final res = await ApiClient.dio.get(ApiConstants.orders);
    return (res.data as List)
        .map((e) => OrderSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

// ── Single order detail (family by id) ────────────────────────────────────────

final orderDetailProvider = AsyncNotifierProvider.autoDispose
    .family<OrderDetailNotifier, OrderDetail, int>(OrderDetailNotifier.new);

class OrderDetailNotifier
    extends AutoDisposeFamilyAsyncNotifier<OrderDetail, int> {
  @override
  Future<OrderDetail> build(int orderId) => _fetch(orderId);

  Future<OrderDetail> _fetch(int orderId) async {
    final res = await ApiClient.dio.get('${ApiConstants.orders}/$orderId');
    return OrderDetail.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> cancel(String reason) async {
    final id = arg;
    final res = await ApiClient.dio.post('${ApiConstants.orders}/$id/cancel', data: {'reason': reason});
    state = AsyncValue.data(OrderDetail.fromJson(res.data as Map<String, dynamic>));
    ref.invalidate(ordersProvider);
  }

  Future<void> reload() async {
    state = AsyncValue.data(await _fetch(arg));
    ref.invalidate(ordersProvider);
  }
}
