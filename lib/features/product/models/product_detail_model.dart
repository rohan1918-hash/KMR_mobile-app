import 'dart:convert';
import '../../auth/models/home_model.dart';

class SellerModel {
  final int shopProductId;
  final int shopId;
  final String shopName;
  final String? shopLogoUrl;
  final double shopRating;
  final int shopTotalSales;
  final String? shopCity;
  final double mrp;
  final double sellingPrice;
  final int discountPercent;
  final int stock;
  final int deliveryDays;

  final bool isOfficial;

  const SellerModel({
    required this.shopProductId,
    required this.shopId,
    required this.shopName,
    this.shopLogoUrl,
    required this.shopRating,
    required this.shopTotalSales,
    this.shopCity,
    required this.mrp,
    required this.sellingPrice,
    required this.discountPercent,
    required this.stock,
    required this.deliveryDays,
    this.isOfficial = false,
  });

  factory SellerModel.fromJson(Map<String, dynamic> j) => SellerModel(
        shopProductId:  (j['shopProductId']  as num).toInt(),
        shopId:         (j['shopId']         as num).toInt(),
        shopName:        j['shopName']        as String,
        shopLogoUrl:     j['shopLogoUrl']     as String?,
        shopRating:     (j['shopRating']      as num).toDouble(),
        shopTotalSales: (j['shopTotalSales']  as num).toInt(),
        shopCity:        j['shopCity']        as String?,
        mrp:            (j['mrp']             as num).toDouble(),
        sellingPrice:   (j['sellingPrice']    as num).toDouble(),
        discountPercent:(j['discountPercent'] as num).toInt(),
        stock:          (j['stock']           as num).toInt(),
        deliveryDays:   (j['deliveryDays']    as num).toInt(),
        isOfficial:      j['isOfficial']      as bool? ?? false,
      );
}

class ReviewModel {
  final int id;
  final String userName;
  final String? userAvatarUrl;
  final int rating;
  final String? title;
  final String? body;
  final bool verifiedPurchase;
  final int helpfulCount;
  final String? createdAt;
  final bool mine; // written by the signed-in customer

  const ReviewModel({
    required this.id,
    required this.userName,
    this.userAvatarUrl,
    required this.rating,
    this.title,
    this.body,
    required this.verifiedPurchase,
    required this.helpfulCount,
    this.createdAt,
    this.mine = false,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
        id:              (j['id']           as num).toInt(),
        userName:         j['userName']      as String,
        userAvatarUrl:    j['userAvatarUrl'] as String?,
        rating:          (j['rating']        as num).toInt(),
        title:            j['title']         as String?,
        body:             j['body']          as String?,
        verifiedPurchase: j['verifiedPurchase'] as bool? ?? false,
        helpfulCount:    (j['helpfulCount']  as num).toInt(),
        createdAt:        j['createdAt']     as String?,
        mine:             j['mine'] as bool? ?? false,
      );
}

class ProductDetailModel {
  final int id;
  final String name;
  final String? slug;
  final String? description;
  final String? imageUrl;
  final List<String> galleryImages;

  final String? brandName;
  final String? brandLogoUrl;
  final String? categoryName;
  final int? categoryId;
  final Map<String, dynamic> specifications;

  final bool featured;
  final bool newArrival;
  final bool topSelling;

  // Best price (cheapest seller)
  final double sellingPrice;
  final double mrp;
  final int discountPercent;
  final int stock;
  final int deliveryDays;
  final String shopName;
  final int shopId;
  final double shopRating;
  final int shopProductId;

  final List<SellerModel> allSellers;

  // Reviews
  final double ratingAvg;
  final int reviewCount;
  final List<int> ratingBreakdown; // [5★, 4★, 3★, 2★, 1★]
  final List<ReviewModel> reviews;

  final List<ProductModel> related;

  /// The signed-in customer received this product, so they may review it.
  final bool canReview;
  /// Their own review, if they wrote one.
  final ReviewModel? myReview;

  const ProductDetailModel({
    required this.id,
    required this.name,
    this.slug,
    this.description,
    this.imageUrl,
    required this.galleryImages,
    this.brandName,
    this.brandLogoUrl,
    this.categoryName,
    this.categoryId,
    required this.specifications,
    required this.featured,
    required this.newArrival,
    required this.topSelling,
    required this.sellingPrice,
    required this.mrp,
    required this.discountPercent,
    required this.stock,
    required this.deliveryDays,
    required this.shopName,
    required this.shopId,
    required this.shopRating,
    required this.shopProductId,
    required this.allSellers,
    required this.ratingAvg,
    required this.reviewCount,
    required this.ratingBreakdown,
    required this.reviews,
    required this.related,
    this.canReview = false,
    this.myReview,
  });

  factory ProductDetailModel.fromJson(Map<String, dynamic> j) {
    // Parse specs from JSON string or map
    Map<String, dynamic> specs = {};
    final rawSpecs = j['specifications'];
    if (rawSpecs is String && rawSpecs.isNotEmpty) {
      try {
        specs = jsonDecode(rawSpecs) as Map<String, dynamic>;
      } catch (_) {}
    } else if (rawSpecs is Map) {
      specs = rawSpecs as Map<String, dynamic>;
    }

    return ProductDetailModel(
      id:              (j['id']             as num).toInt(),
      name:             j['name']            as String,
      slug:             j['slug']            as String?,
      description:      j['description']     as String?,
      imageUrl:         j['imageUrl']        as String?,
      galleryImages:   (j['galleryImages']   as List? ?? [])
                           .map((e) => e as String)
                           .toList(),
      brandName:        j['brandName']       as String?,
      brandLogoUrl:     j['brandLogoUrl']    as String?,
      categoryName:     j['categoryName']    as String?,
      categoryId:       j['categoryId'] != null
                            ? (j['categoryId'] as num).toInt()
                            : null,
      specifications:   specs,
      featured:         j['featured']        as bool? ?? false,
      newArrival:       j['newArrival']      as bool? ?? false,
      topSelling:       j['topSelling']      as bool? ?? false,
      sellingPrice:    (j['sellingPrice']    as num).toDouble(),
      mrp:             (j['mrp']             as num).toDouble(),
      discountPercent: (j['discountPercent'] as num).toInt(),
      stock:           (j['stock']           as num).toInt(),
      deliveryDays:    (j['deliveryDays']    as num).toInt(),
      shopName:         j['shopName']        as String,
      shopId:          (j['shopId']          as num).toInt(),
      shopRating:      (j['shopRating']      as num).toDouble(),
      shopProductId:   (j['shopProductId']   as num).toInt(),
      allSellers:      (j['allSellers']      as List? ?? [])
                           .map((e) => SellerModel.fromJson(
                               e as Map<String, dynamic>))
                           .toList(),
      ratingAvg:       (j['ratingAvg']       as num).toDouble(),
      reviewCount:     (j['reviewCount']     as num).toInt(),
      ratingBreakdown: (j['ratingBreakdown'] as List? ?? [])
                           .map((e) => (e as num).toInt())
                           .toList(),
      reviews:         (j['reviews']         as List? ?? [])
                           .map((e) => ReviewModel.fromJson(
                               e as Map<String, dynamic>))
                           .toList(),
      related:         (j['related']         as List? ?? [])
                           .map((e) => ProductModel.fromJson(
                               e as Map<String, dynamic>))
                           .toList(),
      canReview:        j['canReview'] == true,
      myReview:         j['myReview'] is Map
                            ? ReviewModel.fromJson((j['myReview'] as Map).cast<String, dynamic>())
                            : null,
    );
  }
}
