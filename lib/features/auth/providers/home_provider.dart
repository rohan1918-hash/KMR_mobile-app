import '../../../core/network/api_error.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/home_model.dart';
import 'auth_provider.dart';

// ── Home feed provider ────────────────────────────────────────────────────────

final homeProvider =
    AsyncNotifierProvider<HomeNotifier, HomeData>(HomeNotifier.new);

class HomeNotifier extends AsyncNotifier<HomeData> {
  @override
  Future<HomeData> build() async {
    // The feed is personalised (recently viewed): wait for the sign-in state and
    // reload when the user signs in or out, so nothing stale is ever shown.
    await ref.watch(authProvider.future);
    return _fetch();
  }

  Future<HomeData> _fetch() async {
    final res = await ApiClient.dio.get(ApiConstants.home);
    return HomeData.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

// ── Category products (paginated) ────────────────────────────────────────────

class CategoryProductsState {
  final List<ProductModel> products;
  final bool               loading;
  final bool               hasMore;
  final int                page;
  final String?            error;

  const CategoryProductsState({
    this.products = const [],
    this.loading  = false,
    this.hasMore  = true,
    this.page     = 0,
    this.error,
  });

  CategoryProductsState copyWith({
    List<ProductModel>? products,
    bool?               loading,
    bool?               hasMore,
    int?                page,
    String?             error,
  }) =>
      CategoryProductsState(
        products: products ?? this.products,
        loading:  loading  ?? this.loading,
        hasMore:  hasMore  ?? this.hasMore,
        page:     page     ?? this.page,
        error:    error,
      );
}

class CategoryProductsNotifier
    extends StateNotifier<CategoryProductsState> {
  final int? categoryId; // null = all products

  CategoryProductsNotifier(this.categoryId)
      : super(const CategoryProductsState()) {
    loadMore();
  }

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final params = <String, dynamic>{'page': state.page, 'size': 20};
      if (categoryId != null) params['categoryId'] = categoryId;

      final res  = await ApiClient.dio.get(ApiConstants.products,
          queryParameters: params);
      final data = res.data as Map<String, dynamic>;

      final newItems = (data['content'] as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();

      state = state.copyWith(
        products: [...state.products, ...newItems],
        loading:  false,
        hasMore:  !(data['last'] as bool),
        page:     state.page + 1,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: apiMessage(e));
    }
  }

  Future<void> refresh() async {
    state = const CategoryProductsState();
    await loadMore();
  }
}

final categoryProductsProvider = StateNotifierProvider.family<
    CategoryProductsNotifier, CategoryProductsState, int?>(
  (ref, categoryId) => CategoryProductsNotifier(categoryId),
);

// ── Analytics provider ────────────────────────────────────────────────────────

class AnalyticsData {
  final String role;
  final int    totalProducts;
  final int    totalCategories;
  final int    totalShops;
  final int    totalUsers;
  final int    totalOrders;
  final double totalRevenue;

  const AnalyticsData({
    required this.role,
    required this.totalProducts,
    required this.totalCategories,
    required this.totalShops,
    required this.totalUsers,
    required this.totalOrders,
    required this.totalRevenue,
  });

  factory AnalyticsData.fromJson(Map<String, dynamic> j) => AnalyticsData(
        role:            j['role']            as String,
        totalProducts:   (j['totalProducts']  as num).toInt(),
        totalCategories: (j['totalCategories'] as num).toInt(),
        totalShops:      (j['totalShops']     as num).toInt(),
        totalUsers:      (j['totalUsers']     as num).toInt(),
        totalOrders:     (j['totalOrders']    as num).toInt(),
        totalRevenue:    (j['totalRevenue']   as num).toDouble(),
      );
}

final analyticsProvider =
    AsyncNotifierProvider<AnalyticsNotifier, AnalyticsData>(
        AnalyticsNotifier.new);

class AnalyticsNotifier extends AsyncNotifier<AnalyticsData> {
  @override
  Future<AnalyticsData> build() async {
    final res = await ApiClient.dio.get(ApiConstants.analytics);
    return AnalyticsData.fromJson(res.data as Map<String, dynamic>);
  }
}
