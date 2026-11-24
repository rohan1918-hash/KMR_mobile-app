// The real Home screen, signed in, with a saved Bandipora delivery address and a
// recorded copy of the server's home feed, must draw without errors. (1.0.2 went
// blank for every signed-in customer with an address: a list-type crash.)
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/network/api_client.dart';
import 'package:kmr_marketplace/core/theme/brand.dart';
import 'package:kmr_marketplace/features/home/screens/home_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const fx = 'test/fixtures';

class _Fake implements HttpClientAdapter {
  final log = <String>[];
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    log.add('${o.method} ${o.path}');
    Object? data;
    final p = o.path;
    if (p == '/api/home') {
      // No image URLs: the image cache needs a database the test runner doesn't have.
      data = jsonDecode(File('$fx/home.json').readAsStringSync().replaceAll(RegExp(r'"https://[^"]+"'), 'null'));
    } else if (p == '/api/public/app-config') {
      data = jsonDecode(File('$fx/app_config.json').readAsStringSync());
    } else if (p == '/api/addresses') {
      data = [
        {'id': 20, 'name': 'Test', 'phone': '9999999999', 'addressLine1': 'Main Market', 'city': 'Bandipore',
         'state': 'Jammu and Kashmir', 'pincode': '193502', 'isDefault': true, 'latitude': 34.425, 'longitude': 74.631}
      ];
    } else if (p.startsWith('/api/cart')) {
      data = {'items': [], 'totalItems': 0, 'subtotal': 0, 'deliverable': true};
    } else {
      data = p.contains('count') ? {'count': 0} : [];
    }
    return ResponseBody.fromString(jsonEncode(data), 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.view(File(f).readAsBytesSync().buffer)));
  }
  await l.load();
}

void main() {
  testWidgets('home, signed in, Bandipora address', (t) async {
    await t.runAsync(() async {
      await _font('Poppins', [
        for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Poppins-$w.ttf'
      ].where((f) => File(f).existsSync()).toList());
    });
    SharedPreferences.setMockInitialValues({
      'app_installed_v1': true, 'user_name': 'Test', 'user_email': 'test@rushvalley.com', 'user_role': 'CUSTOMER',
      'auth_refreshed_at': DateTime.now().toUtc().toIso8601String(),
    });
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'x'});
    PackageInfo.setMockInitialValues(
        appName: 'Valley Rush', packageName: 'com.valleyrush.customer', version: '1.0.2', buildNumber: '5', buildSignature: '');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
    final fake = _Fake();
    ApiClient.dio.httpClientAdapter = fake;

    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);

    await t.pumpWidget(ProviderScope(
      child: MaterialApp(debugShowCheckedModeBanner: false, theme: Brand.theme(), home: const HomeScreen()),
    ));
    for (var i = 0; i < 30; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    expect(fake.log, contains('GET /api/home'));
    expect(find.text('Shop by category'), findsOneWidget);
    expect(find.text('Trending now'), findsOneWidget);
  });
}
