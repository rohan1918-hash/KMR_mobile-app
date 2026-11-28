class CartItemModel {
  final int cartItemId;
  final int shopProductId;
  final int productId;
  final String productName;
  final String? productImageUrl;
  final String? brandName;
  final int? shopId;
  final String shopName;
  final bool shopOpen;
  final double mrp;
  final double sellingPrice;
  final int discountPercent;
  final int quantity;
  final int maxQuantity;
  final int deliveryDays;
  final double itemTotal;
  /// The size picked for a dish with sizes (Half, Large…); productName already ends with it.
  final int? variantId;
  final String? variantName;
  /// The customer's note for the restaurant ("less spicy").
  final String? note;
  /// Restaurants: packing charge per unit.
  final double packingCharge;

  const CartItemModel({
    required this.cartItemId,
    required this.shopProductId,
    required this.productId,
    required this.productName,
    this.productImageUrl,
    this.brandName,
    this.shopId,
    required this.shopName,
    this.shopOpen = true,
    required this.mrp,
    required this.sellingPrice,
    required this.discountPercent,
    required this.quantity,
    required this.maxQuantity,
    required this.deliveryDays,
    required this.itemTotal,
    this.variantId,
    this.variantName,
    this.note,
    this.packingCharge = 0,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> j) => CartItemModel(
        cartItemId:      (j['cartItemId']      as num).toInt(),
        shopProductId:   (j['shopProductId']   as num).toInt(),
        productId:       (j['productId']       as num).toInt(),
        productName:      j['productName']      as String,
        productImageUrl:  j['productImageUrl']  as String?,
        brandName:        j['brandName']        as String?,
        shopId:          (j['shopId']           as num?)?.toInt(),
        shopName:         j['shopName']         as String,
        shopOpen:         j['shopOpen']         != false,
        mrp:             (j['mrp']              as num).toDouble(),
        sellingPrice:    (j['sellingPrice']     as num).toDouble(),
        discountPercent: (j['discountPercent']  as num).toInt(),
        quantity:        (j['quantity']         as num).toInt(),
        maxQuantity:     (j['maxQuantity']      as num).toInt(),
        deliveryDays:    (j['deliveryDays']     as num).toInt(),
        itemTotal:       (j['itemTotal']        as num).toDouble(),
        variantId:       (j['variantId']        as num?)?.toInt(),
        variantName:      j['variantName']      as String?,
        note:             j['note']             as String?,
        packingCharge:   (j['packingCharge']    as num?)?.toDouble() ?? 0,
      );

  CartItemModel copyWith({int? quantity, double? itemTotal}) => CartItemModel(
        cartItemId:      cartItemId,
        shopProductId:   shopProductId,
        productId:       productId,
        productName:     productName,
        productImageUrl: productImageUrl,
        brandName:       brandName,
        shopId:          shopId,
        shopName:        shopName,
        shopOpen:        shopOpen,
        mrp:             mrp,
        sellingPrice:    sellingPrice,
        discountPercent: discountPercent,
        quantity:        quantity        ?? this.quantity,
        maxQuantity:     maxQuantity,
        deliveryDays:    deliveryDays,
        itemTotal:       itemTotal       ?? this.itemTotal,
        variantId:       variantId,
        variantName:     variantName,
        note:            note,
        packingCharge:   packingCharge,
      );
}

/// One shop's part of the cart — delivered separately, with its own fee.
class ShopDelivery {
  final int shopId;
  final String shopName;
  final bool open;
  final double itemsTotal;
  final double deliveryCharge;
  final double? distanceKm;
  final int prepMinutes;
  final bool restaurant;
  /// Restaurants: packing charges and GST on their bill.
  final double packing;
  final double foodGst;
  const ShopDelivery(this.shopId, this.shopName, this.open, this.itemsTotal, this.deliveryCharge, this.distanceKm, this.prepMinutes,
      {this.restaurant = false, this.packing = 0, this.foodGst = 0});

  factory ShopDelivery.fromJson(Map<String, dynamic> j) => ShopDelivery(
        (j['shopId'] as num).toInt(),
        (j['shopName'] ?? '') as String,
        j['open'] != false,
        (j['itemsTotal'] as num? ?? 0).toDouble(),
        (j['deliveryCharge'] as num? ?? 0).toDouble(),
        (j['distanceKm'] as num?)?.toDouble(),
        (j['prepMinutes'] as num? ?? 20).toInt(),
        restaurant: j['restaurant'] == true,
        packing: (j['packing'] as num? ?? 0).toDouble(),
        foodGst: (j['foodGst'] as num? ?? 0).toDouble(),
      );
}

/// What can be ordered together: one restaurant, or every shop.
class CartGroup {
  final String key;
  final String name;
  final List<int> shopIds;
  final bool restaurant;
  final int itemCount;
  final double itemsTotal;
  const CartGroup({required this.key, required this.name, required this.shopIds, this.restaurant = false,
      this.itemCount = 0, this.itemsTotal = 0});

  factory CartGroup.fromJson(Map<String, dynamic> j) => CartGroup(
        key: '${j['key']}',
        name: '${j['name'] ?? ''}',
        shopIds: [for (final s in (j['shopIds'] as List? ?? const [])) (s as num).toInt()],
        restaurant: j['restaurant'] == true,
        itemCount: (j['itemCount'] as num? ?? 0).toInt(),
        itemsTotal: (j['itemsTotal'] as num? ?? 0).toDouble(),
      );
}

class CartData {
  final List<CartItemModel> items;
  final List<ShopDelivery> deliveries;
  final int    totalItems;
  final double subtotal;
  final double productFee;
  final double gst;
  final double totalSavings;
  final double deliveryCharge;
  final double totalAmount;
  /// False when the chosen address (or a shop) is outside the delivery area.
  final bool deliverable;
  /// Why not, worded for the customer (from the server).
  final String? deliveryNotice;
  /// Restaurants: packing charges and GST on their bills (included in totalAmount).
  final double packingCharges;
  final double foodGst;
  /// What can be ordered together (each restaurant on its own, all shops together).
  final List<CartGroup> groups;

  const CartData({
    required this.items,
    this.deliveries = const [],
    required this.totalItems,
    required this.subtotal,
    this.productFee = 0,
    this.gst = 0,
    required this.totalSavings,
    required this.deliveryCharge,
    required this.totalAmount,
    this.deliverable = true,
    this.deliveryNotice,
    this.packingCharges = 0,
    this.foodGst = 0,
    this.groups = const [],
  });

  const CartData.empty()
      : items          = const [],
        deliveries     = const [],
        totalItems     = 0,
        subtotal       = 0,
        productFee     = 0,
        gst            = 0,
        totalSavings   = 0,
        deliveryCharge = 0,
        totalAmount    = 0,
        deliverable    = true,
        deliveryNotice = null,
        packingCharges = 0,
        foodGst        = 0,
        groups         = const [];

  factory CartData.fromJson(Map<String, dynamic> j) => CartData(
        items:         (j['items']   as List? ?? [])
                           .map((e) => CartItemModel.fromJson(
                               e as Map<String, dynamic>))
                           .toList(),
        deliveries:    (j['deliveries'] as List? ?? [])
                           .map((e) => ShopDelivery.fromJson(e as Map<String, dynamic>))
                           .toList(),
        totalItems:    (j['totalItems']    as num).toInt(),
        subtotal:      (j['subtotal']      as num).toDouble(),
        productFee:    (j['productFee']    as num?)?.toDouble() ?? (j['subtotal'] as num).toDouble(),
        gst:           (j['gst']           as num?)?.toDouble() ?? 0,
        totalSavings:  (j['totalSavings']  as num).toDouble(),
        deliveryCharge:(j['deliveryCharge'] as num).toDouble(),
        totalAmount:   (j['totalAmount']   as num).toDouble(),
        deliverable:   j['deliverable'] != false,
        deliveryNotice: j['deliveryNotice'] as String?,
        packingCharges: (j['packingCharges'] as num?)?.toDouble() ?? 0,
        foodGst:       (j['foodGst']       as num?)?.toDouble() ?? 0,
        groups:        [for (final g in (j['groups'] as List? ?? const [])) CartGroup.fromJson((g as Map).cast<String, dynamic>())],
      );

  /// Just one group's part of the cart (one order), totals recounted. Null = all.
  CartData only(CartGroup? g) {
    if (g == null) return this;
    final its = items.where((i) => g.shopIds.contains(i.shopId)).toList();
    final ds = deliveries.where((d) => g.shopIds.contains(d.shopId)).toList();
    final sub = its.fold<double>(0, (a, i) => a + i.itemTotal);
    final save = its.fold<double>(0, (a, i) => a + (i.mrp - i.sellingPrice) * i.quantity);
    final del = ds.fold<double>(0, (a, d) => a + d.deliveryCharge);
    final pack = ds.fold<double>(0, (a, d) => a + d.packing);
    final gst = ds.fold<double>(0, (a, d) => a + d.foodGst);
    return CartData(
      items: its, deliveries: ds, totalItems: its.length, subtotal: sub, productFee: sub, gst: 0,
      totalSavings: save, deliveryCharge: del, totalAmount: sub + del + pack + gst,
      deliverable: deliverable, deliveryNotice: deliveryNotice, packingCharges: pack, foodGst: gst, groups: groups,
    );
  }
}

extension CartShops on CartData {
  /// Shops in the cart that can't take orders right now.
  List<String> get closedShops => deliveries.where((d) => !d.open).map((d) => d.shopName).toList();
}
