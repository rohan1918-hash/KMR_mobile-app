class AppliedCouponLine {
  final String code;
  final int? shopId;
  final String? shopName;
  final double eligibleAmount;
  final double discount;
  final bool freeDelivery;
  final String message;

  const AppliedCouponLine({
    required this.code,
    this.shopId,
    this.shopName,
    this.eligibleAmount = 0,
    required this.discount,
    this.freeDelivery = false,
    this.message = '',
  });

  factory AppliedCouponLine.fromJson(Map<String, dynamic> j) => AppliedCouponLine(
        code: j['code'] as String? ?? '',
        shopId: (j['shopId'] as num?)?.toInt(),
        shopName: j['shopName'] as String?,
        eligibleAmount: (j['eligibleAmount'] as num? ?? 0).toDouble(),
        discount: (j['discount'] as num? ?? 0).toDouble(),
        freeDelivery: j['freeDelivery'] as bool? ?? false,
        message: j['message'] as String? ?? '',
      );
}

/// Result of previewing one or more coupons against the cart.
class CouponResult {
  final bool valid;
  final String code;
  final double discount;
  final String message;
  final int? shopId;
  final String? shopName;
  final bool freeDelivery;
  final double eligibleAmount;
  final List<AppliedCouponLine> applied;

  const CouponResult({
    required this.valid,
    required this.code,
    required this.discount,
    required this.message,
    this.shopId,
    this.shopName,
    this.freeDelivery = false,
    this.eligibleAmount = 0,
    this.applied = const [],
  });

  List<String> get appliedCodes => applied.isNotEmpty
      ? [for (final a in applied) if (a.code.isNotEmpty) a.code]
      : (code.isNotEmpty ? [code] : const []);

  factory CouponResult.fromJson(Map<String, dynamic> j) {
    final list = (j['applied'] as List?)
            ?.map((e) => AppliedCouponLine.fromJson((e as Map).cast<String, dynamic>()))
            .toList() ??
        const <AppliedCouponLine>[];
    return CouponResult(
      valid: j['valid'] as bool? ?? false,
      code: j['code'] as String? ?? '',
      discount: (j['discount'] as num? ?? 0).toDouble(),
      message: j['message'] as String? ?? '',
      shopId: (j['shopId'] as num?)?.toInt(),
      shopName: j['shopName'] as String?,
      freeDelivery: j['freeDelivery'] as bool? ?? false,
      eligibleAmount: (j['eligibleAmount'] as num? ?? 0).toDouble(),
      applied: list,
    );
  }
}

/// An available offer shown to the user (GET /api/coupons).
class AvailableCoupon {
  final String code;
  final String? description;
  final String type; // FLAT | PERCENT | FREE_DELIVERY
  final double value;
  final double minCartValue;
  final double? maxDiscount;
  final int? shopId;
  final String? shopName;
  final bool freeDelivery;
  final String scope;

  const AvailableCoupon({
    required this.code,
    this.description,
    required this.type,
    required this.value,
    required this.minCartValue,
    this.maxDiscount,
    this.shopId,
    this.shopName,
    this.freeDelivery = false,
    this.scope = 'ALL_PRODUCTS',
  });

  /// Compact badge label for offer chips (e.g. "20% OFF" or "₹100 OFF").
  String get benefitLabel {
    if (type.toUpperCase() == 'FREE_DELIVERY') return 'FREE DEL';
    final v = value.truncateToDouble() == value ? value.toInt().toString() : value.toStringAsFixed(0);
    if (type.toUpperCase() == 'PERCENT') {
      return '$v% OFF';
    }
    return '₹$v OFF';
  }

  factory AvailableCoupon.fromJson(Map<String, dynamic> j) => AvailableCoupon(
        code: j['code'] as String,
        description: j['description'] as String?,
        type: j['type'] as String? ?? 'FLAT',
        value: (j['value'] as num? ?? 0).toDouble(),
        minCartValue: (j['minCartValue'] as num? ?? 0).toDouble(),
        maxDiscount: (j['maxDiscount'] as num?)?.toDouble(),
        shopId: (j['shopId'] as num?)?.toInt(),
        shopName: j['shopName'] as String?,
        freeDelivery: j['freeDelivery'] as bool? ?? false,
        scope: j['scope'] as String? ?? 'ALL_PRODUCTS',
      );
}
