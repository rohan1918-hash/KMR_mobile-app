// Screenshots of every main screen with realistic data, for design review.
// Run: flutter test test/ui_audit_test.dart --update-goldens --dart-define=AUDIT=true
// The pictures land in test/ui_audit/ (not committed).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/features/address/screens/address_form_screen.dart';
import 'package:kmr_marketplace/features/address/screens/address_list_screen.dart';
import 'package:kmr_marketplace/features/auth/screens/forgot_password_screen.dart';
import 'package:kmr_marketplace/features/legal/screens/help_contact_screen.dart';
import 'package:kmr_marketplace/features/legal/screens/legal_center_screen.dart';
import 'package:kmr_marketplace/features/onboarding/screens/onboarding_screen.dart';
import 'package:kmr_marketplace/features/profile/screens/profile_edit_screen.dart';
import 'package:kmr_marketplace/features/profile/screens/settings_screens.dart';
import 'package:kmr_marketplace/features/shop/models/shop_model.dart';
import 'package:kmr_marketplace/features/shop/screens/shop_screen.dart';
import 'package:kmr_marketplace/features/support/screens/support_center_screen.dart';
import 'package:kmr_marketplace/features/support/screens/support_chat_screen.dart';
import 'package:kmr_marketplace/features/auth/screens/login_screen.dart';
import 'package:kmr_marketplace/features/auth/screens/register_screen.dart';
import 'package:kmr_marketplace/features/cart/screens/cart_screen.dart';
import 'package:kmr_marketplace/features/checkout/screens/checkout_screen.dart';
import 'package:kmr_marketplace/features/food/screens/food_home_screen.dart';
import 'package:kmr_marketplace/features/food/screens/food_search_screen.dart';
import 'package:kmr_marketplace/features/food/screens/restaurant_screen.dart';
import 'package:kmr_marketplace/features/home/screens/categories_screen.dart';
import 'package:kmr_marketplace/features/home/screens/home_screen.dart';
import 'package:kmr_marketplace/features/notifications/screens/notifications_screen.dart';
import 'package:kmr_marketplace/features/orders/screens/order_detail_screen.dart';
import 'package:kmr_marketplace/features/orders/screens/orders_screen.dart';
import 'package:kmr_marketplace/features/product/screens/product_detail_screen.dart';
import 'package:kmr_marketplace/features/profile/screens/profile_screen.dart';
import 'package:kmr_marketplace/features/search/models/product_query.dart';
import 'package:kmr_marketplace/features/search/screens/search_results_screen.dart';
import 'package:kmr_marketplace/features/wishlist/screens/wishlist_screen.dart';

import 'support/fake_app.dart';

const audit = bool.fromEnvironment('AUDIT');

void main() {
  final screens = <String, Widget Function()>{
    'home': () => const HomeScreen(),
    'search_open': () => const SearchResultsScreen(initial: ProductQuery(), autofocus: false),
    'search_category': () => const SearchResultsScreen(initial: ProductQuery(categoryId: 1, title: 'Audio & Video')),
    'categories': () => const CategoriesScreen(),
    'product': () => const ProductDetailScreen(productId: 70),
    'cart': () => const CartScreen(),
    'checkout': () => const CheckoutScreen(),
    'orders': () => const OrdersScreen(),
    'order_detail': () => const OrderDetailScreen(orderId: 501),
    'order_delivered': () => const OrderDetailScreen(orderId: 502),
    'profile': () => const ProfileScreen(),
    'wishlist': () => const WishlistScreen(),
    'notifications': () => const NotificationsScreen(),
    'addresses': () => const AddressListScreen(),
    'address_form': () => const AddressFormScreen(),
    'shop': () => const ShopScreen(
        shop: Shop(id: 5, name: 'Valley Rush Store', tagline: 'Valley Rush Official Store', city: 'Bandipora',
            rating: 4.6, totalSales: 1240, isOfficial: true)),
    'support_center': () => const SupportCenterScreen(),
    'support_chat': () => const SupportChatScreen(ticketId: 9, subject: 'Late delivery'),
    'legal_center': () => const LegalCenterScreen(),
    'help_contact': () => const HelpContactScreen(),
    'profile_edit': () => const ProfileEditScreen(),
    'settings': () => const SettingsScreen(),
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (t) async {
      await setUpApp(t);
      await t.pumpWidget(app(e.value()));
      await settle(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/${e.key}.png'));
    }, skip: !audit);
  }
  for (final (name, tap) in [('sheet_review', 'Rate this item'), ('sheet_delivery', 'Rate')]) {
    testWidgets(name, (t) async {
      await setUpApp(t);
      await t.pumpWidget(app(const OrderDetailScreen(orderId: 502)));
      await settle(t);
      await t.ensureVisible(find.text(tap));
      await t.tap(find.text(tap));
      await settle(t, rounds: 12);
      await t.tap(find.bySemanticsLabel('4 stars'));
      await settle(t, rounds: 4);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/$name.png'));
    }, skip: !audit);
  }
  // ── Food side ──
  for (final e in {
    'food_home': () => const HomeScreen(),
    'food_restaurant': () => const RestaurantScreen(restaurantId: 1),
    'food_search': () => const FoodSearchScreen(),
    'food_home_body': () => const FoodHomeScreen(),
  }.entries) {
    testWidgets(e.key, (t) async {
      await setUpApp(t, food: true);
      await t.pumpWidget(app(e.value()));
      await settle(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/${e.key}.png'));
    }, skip: !audit);
  }
  testWidgets('food_restaurant_menu', (t) async {
    await setUpApp(t, food: true);
    await t.pumpWidget(app(const RestaurantScreen(restaurantId: 1)));
    await settle(t);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await settle(t, rounds: 6);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/food_restaurant_menu.png'));
  }, skip: !audit);
  testWidgets('food_home_scrolled', (t) async {
    await setUpApp(t, food: true);
    await t.pumpWidget(app(const FoodHomeScreen()));
    await settle(t);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await settle(t, rounds: 6);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/food_home_scrolled.png'));
  }, skip: !audit);
  for (final sheet in ['Filters', 'Relevance']) {
    testWidgets('sheet_$sheet', (t) async {
      await setUpApp(t);
      await t.pumpWidget(app(const SearchResultsScreen(initial: ProductQuery(categoryId: 1, title: 'Audio & Video'))));
      await settle(t);
      await t.tap(find.text(sheet));
      await settle(t, rounds: 10);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/sheet_$sheet.png'));
    }, skip: !audit);
  }
  for (final e in {
    'login': () => const LoginScreen(),
    'register': () => const RegisterScreen(),
    'forgot_password': () => const ForgotPasswordScreen(),
    'onboarding': () => const OnboardingScreen(),
  }.entries) {
    testWidgets(e.key, (t) async {
      await setUpApp(t, signedIn: false);
      await t.pumpWidget(app(e.value()));
      await settle(t);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ui_audit/${e.key}.png'));
    }, skip: !audit);
  }
}
