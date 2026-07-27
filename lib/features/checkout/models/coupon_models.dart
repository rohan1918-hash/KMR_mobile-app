/// Result of previewing a coupon against the cart total.
class CouponResult {
  final bool valid;
  final String code;
  final double discount;
  final String message;

  const CouponResult({
    required this.valid,
    required this.code,
    required this.discount,
    required this.message,
  });

  factory CouponResult.fromJson(Map<String, dynamic> j) => CouponResult(
        valid: j['valid'] as bool? ?? false,
        code: j['code'] as String? ?? '',
        discount: (j['discount'] as num? ?? 0).toDouble(),
        message: j['message'] as String? ?? '',
      );
}

/// An available offer shown to the user (GET /api/coupons).
class AvailableCoupon {
  final String code;
  final String? description;
  final String type; // FLAT | PERCENT
  final double value;
  final double minCartValue;

  const AvailableCoupon({
    required this.code,
    this.description,
    required this.type,
    required this.value,
    required this.minCartValue,
  });

  factory AvailableCoupon.fromJson(Map<String, dynamic> j) => AvailableCoupon(
        code: j['code'] as String,
        description: j['description'] as String?,
        type: j['type'] as String? ?? 'FLAT',
        value: (j['value'] as num? ?? 0).toDouble(),
        minCartValue: (j['minCartValue'] as num? ?? 0).toDouble(),
      );
}
