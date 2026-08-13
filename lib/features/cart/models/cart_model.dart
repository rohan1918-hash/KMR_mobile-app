class CartItemModel {
  final int cartItemId;
  final int shopProductId;
  final int productId;
  final String productName;
  final String? productImageUrl;
  final String? brandName;
  final String shopName;
  final double mrp;
  final double sellingPrice;
  final int discountPercent;
  final int quantity;
  final int maxQuantity;
  final int deliveryDays;
  final double itemTotal;

  const CartItemModel({
    required this.cartItemId,
    required this.shopProductId,
    required this.productId,
    required this.productName,
    this.productImageUrl,
    this.brandName,
    required this.shopName,
    required this.mrp,
    required this.sellingPrice,
    required this.discountPercent,
    required this.quantity,
    required this.maxQuantity,
    required this.deliveryDays,
    required this.itemTotal,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> j) => CartItemModel(
        cartItemId:      (j['cartItemId']      as num).toInt(),
        shopProductId:   (j['shopProductId']   as num).toInt(),
        productId:       (j['productId']       as num).toInt(),
        productName:      j['productName']      as String,
        productImageUrl:  j['productImageUrl']  as String?,
        brandName:        j['brandName']        as String?,
        shopName:         j['shopName']         as String,
        mrp:             (j['mrp']              as num).toDouble(),
        sellingPrice:    (j['sellingPrice']     as num).toDouble(),
        discountPercent: (j['discountPercent']  as num).toInt(),
        quantity:        (j['quantity']         as num).toInt(),
        maxQuantity:     (j['maxQuantity']      as num).toInt(),
        deliveryDays:    (j['deliveryDays']     as num).toInt(),
        itemTotal:       (j['itemTotal']        as num).toDouble(),
      );

  CartItemModel copyWith({int? quantity, double? itemTotal}) => CartItemModel(
        cartItemId:      cartItemId,
        shopProductId:   shopProductId,
        productId:       productId,
        productName:     productName,
        productImageUrl: productImageUrl,
        brandName:       brandName,
        shopName:        shopName,
        mrp:             mrp,
        sellingPrice:    sellingPrice,
        discountPercent: discountPercent,
        quantity:        quantity        ?? this.quantity,
        maxQuantity:     maxQuantity,
        deliveryDays:    deliveryDays,
        itemTotal:       itemTotal       ?? this.itemTotal,
      );
}

class CartData {
  final List<CartItemModel> items;
  final int    totalItems;
  final double subtotal;
  final double productFee;
  final double gst;
  final double totalSavings;
  final double deliveryCharge;
  final double totalAmount;

  const CartData({
    required this.items,
    required this.totalItems,
    required this.subtotal,
    this.productFee = 0,
    this.gst = 0,
    required this.totalSavings,
    required this.deliveryCharge,
    required this.totalAmount,
  });

  const CartData.empty()
      : items          = const [],
        totalItems     = 0,
        subtotal       = 0,
        productFee     = 0,
        gst            = 0,
        totalSavings   = 0,
        deliveryCharge = 0,
        totalAmount    = 0;

  factory CartData.fromJson(Map<String, dynamic> j) => CartData(
        items:         (j['items']   as List? ?? [])
                           .map((e) => CartItemModel.fromJson(
                               e as Map<String, dynamic>))
                           .toList(),
        totalItems:    (j['totalItems']    as num).toInt(),
        subtotal:      (j['subtotal']      as num).toDouble(),
        productFee:    (j['productFee']    as num?)?.toDouble() ?? (j['subtotal'] as num).toDouble(),
        gst:           (j['gst']           as num?)?.toDouble() ?? 0,
        totalSavings:  (j['totalSavings']  as num).toDouble(),
        deliveryCharge:(j['deliveryCharge'] as num).toDouble(),
        totalAmount:   (j['totalAmount']   as num).toDouble(),
      );
}
