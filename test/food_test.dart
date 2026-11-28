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
}
