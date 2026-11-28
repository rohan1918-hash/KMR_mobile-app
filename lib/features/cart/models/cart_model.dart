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
  const ShopDelivery(this.shopId, this.shopName, this.open, this.itemsTotal, this.deliveryCharge, this.distanceKm, this.prepMinutes);

  factory ShopDelivery.fromJson(Map<String, dynamic> j) => ShopDelivery(
        (j['shopId'] as num).toInt(),
        (j['shopName'] ?? '') as String,
        j['open'] != false,
        (j['itemsTotal'] as num? ?? 0).toDouble(),
        (j['deliveryCharge'] as num? ?? 0).toDouble(),
        (j['distanceKm'] as num?)?.toDouble(),
        (j['prepMinutes'] as num? ?? 20).toInt(),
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
        deliveryNotice = null;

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
      );
}

extension CartShops on CartData {
  /// Shops in the cart that can't take orders right now.
  List<String> get closedShops => deliveries.where((d) => !d.open).map((d) => d.shopName).toList();
}
