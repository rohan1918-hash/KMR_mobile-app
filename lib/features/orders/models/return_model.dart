/// A return of a delivered order: the customer's request, the pickup, the refund.
class ReturnLine {
  final int orderItemId;
  final String name;
  final String? imageUrl;
  final int quantity;
  final double price;
  const ReturnLine({required this.orderItemId, required this.name, this.imageUrl, required this.quantity, required this.price});

  factory ReturnLine.fromJson(Map<String, dynamic> j) => ReturnLine(
        orderItemId: (j['orderItemId'] as num).toInt(),
        name: j['name'] as String? ?? '',
        imageUrl: j['imageUrl'] as String?,
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        price: (j['price'] as num?)?.toDouble() ?? 0,
      );
}

class OrderReturnInfo {
  final int id;
  final String status; // REQUESTED | PICKUP_ASSIGNED | PICKUP_FAILED | PICKED_UP | RETURNED | NO_PICKUP | REJECTED | CANCELLED
  final String reason;
  final List<ReturnLine> items;
  final double refundAmount;
  final bool refundApproved;
  final String? refundStatus; // PENDING | SUCCESS | FAILED
  final String? pickupCode;
  final String? refundUpi;
  final String? rejectReason;
  final String? failReason;
  final String? riderName;
  final String? riderPhone;

  const OrderReturnInfo({
    required this.id,
    required this.status,
    required this.reason,
    required this.items,
    required this.refundAmount,
    required this.refundApproved,
    this.refundStatus,
    this.pickupCode,
    this.refundUpi,
    this.rejectReason,
    this.failReason,
    this.riderName,
    this.riderPhone,
  });

  bool get canCancel => const ['REQUESTED', 'PICKUP_ASSIGNED', 'PICKUP_FAILED'].contains(status);

  factory OrderReturnInfo.fromJson(Map<String, dynamic> j) {
    final rider = (j['rider'] as Map?)?.cast<String, dynamic>();
    return OrderReturnInfo(
      id: (j['id'] as num).toInt(),
      status: j['status'] as String? ?? '',
      reason: j['reason'] as String? ?? '',
      items: ((j['items'] as List?) ?? []).map((e) => ReturnLine.fromJson(e as Map<String, dynamic>)).toList(),
      refundAmount: (j['refundAmount'] as num?)?.toDouble() ?? 0,
      refundApproved: j['refundApproved'] == true,
      refundStatus: j['refundStatus'] as String?,
      pickupCode: j['pickupCode'] as String?,
      refundUpi: j['refundUpi'] as String?,
      rejectReason: j['rejectReason'] as String?,
      failReason: j['failReason'] as String?,
      riderName: rider?['name'] as String?,
      riderPhone: rider?['phone'] as String?,
    );
  }
}

/// Everything the order screen needs about returns.
class OrderReturnState {
  final bool open;
  final String? until;
  final String? message;
  final int windowDays;
  final String paymentMethod;
  final List<ReturnLine> items;
  final OrderReturnInfo? current;

  const OrderReturnState({
    required this.open,
    this.until,
    this.message,
    required this.windowDays,
    required this.paymentMethod,
    required this.items,
    this.current,
  });

  factory OrderReturnState.fromJson(Map<String, dynamic> j) {
    final w = (j['window'] as Map?)?.cast<String, dynamic>() ?? const {};
    final c = j['current'];
    return OrderReturnState(
      open: w['open'] == true,
      until: w['until'] as String?,
      message: w['message'] as String?,
      windowDays: (j['returnWindowDays'] as num?)?.toInt() ?? 2,
      paymentMethod: j['paymentMethod'] as String? ?? 'ONLINE',
      items: ((j['items'] as List?) ?? []).map((e) => ReturnLine.fromJson(e as Map<String, dynamic>)).toList(),
      current: c is Map ? OrderReturnInfo.fromJson(c.cast<String, dynamic>()) : null,
    );
  }
}
