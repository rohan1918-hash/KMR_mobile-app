// The cart with two restaurants and a shop: each restaurant is its own order,
// packing, GST, size badges, and kitchen notes show in the bill.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kmr_marketplace/features/cart/screens/cart_screen.dart';
import 'package:kmr_marketplace/features/checkout/screens/checkout_screen.dart';
import 'package:kmr_marketplace/features/food/screens/restaurant_screen.dart';
import 'package:kmr_marketplace/features/product/screens/product_detail_screen.dart';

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

  testWidgets('cart discount section applies seller coupon, updates totals, and remembers it into checkout', (t) async {
    final server = await setUpApp(t, overrides: {
      '/api/cart': _cart,
      '/api/coupons': [
        {
          'code': 'ZEROMILES75',
          'description': 'Flat ₹75 off from Zeromiles',
          'type': 'FLAT',
          'value': 75,
          'minCartValue': 300,
          'shopId': 36,
          'shopName': 'Zeromiles',
        },
      ],
      '/api/coupons/apply': {'valid': true, 'code': 'ZEROMILES75', 'discount': 75, 'message': 'Coupon applied'},
    });
    await t.pumpWidget(app(const CartScreen()));
    await settle(t);

    final discountHeading = find.text('Discounts & Coupons');
    await t.scrollUntilVisible(discountHeading, 250, scrollable: find.byType(Scrollable).first);
    await t.pump();
    expect(discountHeading, findsOneWidget);

    final quickChip = find.text('ZEROMILES75 · ₹75 OFF');
    await t.scrollUntilVisible(quickChip, 150, scrollable: find.byType(Scrollable).first);
    await t.tap(quickChip);
    await settle(t, rounds: 6);

    expect(server.sent['POST /api/coupons/apply'], {'code': 'ZEROMILES75', 'cartTotal': 500.0});
    expect(find.text("'ZEROMILES75' applied"), findsOneWidget);
    expect(find.text('Coupon (ZEROMILES75)'), findsNWidgets(2)); // in Discounts card and Price details
    expect(find.textContaining('Order from Zeromiles · ₹512'), findsOneWidget, reason: '587 - 75 coupon discount');

    // Open Checkout: the applied coupon stays remembered & applied automatically.
    await t.tap(find.textContaining('Order from Zeromiles · ₹512'));
    await settle(t, rounds: 6);
    expect(find.byType(CheckoutScreen), findsOneWidget);
    final checkoutScrollable = find.descendant(of: find.byType(CheckoutScreen), matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.text('Promo code ZEROMILES75'), 250, scrollable: checkoutScrollable);
    expect(find.text('Promo code ZEROMILES75'), findsOneWidget);
  });

  testWidgets('remembered coupon persists across app launch and is sent on checkout placeOrder', (t) async {
    final server = await setUpApp(t, overrides: {
      '/api/cart': _cart,
      '/api/coupons/apply': {'valid': true, 'code': 'SELLER50', 'discount': 50, 'message': 'Applied'},
      '/api/orders': {
        'checkoutRef': 'CHK1',
        'orderId': 901,
        'orderNumber': 'VR901',
        'paymentMethod': 'COD',
        'paymentStatus': 'PENDING',
        'amountPayable': 537,
        'orders': [],
      },
    });
    await t.runAsync(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('remembered_coupon_code', 'SELLER50');
    });
    await t.pumpWidget(app(const CartScreen()));
    await settle(t, rounds: 8);

    expect(server.sent['POST /api/coupons/apply'], {'code': 'SELLER50', 'cartTotal': 500.0});
    expect(find.textContaining('Order from Zeromiles · ₹537'), findsOneWidget, reason: '587 - 50 coupon discount');

    await t.tap(find.textContaining('Order from Zeromiles · ₹537'));
    await settle(t);
    await t.tap(find.text('Place order'));
    await settle(t);
    expect((server.sent['POST /api/orders'] as Map?)?['couponCode'], 'SELLER50');
  });

  testWidgets('multi-seller coupon preview sends multiple codes and displays per-seller breakdown', (t) async {
    final server = await setUpApp(t, overrides: {
      '/api/cart': {
        'items': [
          _item(10, 'Red Label Tea', 10, 'Red Label Store', 500, 1),
          _item(11, 'Artisan Loaf', 20, 'Kashmir Bakery', 300, 1),
        ],
        'deliveries': [
          {'shopId': 10, 'shopName': 'Red Label Store', 'open': true, 'itemsTotal': 500, 'deliveryCharge': 20, 'prepMinutes': 15, 'restaurant': false},
          {'shopId': 20, 'shopName': 'Kashmir Bakery', 'open': true, 'itemsTotal': 300, 'deliveryCharge': 20, 'prepMinutes': 15, 'restaurant': false},
        ],
        'totalItems': 2,
        'subtotal': 800,
        'productFee': 800,
        'gst': 0,
        'totalSavings': 0,
        'deliveryCharge': 40,
        'totalAmount': 840,
        'deliverable': true,
      },
      '/api/coupons': [
        {'code': 'RED20', 'description': '20% off Red Label Store', 'type': 'PERCENT', 'value': 20, 'minCartValue': 299, 'maxDiscount': 100, 'shopId': 10, 'shopName': 'Red Label Store'},
        {'code': 'BAKE50', 'description': 'Flat ₹50 off Bakery', 'type': 'FLAT', 'value': 50, 'minCartValue': 200, 'shopId': 20, 'shopName': 'Kashmir Bakery'},
      ],
      '/api/coupons/apply': {
        'valid': true,
        'code': 'RED20, BAKE50',
        'discount': 150,
        'message': 'Saved ₹150 across 2 seller coupons',
        'applied': [
          {'code': 'RED20', 'shopId': 10, 'shopName': 'Red Label Store', 'eligibleAmount': 500, 'discount': 100, 'freeDelivery': false, 'message': 'Saved ₹100'},
          {'code': 'BAKE50', 'shopId': 20, 'shopName': 'Kashmir Bakery', 'eligibleAmount': 300, 'discount': 50, 'freeDelivery': false, 'message': 'Saved ₹50'},
        ],
      },
    });
    await t.pumpWidget(app(const CartScreen()));
    await settle(t);

    final discountHeading = find.text('Discounts & Coupons');
    await t.scrollUntilVisible(discountHeading, 250, scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await settle(t);

    final chipA = find.text('RED20 · 20% OFF');
    await t.ensureVisible(chipA);
    await t.pump();
    await t.tap(chipA);
    await settle(t, rounds: 6);

    expect(find.text("'RED20' applied"), findsOneWidget);
    expect(find.text("'BAKE50' applied"), findsOneWidget);
    expect(find.textContaining('Proceed to checkout · ₹690'), findsOneWidget, reason: '840 - 150 total coupon discount');

    await t.tap(find.textContaining('Proceed to checkout · ₹690'));
    await settle(t);
    await t.tap(find.text('Place order'));
    await settle(t);
    expect((server.sent['POST /api/orders'] as Map?)?['couponCodes'], ['RED20', 'BAKE50']);
  });

  testWidgets('product detail does not show FREE delivery Tomorrow when no offer exists', (t) async {
    await setUpApp(t);
    await t.pumpWidget(app(const ProductDetailScreen(productId: 70)));
    await settle(t);

    expect(find.textContaining('FREE delivery'), findsNothing);
    expect(find.text('Delivery Tomorrow'), findsOneWidget);

    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 11));
    await settle(t, rounds: 3);
  });

  testWidgets('cart update failure preserves cart items and displays real delivery fee', (t) async {
    final server = await setUpApp(t, overrides: {'/api/cart': _cart, '/api/cart/2': null});
    await t.pumpWidget(app(const CartScreen()));
    await settle(t);

    expect(find.text('Masala Chicken (Half)'), findsOneWidget);
    expect(find.text('Butter Naan'), findsOneWidget);
    expect(find.textContaining('Delivery ₹30'), findsOneWidget);
    expect(find.text('FREE'), findsNothing);

    final addNaan = find.byIcon(Icons.add_rounded).at(1);
    await t.scrollUntilVisible(addNaan, 150, scrollable: find.byType(Scrollable).first);
    await t.pump();
    await t.tap(addNaan);
    await settle(t, rounds: 4);

    // Failed API call ran and cart items stay visible instead of crashing to ErrorView.
    expect(server.log, contains('PUT /api/cart/2'));
    expect(find.text('Butter Naan'), findsOneWidget);
    expect(find.text("Couldn't load your cart"), findsNothing);
  });
}
