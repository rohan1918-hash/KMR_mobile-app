const _kneadBakeMenuFallback =
    'https://raw.githubusercontent.com/rohan1918-hash/KMR_mobile-app/main/assets/shop-menus/knead-and-bake-menu.pdf';

class Shop {
  final int id;
  final String name;
  final String? logoUrl;
  final String? tagline;
  final String? city;
  final double rating;
  final int totalSales;
  final bool isOfficial;
  final String? menuPdfUrl;

  const Shop({
    required this.id,
    required this.name,
    this.logoUrl,
    this.tagline,
    this.city,
    required this.rating,
    required this.totalSales,
    required this.isOfficial,
    this.menuPdfUrl,
  });

  factory Shop.fromJson(Map<String, dynamic> j) => Shop(
    id: (j['id'] as num).toInt(),
    name: j['name'] as String,
    logoUrl: j['logoUrl'] as String?,
    tagline: j['tagline'] as String?,
    city: j['city'] as String?,
    rating: (j['rating'] as num? ?? 0).toDouble(),
    totalSales: (j['totalSales'] as num? ?? 0).toInt(),
    isOfficial: j['isOfficial'] as bool? ?? false,
    menuPdfUrl:
        j['menuPdfUrl'] as String? ??
        ((j['id'] as num).toInt() == 49 ? _kneadBakeMenuFallback : null),
  );
}
