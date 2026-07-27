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

// Wishlist is now API-backed — see features/wishlist/providers/wishlist_provider.dart
// (wishlistProvider + wishlistIdsProvider).
