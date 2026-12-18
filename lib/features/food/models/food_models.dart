// The Food side: restaurants (shops of type RESTAURANT) and their dishes, as the
// server's /api/food endpoints return them. Prices already include any fee.

double _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String? _s(Object? v) => v == null || '$v'.isEmpty ? null : '$v';

/// VEG, NON_VEG or EGG.
enum FoodType {
  veg, nonVeg, egg;

  static FoodType? parse(Object? v) => switch ('$v') {
        'VEG' => FoodType.veg,
        'NON_VEG' => FoodType.nonVeg,
        'EGG' => FoodType.egg,
        _ => null,
      };
}

class FoodCategory {
  final int id;
  final String name;
  final String? emoji;
  final String? imageUrl;
  final int dishCount;
  const FoodCategory({required this.id, required this.name, this.emoji, this.imageUrl, this.dishCount = 0});

  factory FoodCategory.fromJson(Map<String, dynamic> j) => FoodCategory(
      id: _i(j['id']), name: '${j['name']}', emoji: _s(j['emoji']), imageUrl: _s(j['imageUrl']), dishCount: _i(j['dishCount']));
}

/// One size of a dish (Small, Medium, Large, Half, Full…) with its own price.
class DishSize {
  final int id;
  final String name;
  final double mrp;
  final double price;
  final int discountPercent;
  final bool available;
  const DishSize({
    required this.id,
    required this.name,
    required this.mrp,
    required this.price,
    this.discountPercent = 0,
    this.available = true,
  });

  factory DishSize.fromJson(Map<String, dynamic> j) => DishSize(
        id: _i(j['id']),
        name: '${j['name']}',
        mrp: _d(j['mrp']),
        price: _d(j['price']),
        discountPercent: _i(j['discountPercent']),
        available: j['available'] != false,
      );
}

/// A dish shown on a restaurant's card in the list.
class DishHighlight {
  final int listingId;
  final String name;
  final String? imageUrl;
  final double price;
  final FoodType? foodType;
  final bool hasSizes;
  const DishHighlight({
    required this.listingId,
    required this.name,
    this.imageUrl,
    required this.price,
    this.foodType,
    this.hasSizes = false,
  });

  factory DishHighlight.fromJson(Map<String, dynamic> j) => DishHighlight(
        listingId: _i(j['listingId']),
        name: '${j['name']}',
        imageUrl: _s(j['imageUrl']),
        price: _d(j['price']),
        foodType: FoodType.parse(j['foodType']),
        hasSizes: j['hasSizes'] == true,
      );
}

class Dish {
  final int listingId;
  final int productId;
  final String name;
  final String? description;
  final String? imageUrl;
  final FoodType? foodType;
  final int? categoryId;
  final String? categoryName;
  final double mrp;
  final double price;
  final int discountPercent;
  final bool available;
  final int restaurantId;
  final String restaurantName;
  final bool restaurantOpen;
  /// Small / Medium / Large, Half / Full…: empty for one price. With sizes, [price] is the "from" price.
  final List<DishSize> sizes;
  final int? prepMinutes;
  final bool bestseller;

  const Dish({
    required this.listingId,
    required this.productId,
    required this.name,
    this.description,
    this.imageUrl,
    this.foodType,
    this.categoryId,
    this.categoryName,
    required this.mrp,
    required this.price,
    this.discountPercent = 0,
    this.available = true,
    required this.restaurantId,
    required this.restaurantName,
    this.restaurantOpen = true,
    this.sizes = const [],
    this.prepMinutes,
    this.bestseller = false,
  });

  bool get onOffer => discountPercent > 0;
  bool get hasSizes => sizes.isNotEmpty;
  /// Can go in the cart right now.
  bool get orderable => available && restaurantOpen;

  /// Lowest available size price when sized, else [price].
  double get startingPrice {
    if (!hasSizes) return price;
    final avail = sizes.where((z) => z.available).toList();
    final pool = avail.isNotEmpty ? avail : sizes;
    return pool.map((z) => z.price).reduce((a, b) => a < b ? a : b);
  }

