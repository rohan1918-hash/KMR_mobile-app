import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/wishlist_model.dart';

final wishlistProvider =
    AsyncNotifierProvider<WishlistNotifier, List<WishlistItem>>(WishlistNotifier.new);

class WishlistNotifier extends AsyncNotifier<List<WishlistItem>> {
  @override
  Future<List<WishlistItem>> build() => _fetch();

  Future<List<WishlistItem>> _fetch() async {
    try {
      final res = await ApiClient.dio.get(ApiConstants.wishlist);
      return (res.data as List)
          .map((e) => WishlistItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }

  /// Toggle a product; returns true if it is now wishlisted.
  Future<bool> toggle(int productId) async {
    final res =
        await ApiClient.dio.post('${ApiConstants.wishlist}/$productId');
    final wishlisted = (res.data as Map<String, dynamic>)['wishlisted'] as bool;
    await refresh();
    return wishlisted;
  }

  Future<void> remove(int productId) async {
    await ApiClient.dio.delete('${ApiConstants.wishlist}/$productId');
    await refresh();
  }
}

/// Fast set of wishlisted product ids for heart-icon state on cards/detail.
final wishlistIdsProvider = Provider<Set<int>>((ref) {
  return ref.watch(wishlistProvider).value?.map((w) => w.productId).toSet() ?? {};
});
