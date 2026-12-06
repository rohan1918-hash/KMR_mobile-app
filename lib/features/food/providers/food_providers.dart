import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/catalog_refresh.dart';
import '../../../core/network/api_client.dart';
import '../models/food_models.dart';

/// Which side of the app is showing: groceries & products, or food from restaurants.
enum AppMode { grocery, food }

/// The Grocery | Food switch at the top. Remembered between launches.
class AppModeNotifier extends StateNotifier<AppMode> {
  static const _key = 'app_mode';
  AppModeNotifier() : super(AppMode.grocery) {
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getString(_key) == 'food' && mounted) state = AppMode.food;
    } catch (_) {/* first launch / no storage: groceries */}
  }

  Future<void> set(AppMode mode) async {
    state = mode;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, mode.name);
    } catch (_) {}
  }
}

final appModeProvider = StateNotifierProvider<AppModeNotifier, AppMode>((ref) => AppModeNotifier());

final foodHomeProvider = FutureProvider.autoDispose<FoodHome>((ref) async {
  ref.watch(catalogEpochProvider);
  final r = await ApiClient.dio.get(ApiConstants.foodHome);
  return FoodHome.fromJson((r.data as Map).cast<String, dynamic>());
});

/// The food home's filters: a kind of dish, veg only, on offer.
class FoodFilter {
  final int? categoryId;
  final bool veg;
  final bool offers;
  const FoodFilter({this.categoryId, this.veg = false, this.offers = false});

  bool get any => categoryId != null || veg || offers;
  FoodFilter copyWith({int? categoryId, bool clearCategory = false, bool? veg, bool? offers}) => FoodFilter(
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId), veg: veg ?? this.veg, offers: offers ?? this.offers);

  @override
  bool operator ==(Object other) =>
      other is FoodFilter && other.categoryId == categoryId && other.veg == veg && other.offers == offers;
  @override
  int get hashCode => Object.hash(categoryId, veg, offers);
}

final foodFilterProvider = StateProvider<FoodFilter>((ref) => const FoodFilter());

/// Restaurants matching the filter (the unfiltered list comes with the food home).
final filteredRestaurantsProvider = FutureProvider.autoDispose.family<List<Restaurant>, FoodFilter>((ref, f) async {
  ref.watch(catalogEpochProvider);
  final r = await ApiClient.dio.get(ApiConstants.foodRestaurants, queryParameters: {
    if (f.categoryId != null) 'categoryId': f.categoryId,
    if (f.veg) 'veg': true,
    if (f.offers) 'offers': true,
  });
  return [for (final x in (r.data as List)) Restaurant.fromJson((x as Map).cast<String, dynamic>())];
});

final restaurantMenuProvider = FutureProvider.autoDispose.family<RestaurantMenu, int>((ref, id) async {
  ref.watch(catalogEpochProvider);
  final r = await ApiClient.dio.get('${ApiConstants.foodRestaurants}/$id');
  return RestaurantMenu.fromJson((r.data as Map).cast<String, dynamic>());
});

class FoodSearchResult {
  final List<Dish> dishes;
  final List<Restaurant> restaurants;
  const FoodSearchResult({this.dishes = const [], this.restaurants = const []});
  bool get isEmpty => dishes.isEmpty && restaurants.isEmpty;
}

final foodSearchProvider = FutureProvider.autoDispose.family<FoodSearchResult, String>((ref, q) async {
  if (q.trim().length < 2) return const FoodSearchResult();
  final r = await ApiClient.dio.get(ApiConstants.foodSearch, queryParameters: {'q': q.trim()});
  final m = (r.data as Map).cast<String, dynamic>();
  return FoodSearchResult(
    dishes: [for (final d in (m['dishes'] as List? ?? const [])) Dish.fromJson((d as Map).cast<String, dynamic>())],
    restaurants: [for (final x in (m['restaurants'] as List? ?? const [])) Restaurant.fromJson((x as Map).cast<String, dynamic>())],
  );
});
