// The Food side: the Grocery | Food switch, the food home, a restaurant's menu
// (offers first, ADD to cart, veg only), food search, and the grocery Categories
// tab with groups and sub-categories.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/features/food/screens/food_home_screen.dart';
import 'package:kmr_marketplace/features/food/screens/food_search_screen.dart';
import 'package:kmr_marketplace/features/food/screens/restaurant_screen.dart';
import 'package:kmr_marketplace/features/home/screens/categories_screen.dart';
import 'package:kmr_marketplace/features/home/widgets/category_grid.dart';
import 'package:kmr_marketplace/features/home/screens/home_screen.dart';

import 'support/fake_app.dart';

void main() {
  testWidgets('the switch takes the app to Food and back to Grocery', (t) async {
    await setUpApp(t);
    await t.pumpWidget(app(const HomeScreen()));
    await settle(t);
    expect(find.text('Categories'), findsOneWidget);      // grocery bottom bar
    await t.tap(find.text('Food').first);
    await settle(t);
    expect(find.text('Hungry? Let\'s fix that.'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);          // food bottom bar
    expect(find.text('Categories'), findsNothing);
    expect(find.text('Ahdoos Kitchen'), findsWidgets);
    await t.tap(find.text('Grocery').first);
    await settle(t);
    expect(find.text('Categories'), findsOneWidget);
  });

  testWidgets('the food home shows cravings, deals and restaurants, open ones first', (t) async {
    await setUpApp(t, food: true);
    await t.pumpWidget(app(const FoodHomeScreen()));
    await settle(t);
    expect(find.text('What\'s on your mind?'), findsOneWidget);
    expect(find.text('Wazwan'), findsOneWidget);
    expect(find.text('Pizza & Burgers'), findsNothing);    // no dishes yet
    expect(find.text('Deals of the day'), findsOneWidget);
    expect(find.text('30% OFF'), findsWidgets);            // Rista: 400 → 280
    await t.scrollUntilVisible(find.text('Night Grill'), 400, scrollable: find.byType(Scrollable).first);
    expect(find.text('Closed now'), findsOneWidget);
  });

  testWidgets('Veg only asks the server for restaurants with veg dishes', (t) async {
    final server = await setUpApp(t, food: true);
    await t.pumpWidget(app(const FoodHomeScreen()));
    await settle(t);
    await t.scrollUntilVisible(find.text('Veg only'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Veg only'));
    await settle(t, rounds: 10);
    expect(server.queries['GET /api/food/restaurants']?['veg'], true);
    expect(find.text('Green Leaf Café'), findsOneWidget);
    expect(find.text('Clear all'), findsOneWidget);
  });

  testWidgets('a menu starts with its offers, and ADD puts the dish in the cart', (t) async {
    final server = await setUpApp(t, food: true);
    await t.pumpWidget(app(const RestaurantScreen(restaurantId: 1)));
    await settle(t);
    expect(find.text('Ahdoos Kitchen'), findsWidgets);
    expect(find.text('Up to 30% off'), findsOneWidget);
    expect(find.text('🔥 On offer'), findsNWidgets(2));   // the jump chip and the first section
    await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await settle(t, rounds: 4);
    expect(find.text('ADD'), findsWidgets);
    await t.tap(find.text('ADD').first);   // the first dish on offer: Rista
    await settle(t, rounds: 8);
    expect(server.log, contains('POST /api/cart/901'));
  });

  testWidgets('Veg only on a menu hides the non-veg dishes', (t) async {
    await setUpApp(t, food: true);
    await t.pumpWidget(app(const RestaurantScreen(restaurantId: 1)));
    await settle(t);
    await t.tap(find.byType(Switch));
    await settle(t, rounds: 4);
    await t.scrollUntilVisible(find.text('Paneer Tikka'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Chicken Dum Biryani'), findsNothing);
    expect(find.text('Rista (2 pcs)'), findsNothing);
  });

  testWidgets('food search finds dishes and restaurants', (t) async {
    final server = await setUpApp(t, food: true);
    await t.pumpWidget(app(const FoodSearchScreen()));
    await settle(t);
    expect(find.text('Craving something?'), findsOneWidget);
    await t.tap(find.text('Biryani & Rice'));
    await settle(t, rounds: 10);
    expect(server.queries['GET /api/food/search']?['q'], 'Biryani & Rice');
    expect(find.text('Chicken Dum Biryani'), findsOneWidget);
    expect(find.text('RESTAURANTS'), findsOneWidget);
  });

  testWidgets('Categories: groups on top, sub-categories on the left, "All" shows the whole group', (t) async {
    final server = await setUpApp(t);
    await t.pumpWidget(app(const CategoriesScreen()));
    await settle(t);
    expect(find.text('Grocery & Kitchen'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Fruits & Vegetables'), findsOneWidget);
    expect(server.queries['GET /api/products']?['departmentId'], 15);
    await t.tap(find.text('Snacks & Drinks'));
    await settle(t);
    expect(find.text('Biscuits & Cookies'), findsOneWidget);
    expect(server.queries['GET /api/products']?['departmentId'], 20);
    await t.tap(find.text('Biscuits & Cookies'));
    await settle(t);
    expect(server.queries['GET /api/products']?['categoryId'], 21);
  });

  testWidgets('Categories: Shops is first on the left, before "All"; it is also the last pill on top', (t) async {
    final server = await setUpApp(t);
    await t.pumpWidget(app(const CategoriesScreen()));
    await settle(t);
    final shops = find.descendant(of: find.byType(CategorySidebarItem), matching: find.text('Shops'));
    expect(shops, findsOneWidget);
    expect(t.getTopLeft(shops).dy, lessThan(t.getTopLeft(find.text('All')).dy), reason: 'Shops above All');
    expect(t.getTopLeft(find.text('All')).dy, lessThan(t.getTopLeft(find.text('Fruits & Vegetables')).dy));

    await t.tap(shops);
    await settle(t);
    expect(server.log, contains('GET /api/shops'));
    expect(find.text('Valley Rush Store'), findsOneWidget);
    expect(find.text('Fruits & Vegetables'), findsOneWidget, reason: 'the left bar stays');

    await t.tap(find.text('Fruits & Vegetables'));
    await settle(t);
    expect(find.text('Valley Rush Store'), findsNothing);
  });

  testWidgets('a dish with sizes asks which size, and that size goes in the cart', (t) async {
    final curry = {
      'listingId': 931, 'productId': 531, 'name': 'Masala Chicken', 'description': null, 'imageUrl': null,
      'foodType': 'NON_VEG', 'categoryId': 101, 'categoryName': 'Wazwan', 'mrp': 420, 'price': 420,
      'discountPercent': 7, 'available': true, 'restaurantId': 1, 'restaurantName': 'Ahdoos Kitchen', 'restaurantOpen': true,
      'sectionId': 5, 'highlight': false,
      'sizes': [
        {'id': 71, 'name': 'Half', 'mrp': 420, 'price': 420, 'discountPercent': 0, 'available': true},
        {'id': 72, 'name': 'Full', 'mrp': 700, 'price': 650, 'discountPercent': 7, 'available': true},
        {'id': 73, 'name': 'Family', 'mrp': 1200, 'price': 1200, 'discountPercent': 0, 'available': false},
      ],
    };
    final server = await setUpApp(t, food: true, overrides: {
      '/api/food/restaurants/1': {
        'restaurant': foodRestaurants.first,
        'sections': [
          {'title': 'Indian Main Course', 'emoji': null, 'offers': false, 'dishes': [curry]},
        ],
        'dishCount': 1,
      },
    });
    await t.pumpWidget(app(const RestaurantScreen(restaurantId: 1)));
    await settle(t);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await settle(t, rounds: 4);
    expect(find.textContaining('Half ₹420'), findsOneWidget);
    expect(find.text('UP TO 7% OFF'), findsOneWidget);
    await t.tap(find.text('ADD').first);
    await settle(t, rounds: 4);
    expect(find.text('Choose a size'), findsOneWidget);
    expect(find.text('Sold out'), findsOneWidget, reason: 'Family can\'t be picked');
    expect(server.log.where((l) => l.startsWith('POST /api/cart')), isEmpty, reason: 'nothing added before a size is picked');
    await t.tap(find.text('Full'));
    await settle(t, rounds: 8);
    expect(server.log, contains('POST /api/cart/931'));
    expect('${server.queries['POST /api/cart/931']?['variantId']}', '72');
  });

  testWidgets('Small / Medium / Large pills update dynamic pricing and add separate sizes', (t) async {
    final pizza = {
      'listingId': 941, 'productId': 541, 'name': 'Margherita Pizza', 'description': 'Fresh basil & mozzarella', 'imageUrl': null,
      'foodType': 'VEG', 'categoryId': 102, 'categoryName': 'Pizza', 'mrp': 199, 'price': 199,
      'discountPercent': 10, 'available': true, 'restaurantId': 1, 'restaurantName': 'Ahdoos Kitchen', 'restaurantOpen': true,
      'bestseller': true, 'prepMinutes': 22,
      'sizes': [
        {'id': 81, 'name': 'Small', 'mrp': 199, 'price': 199, 'discountPercent': 0, 'available': true},
        {'id': 82, 'name': 'Medium', 'mrp': 320, 'price': 289, 'discountPercent': 10, 'available': true},
        {'id': 83, 'name': 'Large', 'mrp': 440, 'price': 399, 'discountPercent': 9, 'available': true},
      ],
    };
    final server = await setUpApp(t, food: true, overrides: {
      '/api/food/restaurants/1': {
        'restaurant': foodRestaurants.first,
        'sections': [
          {'title': 'Pizzas', 'emoji': '🍕', 'offers': false, 'dishes': [pizza]},
        ],
        'dishCount': 1,
      },
    });
    await t.pumpWidget(app(const RestaurantScreen(restaurantId: 1)));
    await settle(t);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await settle(t, rounds: 4);

    // Initial state displays lowest available size pricing ("From ₹199") & Bestseller badge.
    expect(find.text('From ₹199'), findsOneWidget);
    expect(find.text('Bestseller'), findsOneWidget);
    expect(find.text('~22 min'), findsOneWidget);

    // Selecting Large dynamically updates displayed price to ₹399 and MRP to ₹440.
    await t.tap(find.text('Large ₹399'));
    await settle(t, rounds: 2);
    expect(find.text('₹399'), findsOneWidget);
    expect(find.text('₹440'), findsOneWidget);

    // Tapping ADD adds Large (variantId 83) directly without extra modal.
    await t.tap(find.text('ADD').first);
    await settle(t, rounds: 6);
    expect('${server.queries['POST /api/cart/941']?['variantId']}', '83');

    // Switching to Medium shows ADD again so a second size can be added independently.
    await t.tap(find.text('Medium ₹289'));
    await settle(t, rounds: 2);
    expect(find.text('₹289'), findsOneWidget);
    await t.tap(find.text('ADD').first);
    await settle(t, rounds: 6);
    expect('${server.queries['POST /api/cart/941']?['variantId']}', '82');
  });

  testWidgets('a restaurant card shows its dishes, not one big photo', (t) async {
    final withDishes = {
      ...foodRestaurants.first,
      'highlights': [
        {'listingId': 931, 'name': 'Masala Chicken', 'imageUrl': null, 'price': 420, 'foodType': 'NON_VEG', 'hasSizes': true},
        {'listingId': 932, 'name': 'Margherita Pizza', 'imageUrl': null, 'price': 250, 'foodType': 'VEG', 'hasSizes': false},
      ],
    };
    await setUpApp(t, food: true, overrides: {
      '/api/food/home': {...foodHome, 'restaurants': [withDishes, ...foodRestaurants.skip(1)]},
      '/api/food/restaurants': [withDishes, ...foodRestaurants.skip(1)],
    });
    await t.pumpWidget(app(const FoodHomeScreen()));
    await settle(t);
    await t.scrollUntilVisible(find.text('Masala Chicken'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Masala Chicken'), findsOneWidget);
    expect(find.text('from ₹420'), findsOneWidget);
    expect(find.text('Margherita Pizza'), findsOneWidget);
  });
}
