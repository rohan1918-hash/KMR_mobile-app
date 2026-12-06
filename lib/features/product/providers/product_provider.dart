import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/product_detail_model.dart';
import '../../../core/catalog_refresh.dart';

// ── Product detail ─────────────────────────────────────────────────────────────

// autoDispose: every visit to a product shows its current price.
final productDetailProvider = AsyncNotifierProvider.autoDispose.family<
    ProductDetailNotifier, ProductDetailModel, int>(
  ProductDetailNotifier.new,
);

class ProductDetailNotifier
    extends AutoDisposeFamilyAsyncNotifier<ProductDetailModel, int> {
  @override
  Future<ProductDetailModel> build(int arg) async {
    ref.watch(catalogEpochProvider);
    return _fetch();
  }

  Future<ProductDetailModel> _fetch() async {
    final res = await ApiClient.dio.get('${ApiConstants.products}/$arg');
    return ProductDetailModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

// Wishlist is now API-backed — see features/wishlist/providers/wishlist_provider.dart
// (wishlistProvider + wishlistIdsProvider).
