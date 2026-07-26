import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../auth/models/home_model.dart';
import '../models/product_query.dart';

class SearchState {
  final ProductQuery query;
  final List<ProductModel> products;
  final Facets? facets;
  final bool loading;      // initial / query-change load
  final bool loadingMore;  // pagination
  final bool hasMore;
  final int page;
  final int total;
  final String? error;

  const SearchState({
    required this.query,
    this.products = const [],
    this.facets,
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.page = 0,
    this.total = 0,
    this.error,
  });

  SearchState copyWith({
    ProductQuery? query,
    List<ProductModel>? products,
    Facets? facets,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    int? page,
    int? total,
    Object? error = _sentinel,
  }) =>
      SearchState(
        query: query ?? this.query,
        products: products ?? this.products,
        facets: facets ?? this.facets,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        hasMore: hasMore ?? this.hasMore,
        page: page ?? this.page,
        total: total ?? this.total,
        error: error == _sentinel ? this.error : error as String?,
      );

  static const _sentinel = Object();
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(ProductQuery initial) : super(SearchState(query: initial)) {
    _loadFacets();
    reload();
  }

  Future<void> _loadFacets() async {
    try {
      final res = await ApiClient.dio.get(ApiConstants.productFacets,
          queryParameters: state.query.toFacetParams());
      state = state.copyWith(facets: Facets.fromJson(res.data as Map<String, dynamic>));
    } catch (_) {
      // Facets are best-effort; the filter sheet degrades gracefully without them.
    }
  }

  /// Apply a refined query (sort or filters) and reload from page 0.
  void applyQuery(ProductQuery q) {
    state = state.copyWith(query: q);
    reload();
  }

  Future<void> reload() async {
    state = state.copyWith(
        loading: true, error: null, products: [], page: 0, hasMore: true);
    await _fetch(reset: true);
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    state = state.copyWith(loadingMore: true);
    await _fetch(reset: false);
  }

  Future<void> _fetch({required bool reset}) async {
    try {
      final page = reset ? 0 : state.page;
      final res = await ApiClient.dio.get(ApiConstants.products,
          queryParameters: state.query.toParams(page: page));
      final data = res.data as Map<String, dynamic>;

      final items = (data['content'] as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();

      state = state.copyWith(
        products: reset ? items : [...state.products, ...items],
        loading: false,
        loadingMore: false,
        hasMore: !(data['last'] as bool),
        page: page + 1,
        total: (data['totalElements'] as num).toInt(),
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
          loading: false, loadingMore: false, error: _friendly(e));
    }
  }

  String _friendly(Object e) =>
      'Could not load products. Check your connection and try again.';
}

/// Keyed by the initial browse context (q / category / department).
final searchProvider = StateNotifierProvider.autoDispose
    .family<SearchNotifier, SearchState, ProductQuery>(
  (ref, initial) => SearchNotifier(initial),
);
