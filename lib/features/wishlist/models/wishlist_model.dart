class WishlistItem {
  final int productId;
  final String name;
  final String? imageUrl;
  final String? brand;
  final double mrp;
  final double sellingPrice;
  final int discountPercent;
  final double ratingAvg;
  final int reviewCount;
  final bool inStock;

  const WishlistItem({
    required this.productId,
    required this.name,
    this.imageUrl,
    this.brand,
    required this.mrp,
    required this.sellingPrice,
    required this.discountPercent,
    required this.ratingAvg,
    required this.reviewCount,
    required this.inStock,
  });

  factory WishlistItem.fromJson(Map<String, dynamic> j) => WishlistItem(
        productId: (j['productId'] as num).toInt(),
        name: j['name'] as String,
        imageUrl: j['imageUrl'] as String?,
        brand: j['brand'] as String?,
        mrp: (j['mrp'] as num? ?? 0).toDouble(),
        sellingPrice: (j['sellingPrice'] as num? ?? 0).toDouble(),
        discountPercent: (j['discountPercent'] as num? ?? 0).toInt(),
        ratingAvg: (j['ratingAvg'] as num? ?? 0).toDouble(),
        reviewCount: (j['reviewCount'] as num? ?? 0).toInt(),
        inStock: j['inStock'] as bool? ?? true,
      );
}
