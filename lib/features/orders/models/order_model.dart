import '../../address/models/address_model.dart';

class OrderSummary {
  final int id;
  final String orderNumber;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final double totalAmount;
  final int itemCount;
  final String? firstItemImage;
  final String? createdAt;

  const OrderSummary({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.totalAmount,
    required this.itemCount,
    this.firstItemImage,
    this.createdAt,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> j) => OrderSummary(
        id: (j['id'] as num).toInt(),
        orderNumber: j['orderNumber'] as String,
        status: j['status'] as String,
        paymentMethod: j['paymentMethod'] as String,
        paymentStatus: j['paymentStatus'] as String,
        totalAmount: (j['totalAmount'] as num).toDouble(),
        itemCount: (j['itemCount'] as num).toInt(),
        firstItemImage: j['firstItemImage'] as String?,
        createdAt: j['createdAt'] as String?,
      );
}

class OrderItem {
  final int productId;
  final String name;
  final String? imageUrl;
  final int shopId;
  final String shopName;
  final int quantity;
  final double price;
  final double lineTotal;
  final String status;

  const OrderItem({
    required this.productId,
    required this.name,
    this.imageUrl,
    required this.shopId,
    required this.shopName,
    required this.quantity,
    required this.price,
    required this.lineTotal,
    required this.status,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        productId: (j['productId'] as num).toInt(),
        name: j['name'] as String,
        imageUrl: j['imageUrl'] as String?,
        shopId: (j['shopId'] as num).toInt(),
        shopName: j['shopName'] as String,
        quantity: (j['quantity'] as num).toInt(),
        price: (j['price'] as num).toDouble(),
        lineTotal: (j['lineTotal'] as num).toDouble(),
        status: j['status'] as String? ?? 'PLACED',
      );
}

class ShopSettlement {
  final int shopId;
  final String shopName;
  final bool isOfficial;
  final double amount;

  const ShopSettlement({
    required this.shopId,
    required this.shopName,
    required this.isOfficial,
    required this.amount,
  });

  factory ShopSettlement.fromJson(Map<String, dynamic> j) => ShopSettlement(
        shopId: (j['shopId'] as num).toInt(),
        shopName: j['shopName'] as String,
        isOfficial: j['isOfficial'] as bool? ?? false,
        amount: (j['amount'] as num).toDouble(),
      );
}

class OrderDetail {
  final int id;
  final String orderNumber;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final double subtotal;
  final double productFee;
  final double gst;
  final double deliveryCharge;
  final double discountAmount;
  final double totalAmount;
  final AddressModel? shippingAddress;
  final List<OrderItem> items;
  final List<ShopSettlement> shopSettlements;
  final double platformDeliveryEarning;
  final List<String> statusTimeline;
  final String? estimatedDeliveryAt;
  final String? createdAt;

  const OrderDetail({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.subtotal,
    this.productFee = 0,
    this.gst = 0,
    required this.deliveryCharge,
    required this.discountAmount,
    required this.totalAmount,
    this.shippingAddress,
    required this.items,
    required this.shopSettlements,
    required this.platformDeliveryEarning,
    required this.statusTimeline,
    this.estimatedDeliveryAt,
    this.createdAt,
  });

  factory OrderDetail.fromJson(Map<String, dynamic> j) => OrderDetail(
        id: (j['id'] as num).toInt(),
        orderNumber: j['orderNumber'] as String,
        status: j['status'] as String,
        paymentMethod: j['paymentMethod'] as String,
        paymentStatus: j['paymentStatus'] as String,
        subtotal: (j['subtotal'] as num).toDouble(),
        productFee: (j['productFee'] as num?)?.toDouble() ?? (j['subtotal'] as num).toDouble(),
        gst: (j['gst'] as num?)?.toDouble() ?? 0,
        deliveryCharge: (j['deliveryCharge'] as num).toDouble(),
        discountAmount: (j['discountAmount'] as num).toDouble(),
        totalAmount: (j['totalAmount'] as num).toDouble(),
        shippingAddress: j['shippingAddress'] != null
            ? AddressModel.fromJson(j['shippingAddress'] as Map<String, dynamic>)
            : null,
        items: (j['items'] as List? ?? [])
            .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        shopSettlements: (j['shopSettlements'] as List? ?? [])
            .map((e) => ShopSettlement.fromJson(e as Map<String, dynamic>))
            .toList(),
        platformDeliveryEarning:
            (j['platformDeliveryEarning'] as num? ?? 0).toDouble(),
        statusTimeline:
            (j['statusTimeline'] as List? ?? []).map((e) => e as String).toList(),
        estimatedDeliveryAt: j['estimatedDeliveryAt'] as String?,
        createdAt: j['createdAt'] as String?,
      );
}

/// Response of POST /api/orders.
class PlaceOrderResult {
  final int orderId;
  final String orderNumber;
  final String paymentMethod;
  final String paymentStatus;
  final double amountPayable;
  final String? razorpayOrderId;
  final String? razorpayKeyId;

  const PlaceOrderResult({
    required this.orderId,
    required this.orderNumber,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.amountPayable,
    this.razorpayOrderId,
    this.razorpayKeyId,
  });

  bool get isOnline => paymentMethod == 'ONLINE';

  /// Live Razorpay checkout is possible only when the backend returned a real key.
  bool get hasLiveGateway =>
      razorpayKeyId != null && razorpayKeyId!.isNotEmpty &&
      razorpayOrderId != null && razorpayOrderId!.isNotEmpty;

  factory PlaceOrderResult.fromJson(Map<String, dynamic> j) => PlaceOrderResult(
        orderId: (j['orderId'] as num).toInt(),
        orderNumber: j['orderNumber'] as String,
        paymentMethod: j['paymentMethod'] as String,
        paymentStatus: j['paymentStatus'] as String,
        amountPayable: (j['amountPayable'] as num).toDouble(),
        razorpayOrderId: j['razorpayOrderId'] as String?,
        razorpayKeyId: j['razorpayKeyId'] as String?,
      );
}
