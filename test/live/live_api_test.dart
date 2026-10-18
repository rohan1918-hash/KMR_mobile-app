// Runs the app's own providers and models against a live server.
// Skipped unless LIVE_API is set:
//   LIVE_API=1 E2E_CUSTOMER_EMAIL=… E2E_CUSTOMER_PASSWORD=… flutter test test/live
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kmr_marketplace/core/storage/token_storage.dart';
import 'package:kmr_marketplace/features/address/providers/address_provider.dart';
import 'package:kmr_marketplace/features/auth/providers/auth_provider.dart';
import 'package:kmr_marketplace/features/auth/providers/home_provider.dart';
import 'package:kmr_marketplace/features/cart/providers/cart_provider.dart';
import 'package:kmr_marketplace/features/legal/legal_api.dart';
import 'package:kmr_marketplace/features/notifications/screens/notifications_screen.dart';
import 'package:kmr_marketplace/features/orders/providers/orders_provider.dart';
import 'package:kmr_marketplace/features/product/providers/product_provider.dart';
import 'package:kmr_marketplace/features/profile/providers/profile_provider.dart';
import 'package:kmr_marketplace/features/shop/providers/shop_provider.dart';
import 'package:kmr_marketplace/features/wishlist/providers/wishlist_provider.dart';

void main() {
  final env = Platform.environment;
  final skip = env['LIVE_API'] == null ? 'set LIVE_API=1 to run against the server' : null;
  late ProviderContainer c;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    c = ProviderContainer();
  });

  Future<void> check(String name, Future<Object?> Function() load) async {
    try {
      final v = await load();
      // ignore: avoid_print
      print('OK   $name');
      expect(v, isNotNull);
    } catch (e, st) {
      // ignore: avoid_print
      print('FAIL $name: ${e.runtimeType}: $e\n${st.toString().split('\n').take(6).join('\n')}');
      rethrow;
    }
  }

  test('guest home', () => check('home (guest)', () => c.read(homeProvider.future)), skip: skip);

  test('login', () async {
    await c.read(authProvider.future);
    await c.read(authProvider.notifier).login(env['E2E_CUSTOMER_EMAIL']!, env['E2E_CUSTOMER_PASSWORD']!);
    expect(await TokenStorage.getToken(), isNotNull);
    expect(c.read(authProvider).value, isNotNull);
  }, skip: skip);

  test('signed-in screens load', () async {
    c.invalidate(homeProvider);
    await check('home', () => c.read(homeProvider.future));
    await check('profile', () => c.read(profileProvider.future));
    await check('cart', () => c.read(cartProvider.future));
    await check('orders', () => c.read(ordersProvider.future));
    final orders = await c.read(ordersProvider.future);
    if (orders.isNotEmpty) await check('order detail', () => c.read(orderDetailProvider(orders.first.id).future));
    await check('addresses', () => c.read(addressProvider.future));
    await check('wishlist', () => c.read(wishlistProvider.future));
    await check('unread', () => c.read(unreadCountProvider.future));
    await check('notifications', () => c.read(notificationsProvider.future));
    await check('shops', () => c.read(shopsProvider.future));
    await check('legal', () => c.read(legalListProvider.future));
    await check('company', () => c.read(companyProvider.future));
    final home = await c.read(homeProvider.future);
    final p = [...home.dealsOfTheDay, ...home.recentlyViewed];
    if (p.isNotEmpty) await check('product detail', () => c.read(productDetailProvider(p.first.id).future));
  }, skip: skip, timeout: const Timeout(Duration(minutes: 3)));
}