  factory Dish.fromJson(Map<String, dynamic> j) => Dish(
        listingId: _i(j['listingId']),
        productId: _i(j['productId']),
        name: '${j['name']}',
        description: _s(j['description']),
        imageUrl: _s(j['imageUrl']),
        foodType: FoodType.parse(j['foodType']),
        categoryId: j['categoryId'] == null ? null : _i(j['categoryId']),
        categoryName: _s(j['categoryName']),
        mrp: _d(j['mrp']),
        price: _d(j['price']),
        discountPercent: _i(j['discountPercent']),
        available: j['available'] != false,
        restaurantId: _i(j['restaurantId']),
        restaurantName: '${j['restaurantName'] ?? ''}',
        restaurantOpen: j['restaurantOpen'] != false,
        sizes: [
          for (final z in (j['sizes'] as List? ?? const []))
            DishSize.fromJson((z as Map).cast<String, dynamic>())
        ],
        prepMinutes: j['prepMinutes'] == null ? null : _i(j['prepMinutes']),
        bestseller: j['bestseller'] == true || j['popular'] == true || j['highlight'] == true,
      );
}

class Restaurant {
  final int id;
  final String name;
  final String? logoUrl;
  final String? coverUrl;
  final String? cuisines;
  final String? tagline;
  final String? description;
  final String? address;
  final double rating;
  final int etaMin;
  final int etaMax;
  final bool open;
  final int bestDiscount;
  final int offerCount;
  final int dishCount;
  final bool pureVeg;
  final List<int> categoryIds;
  final String? menuPdfUrl;
  /// Dishes shown on the card (the restaurant's picks, else its best with photos).
  final List<DishHighlight> highlights;

  const Restaurant({
    required this.id, required this.name, this.logoUrl, this.coverUrl, this.cuisines, this.tagline,
    this.description, this.address, this.rating = 0, this.etaMin = 30, this.etaMax = 40, this.open = true,
    this.bestDiscount = 0, this.offerCount = 0, this.dishCount = 0, this.pureVeg = false, this.categoryIds = const [],
    this.menuPdfUrl, this.highlights = const [],
  });

  String get eta => '$etaMin–$etaMax min';

  factory Restaurant.fromJson(Map<String, dynamic> j) => Restaurant(
        id: _i(j['id']),
        name: '${j['name']}',
        logoUrl: _s(j['logoUrl']),
        coverUrl: _s(j['coverUrl']),
        cuisines: _s(j['cuisines']),
        tagline: _s(j['tagline']),
        description: _s(j['description']),
        address: _s(j['address']),
        rating: _d(j['rating']),
        etaMin: _i(j['etaMin']),
        etaMax: _i(j['etaMax']),
        open: j['open'] != false,
        bestDiscount: _i(j['bestDiscount']),
        offerCount: _i(j['offerCount']),
        dishCount: _i(j['dishCount']),
        pureVeg: j['pureVeg'] == true,
        categoryIds: [for (final c in (j['categoryIds'] as List? ?? const [])) _i(c)],
        menuPdfUrl: _s(j['menuPdfUrl']),
        highlights: [for (final h in (j['highlights'] as List? ?? const [])) DishHighlight.fromJson((h as Map).cast<String, dynamic>())],
      );
}

class MenuSection {
  final String title;
  final String? emoji;
  final bool offers;
  final List<Dish> dishes;
  const MenuSection({required this.title, this.emoji, this.offers = false, required this.dishes});

  factory MenuSection.fromJson(Map<String, dynamic> j) => MenuSection(
        title: '${j['title']}',
        emoji: _s(j['emoji']),
        offers: j['offers'] == true,
        dishes: [for (final d in (j['dishes'] as List? ?? const [])) Dish.fromJson((d as Map).cast<String, dynamic>())],
      );
}

class RestaurantMenu {
  final Restaurant restaurant;
  final List<MenuSection> sections;
  const RestaurantMenu({required this.restaurant, required this.sections});

  factory RestaurantMenu.fromJson(Map<String, dynamic> j) => RestaurantMenu(
        restaurant: Restaurant.fromJson((j['restaurant'] as Map).cast<String, dynamic>()),
        sections: [for (final s in (j['sections'] as List? ?? const [])) MenuSection.fromJson((s as Map).cast<String, dynamic>())],
      );
}

class FoodHome {
  final List<FoodCategory> categories;
  final List<Dish> offers;
  final List<Restaurant> restaurants;
  const FoodHome({this.categories = const [], this.offers = const [], this.restaurants = const []});

  factory FoodHome.fromJson(Map<String, dynamic> j) => FoodHome(
        categories: [for (final c in (j['categories'] as List? ?? const [])) FoodCategory.fromJson((c as Map).cast<String, dynamic>())],
        offers: [for (final d in (j['offers'] as List? ?? const [])) Dish.fromJson((d as Map).cast<String, dynamic>())],
        restaurants: [for (final r in (j['restaurants'] as List? ?? const [])) Restaurant.fromJson((r as Map).cast<String, dynamic>())],
      );
}
