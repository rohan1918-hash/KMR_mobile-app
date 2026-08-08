import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../auth/models/home_model.dart' show CategoryModel;
import '../models/shop_model.dart';

/// All approved shops (official store first, then best-selling).
final shopsProvider = FutureProvider<List<Shop>>((ref) async {
  final res = await ApiClient.dio.get(ApiConstants.shops);
  return (res.data as List)
      .map((e) => Shop.fromJson(e as Map<String, dynamic>))
      .toList();
});

/// Leaf categories a given shop sells in — drives the shop-page filter chips.
final shopCategoriesProvider =
    FutureProvider.family<List<CategoryModel>, int>((ref, shopId) async {
  final res = await ApiClient.dio.get('${ApiConstants.shops}/$shopId/categories');
  return (res.data as List)
      .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
      .toList();
});
