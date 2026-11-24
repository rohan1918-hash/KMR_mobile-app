import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/app_config/app_config.dart';
import 'package:kmr_marketplace/features/address/area_gate.dart';

void main() {
  setUp(() {
    ServiceArea.current = ServiceArea.fromJson({
      'enabled': true, 'name': 'Bandipora', 'centerLabel': 'Bandipora Main Market',
      'centerLat': 34.42008, 'centerLng': 74.638792, 'radiusKm': 20, 'pincode': '193502',
      'pincodes': <String>[], 'description': 'within 20 km of Bandipora Main Market (PIN 193502)',
    });
  });

  Future<void> show(WidgetTester t, AreaAccess a) async {
    t.view.physicalSize = const Size(720, 1280); // small phone, 360 x 640 dp
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(child: MaterialApp(home: NotServiceableScreen(access: a))));
  }

  testWidgets('outside the area', (t) async {
    await show(t, const AreaAccess(AreaStatus.outside, distanceKm: 41.9, place: 'Srinagar, Jammu and Kashmir'));
    expect(find.text("Sorry, we're not here yet!"), findsOneWidget);
    expect(find.textContaining('within 20 km of Bandipora Main Market'), findsOneWidget);
    expect(find.textContaining('41.9 km away'), findsOneWidget);
    expect(find.text('Srinagar, Jammu and Kashmir'), findsOneWidget);
    expect(find.text('Change location'), findsOneWidget);
    expect(t.takeException(), isNull); // no overflow
  });

  testWidgets('location off', (t) async {
    await show(t, const AreaAccess(AreaStatus.noLocation));
    expect(find.text('Where should we deliver?'), findsOneWidget);
    expect(find.text('Allow location access'), findsOneWidget);
    expect(find.text('Enter a delivery address'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
