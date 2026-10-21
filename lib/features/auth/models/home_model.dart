class BannerModel {
  final int     id;
  final String  title;
  final String? subtitle;
  final String? imageUrl;
  final String? bgColorHex;
  /// What a tap opens (the server picks the products) and that page's layout.
  final String  targetType;
  final String  layout;

  const BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.bgColorHex,
    this.targetType = 'DEALS',
    this.layout = 'GRID',
  });

  factory BannerModel.fromJson(Map<String, dynamic> j) => BannerModel(
        id:          j['id'] as int,
        title:       j['title'] as String? ?? '',
        subtitle:    j['subtitle'] as String?,
        imageUrl:    j['imageUrl']   as String?,
        bgColorHex:  j['bgColorHex'] as String?,
        targetType:  j['targetType'] as String? ?? 'DEALS',
        layout:      j['layout'] as String? ?? 'GRID',
      );
}

/// One block of the home screen as the admin arranged it. [kind] says which
/// list is filled; [layout] names the template to draw it with.
class HomeSectionModel {
  final int     id;
  final String  kind;      // BANNERS | CATEGORIES | PRODUCTS
  final String? source;    // TRENDING, FEATURED, … COLLECTION
  final String? title;
  final String? subtitle;
  final String  layout;
  final String? bgColorHex;
  final bool    showSeeAll;
  final List<BannerModel>   banners;
  final List<CategoryModel> categories;
  final List<ProductModel>  products;

  const HomeSectionModel({
    required this.id,
    required this.kind,
    this.source,
    this.title,
    this.subtitle,
    required this.layout,
    this.bgColorHex,
    this.showSeeAll = false,
    this.banners = const [],
    this.categories = const [],
    this.products = const [],
  });

  factory HomeSectionModel.fromJson(Map<String, dynamic> j) => HomeSectionModel(
        id:         (j['id'] as num).toInt(),
        kind:       j['kind'] as String? ?? 'PRODUCTS',
        source:     j['source'] as String?,
        title:      j['title'] as String?,
        subtitle:   j['subtitle'] as String?,
        layout:     j['layout'] as String? ?? 'CARDS',
        bgColorHex: j['bgColorHex'] as String?,
        showSeeAll: j['showSeeAll'] == true,
        banners:    HomeData._list(j['banners'], BannerModel.fromJson),
        categories: HomeData._list(j['categories'], CategoryModel.fromJson),
        products:   HomeData._list(j['products'], ProductModel.fromJson),
      );
}

class CategoryModel {
  final int     id;
  final String  name;
  final String? emoji;
  final String? colorHex;
  final String? imageUrl;

  const CategoryModel({
    required this.id,
    required this.name,
    this.emoji,
    this.colorHex,
    this.imageUrl,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> j) => CategoryModel(
        id:       j['id'] as int,
        name:     j['name'] as String,
        emoji:    j['emoji']    as String?,
        colorHex: j['colorHex'] as String?,
        imageUrl: j['imageUrl'] as String?,
      );
}

class ProductModel {
  final int     id;
  final String  name;
  final String? slug;
  final String? imageUrl;
  final String? brandName;
  final String? categoryName;
  final double  mrp;
  final double  sellingPrice;
  final int     discountPercent;
  final int     deliveryDays;
  final String? shopName;
  final int?    shopId;
  final double  ratingAvg;
  final int     reviewCount;

  const ProductModel({
    required this.id,
    required this.name,
    this.slug,
    this.imageUrl,
    this.brandName,
    this.categoryName,
    required this.mrp,
    required this.sellingPrice,
    required this.discountPercent,
    required this.deliveryDays,
    this.shopName,
    this.shopId,
    this.ratingAvg   = 0.0,
    this.reviewCount = 0,
  });

  factory ProductModel.fromJson(Map<String, dynamic> j) => ProductModel(
        id:              (j['id']   as num).toInt(),
        name:             j['name'] as String,
        slug:             j['slug']         as String?,
        imageUrl:         j['imageUrl']     as String?,
        brandName:        j['brandName']    as String?,
        categoryName:     j['categoryName'] as String?,
        mrp:             (j['mrp']          as num).toDouble(),
        sellingPrice:    (j['sellingPrice']  as num).toDouble(),
        discountPercent: (j['discountPercent'] as num).toInt(),
        deliveryDays:    (j['deliveryDays']    as num).toInt(),
        shopName:         j['shopName'] as String?,
        shopId:           j['shopId'] != null ? (j['shopId'] as num).toInt() : null,
        ratingAvg:        j['ratingAvg']    != null ? (j['ratingAvg']    as num).toDouble() : 0.0,
        reviewCount:      j['reviewCount']  != null ? (j['reviewCount']  as num).toInt()    : 0,
      );
}

class HomeData {
  final List<BannerModel>   banners;
  final List<CategoryModel> categories;
  final List<ProductModel>  dealsOfTheDay;
  final List<ProductModel>  featured;
  final List<ProductModel>  newArrivals;
  final List<ProductModel>  topSelling;
  final List<ProductModel>  recommended;
  final List<ProductModel>  mostOrdered;
  final List<ProductModel>  mostViewed;
  final List<ProductModel>  recentlyViewed;
  final List<ProductModel>  trending;
  final String              greeting;
  /// The admin-arranged home screen; empty from servers that predate it.
  final List<HomeSectionModel> sections;

  const HomeData({
    required this.banners,
    required this.categories,
    required this.dealsOfTheDay,
    required this.featured,
    required this.newArrivals,
    required this.topSelling,
    required this.recommended,
    required this.mostOrdered,
    required this.mostViewed,
    required this.recentlyViewed,
    this.trending = const [],
    required this.greeting,
    this.sections = const [],
  });

  factory HomeData.fromJson(Map<String, dynamic> j) => HomeData(
        banners:        _list(j['banners'],        BannerModel.fromJson),
        categories:     _list(j['categories'],     CategoryModel.fromJson),
        dealsOfTheDay:  _list(j['dealsOfTheDay'],  ProductModel.fromJson),
        featured:       _list(j['featured'],       ProductModel.fromJson),
        newArrivals:    _list(j['newArrivals'],    ProductModel.fromJson),
        topSelling:     _list(j['topSelling'],     ProductModel.fromJson),
        recommended:    _list(j['recommended'],    ProductModel.fromJson),
        mostOrdered:    _list(j['mostOrdered'],    ProductModel.fromJson),
        mostViewed:     _list(j['mostViewed'],     ProductModel.fromJson),
        recentlyViewed: _list(j['recentlyViewed'], ProductModel.fromJson),
        trending:       _list(j['trending'],       ProductModel.fromJson),
        greeting:       j['greeting'] as String? ?? '',
        sections:       _list(j['sections'],       HomeSectionModel.fromJson),
      );

  static List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) f) =>
      (raw as List? ?? []).map((e) => f(e as Map<String, dynamic>)).toList();
}
