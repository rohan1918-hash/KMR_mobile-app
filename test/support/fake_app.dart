// Test kit: a signed-in customer, a fake server answering from test/fixtures,
// the app's real fonts, and a pump loop that lets async loads finish.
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
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const fx = 'test/fixtures';

/// Image URLs are dropped: the image cache needs a database the test runner lacks.
Object? fixture(String name) =>
    jsonDecode(File('$fx/$name').readAsStringSync().replaceAll(RegExp(r'"https://[^"]+"'), '""'));

final _address = {
  'id': 20, 'name': 'Aamir Lone', 'phone': '9906123456', 'addressLine1': 'House 14, Near Old Jamia Masjid',
  'addressLine2': 'Main Market', 'city': 'Bandipora', 'state': 'Jammu and Kashmir', 'pincode': '193502',
  'isDefault': true, 'type': 'HOME', 'latitude': 34.425, 'longitude': 74.631,
};

Map<String, dynamic> _cartItem(int i, String name, double mrp, double price, int qty) => {
      'cartItemId': i, 'shopProductId': 100 + i, 'productId': 70 + i, 'productName': name,
      'productImageUrl': null, 'brandName': 'Dettol', 'shopId': 5, 'shopName': 'Valley Rush Store', 'shopOpen': true,
      'mrp': mrp, 'sellingPrice': price, 'discountPercent': ((mrp - price) / mrp * 100).round(), 'quantity': qty,
      'maxQuantity': 10, 'deliveryDays': 1, 'itemTotal': price * qty,
    };

final _cart = {
  'items': [
    _cartItem(1, 'Dettol Original Handwash 200ml', 70, 62, 2),
    _cartItem(2, 'boAt Rockerz 450 Bluetooth On-Ear Headphones with Mic', 3990, 1499, 1),
  ],
  'deliveries': [
    {'shopId': 5, 'shopName': 'Valley Rush Store', 'open': true, 'itemsTotal': 1623, 'deliveryCharge': 30, 'distanceKm': 0.8, 'prepMinutes': 15}
  ],
  'totalItems': 3, 'subtotal': 1623, 'productFee': 1623, 'gst': 0, 'totalSavings': 2507, 'deliveryCharge': 30,
  'totalAmount': 1653, 'deliverable': true,
};

final _orderDetail = {
  'id': 501, 'orderNumber': 'VR2611250501', 'status': 'OUT_FOR_DELIVERY', 'paymentMethod': 'COD', 'paymentStatus': 'PENDING',
  'subtotal': 1623, 'productFee': 1623, 'gst': 0, 'deliveryCharge': 30, 'discountAmount': 0, 'totalAmount': 1653,
  'shippingAddress': _address,
  'items': [
    {'productId': 71, 'name': 'Dettol Original Handwash 200ml', 'imageUrl': null, 'shopId': 5, 'shopName': 'Valley Rush Store', 'quantity': 2, 'price': 62, 'lineTotal': 124, 'status': 'PACKED'},
    {'productId': 72, 'name': 'boAt Rockerz 450 Bluetooth On-Ear Headphones', 'imageUrl': null, 'shopId': 5, 'shopName': 'Valley Rush Store', 'quantity': 1, 'price': 1499, 'lineTotal': 1499, 'status': 'PACKED'},
  ],
  'statusTimeline': ['PLACED', 'CONFIRMED', 'PACKED', 'OUT_FOR_DELIVERY'],
  'createdAt': '2026-11-25T10:12:00', 'estimatedDeliveryAt': '2026-11-25T11:00:00', 'deliveryAgentId': 3,
  'deliveryState': 'PICKED_UP', 'shop': {'id': 5, 'name': 'Valley Rush Store', 'phone': '9906000000', 'address': 'Main Market', 'city': 'Bandipora'},
  'canCancel': false, 'deliveryOtp': '4821', 'codMode': 'CASH',
};

