import 'package:flutter/foundation.dart';

/// Sort options exposed by the backend `/api/products?sort=`.
enum SortOption {
  relevance('relevance', 'Relevance'),
  priceAsc('price_asc', 'Price: Low to High'),
  priceDesc('price_desc', 'Price: High to Low'),
  newest('newest', 'Newest First'),
  popularity('popularity', 'Popularity'),
  rating('rating', 'Customer Rating'),
  discount('discount', 'Discount');

  const SortOption(this.value, this.label);
  final String value;
  final String label;

  static SortOption fromValue(String? v) =>
      SortOption.values.firstWhere((o) => o.value == v,
          orElse: () => SortOption.relevance);
}

/// Immutable search / filter / sort criteria. Used both as the Riverpod family
/// key (identifies a browse context) and as the live query the user refines.
@immutable
class ProductQuery {
  final String? q;
  final int? categoryId;
  final int? departmentId;
  final int? shopId;
  final int? brandId;
  final double? minPrice;
  final double? maxPrice;
  final double? minRating;
  final int? minDiscount;
  final SortOption sort;
  final String? title; // display heading (category/department name)

  const ProductQuery({
    this.q,
    this.categoryId,
    this.departmentId,
    this.shopId,
    this.brandId,
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.minDiscount,
    this.sort = SortOption.relevance,
    this.title,
  });

  /// True when the user has applied any narrowing filter (not counting sort/context).
  bool get hasActiveFilters =>
      brandId != null ||
      minPrice != null ||
      maxPrice != null ||
      minRating != null ||
      minDiscount != null;

  int get activeFilterCount => [
        brandId,
        minPrice,
        maxPrice,
        minRating,
        minDiscount,
      ].where((e) => e != null).length;

  String get heading =>
      title ?? (q != null && q!.isNotEmpty ? 'Results for "$q"' : 'All Products');

  ProductQuery copyWith({
    String? q,
    Object? categoryId = _sentinel,
    int? departmentId,
    int? shopId,
    SortOption? sort,
    Object? brandId = _sentinel,
    Object? minPrice = _sentinel,
    Object? maxPrice = _sentinel,
    Object? minRating = _sentinel,
    Object? minDiscount = _sentinel,
    String? title,
  }) =>
      ProductQuery(
        q: q ?? this.q,
        categoryId: categoryId == _sentinel ? this.categoryId : categoryId as int?,
        departmentId: departmentId ?? this.departmentId,
        shopId: shopId ?? this.shopId,
        sort: sort ?? this.sort,
        brandId: brandId == _sentinel ? this.brandId : brandId as int?,
        minPrice: minPrice == _sentinel ? this.minPrice : minPrice as double?,
        maxPrice: maxPrice == _sentinel ? this.maxPrice : maxPrice as double?,
        minRating: minRating == _sentinel ? this.minRating : minRating as double?,
        minDiscount:
            minDiscount == _sentinel ? this.minDiscount : minDiscount as int?,
        title: title ?? this.title,
      );

  /// Clears user filters but keeps the browse context (q / category / department).
  ProductQuery clearedFilters() => ProductQuery(
        q: q,
        categoryId: categoryId,
        departmentId: departmentId,
        shopId: shopId,
        sort: sort,
        title: title,
      );

  Map<String, dynamic> toParams({required int page, int size = 20}) {
    final p = <String, dynamic>{'page': page, 'size': size};
    if (q != null && q!.isNotEmpty) p['q'] = q;
    if (categoryId != null) p['categoryId'] = categoryId;
    if (departmentId != null) p['departmentId'] = departmentId;
    if (shopId != null) p['shopId'] = shopId;
    if (brandId != null) p['brandId'] = brandId;
    if (minPrice != null) p['minPrice'] = minPrice;
    if (maxPrice != null) p['maxPrice'] = maxPrice;
    if (minRating != null) p['minRating'] = minRating;
    if (minDiscount != null) p['minDiscount'] = minDiscount;
    if (sort != SortOption.relevance) p['sort'] = sort.value;
    return p;
  }

  /// Params for the facets endpoint (context only — no user filters).
  Map<String, dynamic> toFacetParams() {
    final p = <String, dynamic>{};
    if (q != null && q!.isNotEmpty) p['q'] = q;
    if (categoryId != null) p['categoryId'] = categoryId;
    if (departmentId != null) p['departmentId'] = departmentId;
    if (shopId != null) p['shopId'] = shopId;
    return p;
  }

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.q == q &&
      other.categoryId == categoryId &&
      other.departmentId == departmentId &&
      other.shopId == shopId &&
      other.brandId == brandId &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice &&
      other.minRating == minRating &&
      other.minDiscount == minDiscount &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(q, categoryId, departmentId, shopId, brandId,
      minPrice, maxPrice, minRating, minDiscount, sort);

  static const _sentinel = Object();
}

/// Available filter options for a browse context (from `/api/products/facets`).
class Facets {
  final List<BrandFacet> brands;
  final double minPrice;
  final double maxPrice;

  const Facets({this.brands = const [], this.minPrice = 0, this.maxPrice = 0});

  factory Facets.fromJson(Map<String, dynamic> j) => Facets(
        brands: (j['brands'] as List? ?? [])
            .map((e) => BrandFacet.fromJson(e as Map<String, dynamic>))
            .toList(),
        minPrice: (j['minPrice'] as num? ?? 0).toDouble(),
        maxPrice: (j['maxPrice'] as num? ?? 0).toDouble(),
      );
}

class BrandFacet {
  final int id;
  final String name;
  final int count;

  const BrandFacet({required this.id, required this.name, required this.count});

  factory BrandFacet.fromJson(Map<String, dynamic> j) => BrandFacet(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String,
        count: (j['count'] as num).toInt(),
      );
}
