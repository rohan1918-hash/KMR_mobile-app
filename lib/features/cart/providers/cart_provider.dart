import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/cart_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/catalog_refresh.dart';

final cartProvider =
    AsyncNotifierProvider<CartNotifier, CartData>(CartNotifier.new);

class CartNotifier extends AsyncNotifier<CartData> {
  @override
  Future<CartData> build() async {
    ref.watch(catalogEpochProvider);   // prices changed: reload quietly
    // Waits for the sign-in state and reloads whenever the user signs in or out.
    final user = await ref.watch(authProvider.future);
    if (user == null) return const CartData.empty();
    return _fetch();
  }

  Future<CartData> _fetch() async {
    final res = await ApiClient.dio.get(ApiConstants.cart);
    return CartData.fromJson(res.data as Map<String, dynamic>);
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

  /// Sets how many of a listing (e.g. a dish) are in the cart: 0 removes it.
  /// Returns a message for the customer if it failed; the cart stays as it was.
  /// Sets how many of a listing (in one size, for dishes with sizes) are in the cart.
  Future<String?> setListingQuantity(int shopProductId, int quantity, {int? variantId}) async {
    final current = state.valueOrNull;
    final item = current?.items
        .where((i) => i.shopProductId == shopProductId && (variantId == null || i.variantId == variantId))
        .firstOrNull;
    try {
      final Response res;
      if (item == null) {
        if (quantity <= 0) return null;
        res = await ApiClient.dio.post('${ApiConstants.cart}/$shopProductId',
            queryParameters: {'quantity': quantity, 'variantId': ?variantId});
      } else if (quantity <= 0) {
        res = await ApiClient.dio.delete('${ApiConstants.cart}/${item.cartItemId}');
      } else {
        res = await ApiClient.dio.put('${ApiConstants.cart}/${item.cartItemId}', queryParameters: {'quantity': quantity});
      }
      state = AsyncValue.data(CartData.fromJson(res.data as Map<String, dynamic>));
      return null;
    } catch (e) {
      return apiMessage(e);
    }
  }

  /// The customer's note on one item for the restaurant ("less spicy"); empty clears it.
  Future<String?> setNote(int cartItemId, String note) async {
    try {
      final res = await ApiClient.dio.put('${ApiConstants.cart}/$cartItemId/note', data: {'note': note});
      state = AsyncValue.data(CartData.fromJson(res.data as Map<String, dynamic>));
      return null;
    } catch (e) {
      return apiMessage(e);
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
  return ref.watch(cartProvider).valueOrNull?.totalItems ?? 0;
});

/// Which part of the cart is being ordered (a group key: "R12" for a restaurant,
/// "SHOPS" for the shops). Null = the first one.
final cartGroupKeyProvider = StateProvider<String?>((ref) => null);

/// The group being ordered, when the cart has more than one; null when it's all one order.
CartGroup? selectedCartGroup(CartData cart, String? key) {
  if (cart.groups.length < 2) return null;
  return cart.groups.where((g) => g.key == key).firstOrNull ?? cart.groups.first;
}

/// Cart priced for a chosen delivery address: the delivery fee uses the road
/// distance from the shop, so checkout shows exactly what the order will charge.
/// [shopIds] limits it to the part being ordered ("" = everything).
final cartQuoteProvider =
    FutureProvider.autoDispose.family<CartData, (int, String)>((ref, args) async {
  ref.watch(cartProvider); // re-quote whenever the cart changes
  final (addressId, shopIds) = args;
  final res = await ApiClient.dio.get(ApiConstants.cart, queryParameters: {
    'addressId': addressId,
    if (shopIds.isNotEmpty) 'shopIds': shopIds,
  });
  return CartData.fromJson(res.data as Map<String, dynamic>);
});
