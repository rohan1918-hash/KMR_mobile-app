// The cart with two restaurants and a shop: each restaurant is its own order,
// packing, GST, size badges, and kitchen notes show in the bill.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kmr_marketplace/features/cart/screens/cart_screen.dart';
import 'package:kmr_marketplace/features/food/screens/restaurant_screen.dart';

import 'support/fake_app.dart';

Map<String, dynamic> _item(
  int id,
  String name,
  int shopId,
  String shop,
  num price,
  int qty, {
  int? variantId,
  String? variantName,
  String? note,
}) =>
    {
      'cartItemId': id,
      'shopProductId': 900 + id,
      'productId': 500 + id,
      'productName': name,
      'productImageUrl': null,
      'brandName': null,
      'shopId': shopId,
      'shopName': shop,
      'shopOpen': true,
      'mrp': price,
      'sellingPrice': price,
      'discountPercent': 0,
      'quantity': qty,
      'maxQuantity': 10,
      'deliveryDays': 0,
      'itemTotal': price * qty,
      'variantId': variantId,
      'variantName': variantName,
      'note': note,
    };

final _cart = {
  'items': [
    _item(1, 'Masala Chicken (Half)', 36, 'Zeromiles', 420, 1, variantId: 71, variantName: 'Half', note: 'less spicy'),
    _item(2, 'Butter Naan', 36, 'Zeromiles', 40, 2),
    _item(3, 'Rista (2 pcs)', 7, 'Ahdoos Kitchen', 280, 1),
    _item(4, 'Dettol Handwash 200ml', 5, 'Valley Rush Store', 62, 1),
  ],
  'deliveries': [
    {
      'shopId': 36,
      'shopName': 'Zeromiles',
      'open': true,
      'itemsTotal': 500,
      'deliveryCharge': 30,
      'distanceKm': 1.2,
      'prepMinutes': 25,
      'restaurant': true,
      'packing': 30,
      'foodGst': 26.5,
    },
    {
      'shopId': 7,
      'shopName': 'Ahdoos Kitchen',
      'open': true,
      'itemsTotal': 280,
      'deliveryCharge': 25,
      'distanceKm': 0.9,
      'prepMinutes': 20,
      'restaurant': true,
      'packing': 0,
      'foodGst': 0,
    },
    {
      'shopId': 5,
      'shopName': 'Valley Rush Store',
      'open': true,
      'itemsTotal': 62,
      'deliveryCharge': 20,
      'distanceKm': 0.8,
      'prepMinutes': 15,
      'restaurant': false,
      'packing': 0,
      'foodGst': 0,
    },
  ],
  'totalItems': 4,
  'subtotal': 842,
  'productFee': 842,
  'gst': 0,
  'totalSavings': 0,
  'deliveryCharge': 75,
  'totalAmount': 973.5,
  'deliverable': true,
  'packingCharges': 30,
  'foodGst': 26.5,
  'groups': [
    {'key': 'R36', 'name': 'Zeromiles', 'shopIds': [36], 'restaurant': true, 'itemCount': 3, 'itemsTotal': 500},
    {'key': 'R7', 'name': 'Ahdoos Kitchen', 'shopIds': [7], 'restaurant': true, 'itemCount': 1, 'itemsTotal': 280},
    {'key': 'SHOPS', 'name': 'Valley Rush Store', 'shopIds': [5], 'restaurant': false, 'itemCount': 1, 'itemsTotal': 62},
  ],
};

void main() {
  testWidgets('View cart opens above a restaurant pushed from home', (t) async {
    await setUpApp(t, food: true, overrides: {'/api/cart': _cart});
    final router = GoRouter(initialLocation: '/home', routes: [
      GoRoute(
        path: '/home',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const RestaurantScreen(restaurantId: 36),
            )),
            child: const Text('Open restaurant'),
          ),
        ),
      ),
      GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(ProviderScope(child: MaterialApp.router(routerConfig: router)));
    await t.tap(find.text('Open restaurant'));
    await settle(t);
    expect(find.text('View cart'), findsOneWidget);

    await t.tap(find.text('View cart'));
    await settle(t);
    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.byType(RestaurantScreen), findsNothing);
    expect(find.text('Masala Chicken (Half)'), findsOneWidget);
    expect(find.text('Size: Half'), findsOneWidget);

    await t.pageBack();
    await settle(t);
    expect(find.byType(RestaurantScreen), findsOneWidget);
  });

  testWidgets('one restaurant at a time, with its packing, GST and the notes', (t) async {
    await setUpApp(t, overrides: {'/api/cart': _cart});
    await t.pumpWidget(app(const CartScreen()));
    await settle(t);
    expect(find.text('ORDER FROM'), findsOneWidget);
    expect(find.text('Masala Chicken (Half)'), findsOneWidget);
    expect(find.text('Size: Half'), findsOneWidget);
    expect(find.text('Rista (2 pcs)'), findsNothing, reason: 'another restaurant is another order');
    expect(find.text('Note: less spicy'), findsNothing);
    expect(find.text('less spicy'), findsOneWidget);
    expect(find.text('Packaging charges'), findsOneWidget);
    expect(find.text('GST'), findsOneWidget);
    expect(t.getTopLeft(find.text('GST')).dy, lessThan(t.getTopLeft(find.text('Packaging charges')).dy), reason: 'GST, then packaging');
    expect(t.getTopLeft(find.text('Packaging charges')).dy, lessThan(t.getTopLeft(find.text('Delivery fee')).dy),
        reason: 'then delivery');
    expect(find.textContaining('Order from Zeromiles · ₹587'), findsOneWidget, reason: '500 + 30 delivery + 30 packing + 26.5 GST');

    await t.tap(find.textContaining('Ahdoos Kitchen ·'));
    await settle(t);
    expect(find.text('Rista (2 pcs)'), findsOneWidget);
    expect(find.text('Masala Chicken (Half)'), findsNothing);
    expect(find.text('Packaging charges'), findsNothing);
    expect(find.textContaining('Order from Ahdoos Kitchen · ₹305'), findsOneWidget);

    await t.ensureVisible(find.textContaining('Valley Rush Store ·'));
    await t.pump();
    await t.tap(find.textContaining('Valley Rush Store ·'));
    await settle(t);
    expect(find.text('Dettol Handwash 200ml'), findsOneWidget);
    expect(find.textContaining('Add a note for the restaurant'), findsNothing, reason: 'notes are for restaurants');
  });

  testWidgets('a note for the restaurant is saved with the item', (t) async {
    final server = await setUpApp(t, overrides: {'/api/cart': _cart, '/api/cart/2/note': _cart});
    await t.pumpWidget(app(const CartScreen()));
    await settle(t);
    final noteBtn = find.textContaining('Add a note for the restaurant').first;
    await t.ensureVisible(noteBtn);
    await t.pump();
    await t.tap(noteBtn);
    await settle(t, rounds: 4);
    await t.enterText(find.byType(TextField).last, 'extra butter');
    await t.tap(find.text('Save'));
    await settle(t, rounds: 4);
    expect(server.sent['PUT /api/cart/2/note'], {'note': 'extra butter'});
  });
}
