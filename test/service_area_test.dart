import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/app_config/app_config.dart';

void main() {
  // Same area and points as the server's ServiceAreaTest.
  final area = ServiceArea.fromJson({
    'enabled': true, 'name': 'Bandipora', 'centerLabel': 'Bandipora Main Market',
    'centerLat': 34.42008, 'centerLng': 74.638792, 'radiusKm': 20, 'pincode': '193502',
    'pincodes': <String>[], 'description': 'within 20 km of Bandipora Main Market (PIN 193502)',
  })!;
  const kmPerDeg = 2 * 3.141592653589793 * 6371.0 / 360;

  test('real places', () {
    expect(area.problem(34.42008, 74.638792), isNull);
    expect(area.problem(34.278363, 74.673729), isNull, reason: 'Sumbal road');
    expect(area.problem(34.0837, 74.7973), contains('within 20 km of Bandipora Main Market'), reason: 'Srinagar');
  });

  test('edge of the circle', () {
    expect(area.problem(34.42008 + 19.95 / kmPerDeg, 74.638792), isNull);
    expect(area.problem(34.42008 + 20.03 / kmPerDeg, 74.638792), isNotNull);
  });

  test('optional PIN list', () {
    final pins = ServiceArea.fromJson({
      'centerLat': 34.42008, 'centerLng': 74.638792, 'radiusKm': 20, 'pincodes': ['193502'],
    })!;
    expect(pins.problem(34.42008, 74.638792, pincode: '193502'), isNull);
    expect(pins.problem(34.42008, 74.638792, pincode: '193201'), contains('193502'));
  });
}