/// A delivered order: one item rated 4★, one not yet; the delivery not rated yet.
final _deliveredOrder = {
  ..._orderDetail,
  'id': 502, 'orderNumber': 'VR2611250502', 'status': 'DELIVERED', 'paymentStatus': 'PAID',
  'deliveryState': 'DELIVERED', 'statusTimeline': ['PLACED', 'CONFIRMED', 'SHIPPED', 'OUT_FOR_DELIVERY', 'DELIVERED'],
  'items': [
    {'productId': 71, 'name': 'Dettol Original Handwash 200ml', 'imageUrl': null, 'shopId': 5, 'shopName': 'Valley Rush Store', 'quantity': 2, 'price': 62, 'lineTotal': 124, 'status': 'DELIVERED', 'myRating': null},
    {'productId': 72, 'name': 'boAt Rockerz 450 Bluetooth On-Ear Headphones', 'imageUrl': null, 'shopId': 5, 'shopName': 'Valley Rush Store', 'quantity': 1, 'price': 1499, 'lineTotal': 1499, 'status': 'DELIVERED', 'myRating': 4},
  ],
  'deliveryOtp': null, 'codMode': 'UPI',
  'deliveryPartnerName': 'Arjun Kumar', 'deliveryRating': null, 'canRateDelivery': true,
};

Map<String, dynamic> _orderSummary(int id, String status, double total, int items) => {
      'id': id, 'orderNumber': 'VR26112505$id', 'status': status, 'paymentMethod': 'COD',
      'paymentStatus': status == 'DELIVERED' ? 'PAID' : 'PENDING', 'totalAmount': total, 'itemCount': items,
      'firstItemImage': null, 'createdAt': '2026-11-2${id % 5}T10:12:00', 'shopName': 'Valley Rush Store',
    };

/// Answers every request from fixtures; [overrides] replace a path's answer.
class FakeServer implements HttpClientAdapter {
  final Map<String, Object?> overrides;
  final log = <String>[];
  /// Request bodies by "METHOD path", for checking what the app sent.
  final sent = <String, Object?>{};
  FakeServer([this.overrides = const {}]);

  Object? answer(String method, String p) {
    if (overrides.containsKey(p)) return overrides[p];
    if (p == '/api/home') return fixture('home.json');
    if (p == '/api/public/app-config') return fixture('app_config.json');
    if (p == '/api/addresses') return [_address];
    if (p.startsWith('/api/cart')) return _cart;
    if (p == '/api/categories/tree') return fixture('categories_tree.json');
    if (p == '/api/categories') return fixture('categories.json');
    if (p == '/api/products/facets') return fixture('facets.json');
    if (p == '/api/products') return fixture('products.json');
    if (RegExp(r'^/api/products/\d+$').hasMatch(p)) return fixture('product.json');
    if (p == '/api/shops') return fixture('shops.json');
    if (RegExp(r'^/api/shops/\d+/categories$').hasMatch(p)) return fixture('shop_categories.json');
    if (p == '/api/public/legal') return fixture('legal.json');
    if (p.startsWith('/api/public/legal/')) return fixture('legal_doc.json');
    if (p == '/api/public/company') return fixture('company.json');
    if (p == '/api/profile') {
      return {'id': 18, 'name': 'Aamir Lone', 'email': 'aamir@example.com', 'phone': '+919906123456', 'role': 'CUSTOMER'};
    }
    if (p == '/api/orders') {
      return [
        _orderSummary(501, 'OUT_FOR_DELIVERY', 1653, 3),
        _orderSummary(502, 'DELIVERED', 489, 1),
        _orderSummary(503, 'CANCELLED', 2199, 2),
      ];
    }
    if (p == '/api/orders/502') return _deliveredOrder;
    if (RegExp(r'^/api/orders/\d+$').hasMatch(p)) return _orderDetail;
    if (p.endsWith('/buy-again')) return {'added': 2, 'skipped': [], 'cart': _cart};
    if (p.endsWith('/reviews') && method == 'POST') {
      return {'id': 1, 'userName': 'Aamir Lone', 'rating': 4, 'verifiedPurchase': true, 'helpfulCount': 0, 'mine': true};
    }
    if (p.endsWith('/tracking')) {
      return {'status': 'OUT_FOR_DELIVERY', 'agentName': 'Arjun', 'agentPhone': '9906111111', 'lat': 34.43, 'lng': 74.64,
              'dropLat': 34.425, 'dropLng': 74.631, 'etaMinutes': 6, 'pickedUp': true};
    }
    if (p == '/api/notifications') {
      return {'rows': [
        {'id': 1, 'title': 'Out for delivery', 'body': 'Arjun is on the way with order VR2611250501.', 'type': 'ORDER', 'refId': 501, 'read': false, 'createdAt': '2026-11-25T10:40:00'},
        {'id': 2, 'title': 'Order delivered', 'body': 'Order VR2611250502 was delivered. Rate your items.', 'type': 'ORDER', 'refId': 502, 'read': true, 'createdAt': '2026-11-23T18:05:00'},
      ]};
    }
    if (p == '/api/notifications/unread-count') return {'unread': 1};
    if (p == '/api/wishlist') {
      return [
        {'productId': 71, 'name': 'Dettol Original Handwash 200ml', 'brand': 'Dettol', 'mrp': 70, 'sellingPrice': 62, 'discountPercent': 11, 'ratingAvg': 4.4, 'reviewCount': 32},
        {'productId': 72, 'name': 'boAt Rockerz 450 Bluetooth Headphones', 'brand': 'boAt', 'mrp': 3990, 'sellingPrice': 1499, 'discountPercent': 62, 'ratingAvg': 4.1, 'reviewCount': 210, 'inStock': false},
      ];
    }
    if (p == '/api/support') {
      return [
        {'ticketId': 9, 'orderId': 501, 'type': 'ISSUE', 'subject': 'Late delivery', 'status': 'OPEN', 'messages': []},
      ];
    }
    if (p.endsWith('/thread')) {
      return {'ticketId': 9, 'orderId': 501, 'type': 'ISSUE', 'subject': 'Late delivery', 'status': 'OPEN', 'messages': [
        {'id': 1, 'sender': 'USER', 'message': 'My order is late, where is it?', 'createdAt': '2026-11-25T10:50:00'},
        {'id': 2, 'sender': 'ADMIN', 'message': 'Sorry for the wait! Arjun is 5 minutes away.', 'createdAt': '2026-11-25T10:52:00'},
      ]};
    }
    if (p == '/api/coupons') return [];
    if (p.endsWith('/return')) return null;
    if (p.contains('count')) return {'count': 0};
    return method == 'GET' ? [] : {};
  }

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    log.add('${o.method} ${o.path}');
    sent['${o.method} ${o.path}'] = o.data;
    final data = answer(o.method, o.path);
    if (data == null) return ResponseBody.fromString('{"message":"Not found"}', 404, headers: _json);
    return ResponseBody.fromString(jsonEncode(data), 200, headers: _json);
  }

  static final _json = {Headers.contentTypeHeader: ['application/json']};

  @override
  void close({bool force = false}) {}
}

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    if (File(f).existsSync()) l.addFont(Future.value(ByteData.view(File(f).readAsBytesSync().buffer)));
  }
  await l.load();
}

