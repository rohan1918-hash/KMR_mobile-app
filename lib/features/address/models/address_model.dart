class AddressModel {
  final int id;
  final String name;
  final String phone;
  final String addressLine1;
  final String? addressLine2;
  final String city;
  final String state;
  final String pincode;
  final bool isDefault;
  final String type; // HOME | WORK | OTHER
  final double? latitude;
  final double? longitude;

  const AddressModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.addressLine1,
    this.addressLine2,
    required this.city,
    required this.state,
    required this.pincode,
    required this.isDefault,
    required this.type,
    this.latitude,
    this.longitude,
  });

  factory AddressModel.fromJson(Map<String, dynamic> j) => AddressModel(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String,
        phone: j['phone'] as String,
        addressLine1: j['addressLine1'] as String,
        addressLine2: j['addressLine2'] as String?,
        city: j['city'] as String,
        state: j['state'] as String,
        pincode: j['pincode'] as String,
        isDefault: j['isDefault'] as bool? ?? false,
        type: j['type'] as String? ?? 'HOME',
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
      );

  /// Single-line summary for compact display.
  String get shortLine {
    final l2 = (addressLine2 != null && addressLine2!.isNotEmpty) ? ', $addressLine2' : '';
    return '$addressLine1$l2, $city, $state - $pincode';
  }
}
