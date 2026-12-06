// Prices change while the app is open (a seller edits a price, the admin changes
// the platform fee). The tabs stay alive all session, so switching tabs or coming
// back to the app reloads them: a product card never shows an older price than
// the cart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/catalog_refresh.dart';
import 'package:kmr_marketplace/features/home/screens/home_screen.dart';

import 'support/fake_app.dart';

Map<String, dynamic> _homeWithPrice(double price) {
  // No image URLs: the image cache needs a database the test runner doesn't have.
  final raw = File('test/fixtures/home.json').readAsStringSync().replaceAll(RegExp(r'"https://[^"]+"'), '""');
  final home = jsonDecode(raw) as Map<String, dynamic>;
  void walk(Object? o) {
    if (o is Map) {
      if (o['name'] == 'Google Chromecast HD') o['sellingPrice'] = price;
      o.values.forEach(walk);
    } else if (o is List) {
      o.forEach(walk);
    }
  }
  walk(home);
  return home;
}

void main() {
  testWidgets('switching tabs shows the new price once the old one is stale', (t) async {
    final overrides = <String, Object?>{'/api/home': _homeWithPrice(5099)};
    final server = await setUpApp(t, overrides: overrides);
    await t.pumpWidget(app(const HomeScreen()));
    await settle(t);
    expect(find.textContaining('5,099'), findsWidgets);

    overrides['/api/home'] = _homeWithPrice(5499);       // admin raised the platform fee
    final before = server.log.where((l) => l == 'GET /api/home').length;

    // Within 30 seconds a tab switch doesn't reload.
    await t.tap(find.text('Categories'));
    await settle(t, rounds: 6);
    await t.tap(find.text('Home'));
    await settle(t, rounds: 6);
    expect(server.log.where((l) => l == 'GET /api/home').length, before);

    debugExpireCatalog();
    await t.tap(find.text('Categories'));
    await settle(t);
    await t.tap(find.text('Home'));
    await settle(t);
    expect(server.log.where((l) => l == 'GET /api/home').length, before + 1);
    expect(find.textContaining('5,499'), findsWidgets);
    expect(find.textContaining('5,099'), findsNothing);
  });

  testWidgets('coming back to the app reloads prices', (t) async {
    final overrides = <String, Object?>{'/api/home': _homeWithPrice(5099)};
    final server = await setUpApp(t, overrides: overrides);
    await t.pumpWidget(app(const HomeScreen()));
    await settle(t);
    overrides['/api/home'] = _homeWithPrice(5499);
    final before = server.log.where((l) => l == 'GET /api/home').length;

    debugExpireCatalog();
    final container = ProviderScope.containerOf(t.element(find.byType(HomeScreen)));
    container.read(catalogEpochProvider.notifier).state++;   // what coming back to the app does
    await settle(t);
    expect(server.log.where((l) => l == 'GET /api/home').length, before + 1);
    expect(find.textContaining('5,499'), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