bool _fontsLoaded = false;

/// Signed in as a customer with a Bandipora address, on a 1080 x 2340 phone.
Future<FakeServer> setUpApp(WidgetTester t, {bool signedIn = true, Map<String, Object?> overrides = const {}}) async {
  if (!_fontsLoaded) {
    await t.runAsync(() async {
      await _font('Poppins', [
        for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) 'assets/fonts/Poppins-$w.ttf'
      ]);
      const sdk = '/Volumes/Software/downloads/flutter/bin/cache/artifacts/material_fonts';
      await _font('MaterialIcons', ['$sdk/MaterialIcons-Regular.otf']);
      await _font('Roboto', ['$sdk/Roboto-Regular.ttf', '$sdk/Roboto-Medium.ttf', '$sdk/Roboto-Bold.ttf']);
    });
    _fontsLoaded = true;
  }
  SharedPreferences.setMockInitialValues({
    'app_installed_v1': true, 'onboarding_done': true,
    if (signedIn) ...{
      'user_name': 'Aamir Lone', 'user_email': 'aamir@example.com', 'user_role': 'CUSTOMER',
      'auth_refreshed_at': DateTime.now().toUtc().toIso8601String(),
    },
  });
  FlutterSecureStorage.setMockInitialValues(signedIn ? {'auth_token': 'x'} : {});
  PackageInfo.setMockInitialValues(
      appName: 'Valley Rush', packageName: 'com.valleyrush.customer', version: '1.0.3', buildNumber: '6', buildSignature: '');
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
  final server = FakeServer(overrides);
  ApiClient.dio.httpClientAdapter = server;
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.625;
  addTearDown(t.view.reset);
  return server;
}

Widget app(Widget home) => ProviderScope(
      child: MaterialApp(debugShowCheckedModeBanner: false, theme: Brand.theme(), home: home),
    );

/// Lets futures, timers and animations settle (real async for the fake server).
Future<void> settle(WidgetTester t, {int rounds = 25}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
    await t.pump(const Duration(milliseconds: 100));
  }
}
