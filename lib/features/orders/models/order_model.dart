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
  final String? checkoutRef;
  final String? shopName;
  final String? deliveryState;
  final String? refundStatus;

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
    this.checkoutRef,
    this.shopName,
    this.deliveryState,
    this.refundStatus,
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
        checkoutRef: j['checkoutRef'] as String?,
        shopName: j['shopName'] as String?,
        deliveryState: j['deliveryState'] as String?,
        refundStatus: j['refundStatus'] as String?,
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
  /// The customer's star rating of this product, if they reviewed it.
  final int? myRating;
  /// Chosen size label if supplied separately ("Small", "Large", "Half"…).
  final String? variantName;
  /// The customer's note for the restaurant ("less spicy").
  final String? note;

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
    this.myRating,
    this.variantName,
    this.note,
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
        myRating: (j['myRating'] as num?)?.toInt(),
        variantName: j['variantName'] as String?,
        note: j['note'] as String?,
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
  final int? deliveryAgentId;
  final String? deliveryState; // ASSIGNED | ACCEPTED | PICKED_UP | ARRIVED | DELIVERED
  final String? checkoutRef;
  final OrderShop? shop;
  final String? customerNote;
  final String? cancelReason;
  final String? cancelledBy;
  final String? refundStatus; // PENDING | SUCCESS | FAILED
  final double? refundAmount;
  final bool canCancel;
  final bool canRetryPayment;
  /// 4-digit code the customer gives the rider at the door (set once picked up).
  final String? deliveryOtp;
  /// Promo code used at checkout, if any.
  final String? couponCode;
  final String? codMode; // CASH | UPI once a cash-on-delivery order is paid
  final String? deliveryPartnerName;
  final int? deliveryRating;          // the customer's rating of the delivery partner
  final String? deliveryRatingComment;
  final bool canRateDelivery;         // delivered and not rated yet
  /// Restaurants: packing charges and GST on the food bill (in totalAmount).
  final double packingCharge;
  final double foodGst;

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
    this.deliveryAgentId,
    this.deliveryState,
    this.checkoutRef,
    this.shop,
    this.customerNote,
    this.cancelReason,
    this.cancelledBy,
    this.refundStatus,
    this.refundAmount,
    this.deliveryPartnerName,
    this.deliveryRating,
    this.deliveryRatingComment,
    this.canRateDelivery = false,
    this.packingCharge = 0,
    this.foodGst = 0,
    this.canCancel = false,
    this.canRetryPayment = false,
    this.deliveryOtp,
    this.couponCode,
    this.codMode,
  });

  /// A rider is assigned and the order hasn't reached the customer yet.
  bool get hasActiveDelivery =>
      deliveryAgentId != null &&
      const {'ASSIGNED', 'ACCEPTED', 'PICKED_UP', 'ARRIVED'}.contains(deliveryState) &&
      status != 'DELIVERED' &&
      status != 'CANCELLED';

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
        deliveryAgentId: (j['deliveryAgentId'] as num?)?.toInt(),
        deliveryState: j['deliveryState'] as String?,
        checkoutRef: j['checkoutRef'] as String?,
        shop: j['shop'] is Map ? OrderShop.fromJson(j['shop'] as Map<String, dynamic>) : null,
        customerNote: j['customerNote'] as String?,
        cancelReason: j['cancelReason'] as String?,
        cancelledBy: j['cancelledBy'] as String?,
        refundStatus: j['refundStatus'] as String?,
        refundAmount: (j['refundAmount'] as num?)?.toDouble(),
        canCancel: j['canCancel'] == true,
        canRetryPayment: j['canRetryPayment'] == true,
        deliveryOtp: j['deliveryOtp'] as String?,
        couponCode: j['couponCode'] as String?,
        codMode: j['codMode'] as String?,
        deliveryPartnerName: j['deliveryPartnerName'] as String?,
        deliveryRating: (j['deliveryRating'] as num?)?.toInt(),
        deliveryRatingComment: j['deliveryRatingComment'] as String?,
        canRateDelivery: j['canRateDelivery'] == true,
        packingCharge: (j['packingCharge'] as num?)?.toDouble() ?? 0,
        foodGst: (j['foodGst'] as num?)?.toDouble() ?? 0,
      );
}

/// Response of POST /api/orders.
/// The seller of an order (shown per the Consumer Protection (E-Commerce) Rules).
class OrderShop {
  final int id;
  final String name;
  final String? phone;
  final String? address;
  final String? city;
  final String? gstin;
  const OrderShop(this.id, this.name, this.phone, this.address, this.city, this.gstin);

  factory OrderShop.fromJson(Map<String, dynamic> j) => OrderShop(
        (j['id'] as num).toInt(),
        (j['name'] ?? '') as String,
        j['phone'] as String?,
        j['address'] as String?,
        j['city'] as String?,
        j['gstin'] as String?,
      );
}

/// Result of checkout: one order per shop, paid together.
class PlaceOrderResult {
  final String checkoutRef;
  final int orderId;
  final String orderNumber;
  final String paymentMethod;
  final String paymentStatus;
  final double amountPayable;
  final List<ShopOrderSummary> orders;
  final String? gateway; // CASHFREE | DEV
  final String? environment; // SANDBOX | PRODUCTION | DEV
  final String? gatewayOrderId;
  final String? paymentSessionId;

  const PlaceOrderResult({
    required this.checkoutRef,
    required this.orderId,
    required this.orderNumber,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.amountPayable,
    required this.orders,
    this.gateway,
    this.environment,
    this.gatewayOrderId,
    this.paymentSessionId,
  });

  bool get isOnline => paymentMethod == 'ONLINE';

  /// A real Cashfree checkout is needed (otherwise the server simulates payment).
  bool get hasLiveGateway =>
      gateway == 'CASHFREE' && paymentSessionId != null && paymentSessionId!.isNotEmpty;

  factory PlaceOrderResult.fromJson(Map<String, dynamic> j) => PlaceOrderResult(
        checkoutRef: (j['checkoutRef'] ?? j['orderNumber']) as String,
        orderId: (j['orderId'] as num).toInt(),
        orderNumber: j['orderNumber'] as String,
        paymentMethod: j['paymentMethod'] as String,
        paymentStatus: j['paymentStatus'] as String,
        amountPayable: (j['amountPayable'] as num).toDouble(),
        orders: (j['orders'] as List? ?? [])
            .map((e) => ShopOrderSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        gateway: j['gateway'] as String?,
        environment: j['environment'] as String?,
        gatewayOrderId: j['gatewayOrderId'] as String?,
        paymentSessionId: j['paymentSessionId'] as String?,
      );
}

class ShopOrderSummary {
  final int orderId;
  final String orderNumber;
  final String shopName;
  final double total;
  const ShopOrderSummary(this.orderId, this.orderNumber, this.shopName, this.total);

  factory ShopOrderSummary.fromJson(Map<String, dynamic> j) => ShopOrderSummary(
        (j['orderId'] as num).toInt(),
        j['orderNumber'] as String,
        (j['shopName'] ?? '') as String,
        (j['total'] as num? ?? 0).toDouble(),
      );
}
