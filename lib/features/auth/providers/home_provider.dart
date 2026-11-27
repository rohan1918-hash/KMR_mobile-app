import '../../../core/network/api_error.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/home_model.dart';
import 'auth_provider.dart';
import '../../../core/catalog_refresh.dart';

// ── Home feed provider ────────────────────────────────────────────────────────

final homeProvider =
    AsyncNotifierProvider<HomeNotifier, HomeData>(HomeNotifier.new);

class HomeNotifier extends AsyncNotifier<HomeData> {
  @override
  Future<HomeData> build() async {
    ref.watch(catalogEpochProvider);   // prices changed: reload, keeping the feed on screen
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
  /// A whole group (its sub-categories and itself), e.g. "Grocery & Kitchen".
  final int? departmentId;

  CategoryProductsNotifier(this.categoryId, {this.departmentId})
      : super(const CategoryProductsState()) {
    loadMore();
  }

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final params = <String, dynamic>{'page': state.page, 'size': 20};
      if (categoryId != null) params['categoryId'] = categoryId;
      if (departmentId != null) params['departmentId'] = departmentId;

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

  /// Fresh prices without blanking the grid: the first page replaces the list.
  Future<void> reloadQuietly() async {
    if (state.loading) return;
    try {
      final params = <String, dynamic>{'page': 0, 'size': 20};
      if (categoryId != null) params['categoryId'] = categoryId;
      if (departmentId != null) params['departmentId'] = departmentId;
      final res = await ApiClient.dio.get(ApiConstants.products, queryParameters: params);
      final data = res.data as Map<String, dynamic>;
      if (!mounted) return;
      state = CategoryProductsState(
        products: (data['content'] as List)
            .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        hasMore: !(data['last'] as bool),
        page: 1,
      );
    } catch (_) {/* keep what's on screen */}
  }
}

// autoDispose: opening a category again loads today's prices.
final categoryProductsProvider = StateNotifierProvider.autoDispose.family<
    CategoryProductsNotifier, CategoryProductsState, int?>((ref, categoryId) {
  final n = CategoryProductsNotifier(categoryId);
  ref.listen(catalogEpochProvider, (_, _) => n.reloadQuietly());
  return n;
});

/// Everything in one group (department), for its "All" tab.
final departmentProductsProvider = StateNotifierProvider.autoDispose.family<
    CategoryProductsNotifier, CategoryProductsState, int>((ref, departmentId) {
  final n = CategoryProductsNotifier(null, departmentId: departmentId);
  ref.listen(catalogEpochProvider, (_, _) => n.reloadQuietly());
  return n;
});

/// A group ("Grocery & Kitchen") and its sub-categories ("Dairy, Bread & Eggs"…).
class CategoryGroup {
  final CategoryModel group;
  final List<CategoryModel> children;
  const CategoryGroup(this.group, this.children);
}

/// The grocery side's category groups, in the admin's order.
final categoryTreeProvider = FutureProvider<List<CategoryGroup>>((ref) async {
  final res = await ApiClient.dio.get(ApiConstants.categoriesTree);
  return [
    for (final g in (res.data as List))
      CategoryGroup(
        CategoryModel.fromJson((g as Map).cast<String, dynamic>()),
        [for (final c in (g['children'] as List? ?? const [])) CategoryModel.fromJson((c as Map).cast<String, dynamic>())],
      ),
  ];
});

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
