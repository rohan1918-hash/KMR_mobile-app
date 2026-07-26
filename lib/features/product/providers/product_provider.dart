import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/product_detail_model.dart';

// ── Product detail ─────────────────────────────────────────────────────────────

final productDetailProvider = AsyncNotifierProvider.family<
    ProductDetailNotifier, ProductDetailModel, int>(
  ProductDetailNotifier.new,
);

class ProductDetailNotifier
    extends FamilyAsyncNotifier<ProductDetailModel, int> {
  @override
  Future<ProductDetailModel> build(int arg) async {
    final res = await ApiClient.dio.get('${ApiConstants.products}/$arg');
    return ProductDetailModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

// ── Wishlist toggle (local state — persisted API in wishlist phase) ────────────

final wishlistProvider =
    StateNotifierProvider<WishlistNotifier, Set<int>>(
        (_) => WishlistNotifier());

class WishlistNotifier extends StateNotifier<Set<int>> {
  WishlistNotifier() : super({});

  bool isWishlisted(int productId) => state.contains(productId);

  void toggle(int productId) {
    final next = Set<int>.from(state);
    if (state.contains(productId)) {
      next.remove(productId);
    } else {
      next.add(productId);
    }
    state = next;
  }
}
