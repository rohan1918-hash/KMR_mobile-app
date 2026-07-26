import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/cart_model.dart';

final cartProvider =
    AsyncNotifierProvider<CartNotifier, CartData>(CartNotifier.new);

class CartNotifier extends AsyncNotifier<CartData> {
  @override
  Future<CartData> build() => _fetch();

  Future<CartData> _fetch() async {
    try {
      final res = await ApiClient.dio.get(ApiConstants.cart);
      return CartData.fromJson(res.data as Map<String, dynamic>);
    } catch (_) {
      return const CartData.empty();
    }
  }

  Future<void> addToCart(int shopProductId, {int quantity = 1}) async {
    try {
      final res = await ApiClient.dio.post(
        '${ApiConstants.cart}/$shopProductId',
        queryParameters: {'quantity': quantity},
      );
      state = AsyncValue.data(
          CartData.fromJson(res.data as Map<String, dynamic>));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateQuantity(int cartItemId, int quantity) async {
    try {
      final res = await ApiClient.dio.put(
        '${ApiConstants.cart}/$cartItemId',
        queryParameters: {'quantity': quantity},
      );
      state = AsyncValue.data(
          CartData.fromJson(res.data as Map<String, dynamic>));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> removeItem(int cartItemId) async {
    try {
      final res =
          await ApiClient.dio.delete('${ApiConstants.cart}/$cartItemId');
      state = AsyncValue.data(
          CartData.fromJson(res.data as Map<String, dynamic>));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> clearCart() async {
    try {
      await ApiClient.dio.delete(ApiConstants.cart);
      state = const AsyncValue.data(CartData.empty());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

// Quick cart-count provider (drives the badge without loading full cart)
final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).value?.totalItems ?? 0;
});
