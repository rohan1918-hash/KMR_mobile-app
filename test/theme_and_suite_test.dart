import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/app_config/app_config.dart';
import 'package:kmr_marketplace/core/theme/brand.dart';
import 'package:kmr_marketplace/core/theme/theme_provider.dart';
import 'package:kmr_marketplace/features/checkout/screens/payment_methods_screen.dart';
import 'package:kmr_marketplace/features/suite/screens/valley_suite_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Brand provides Obsidian & Golden Saffron light and dark themes with VrColors', () {
    final light = Brand.lightTheme();
    final dark = Brand.darkTheme();

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);

    final lightVr = light.extension<VrColors>();
    final darkVr = dark.extension<VrColors>();
    expect(lightVr, isNotNull);
    expect(darkVr, isNotNull);
    expect(lightVr!.isDark, isFalse);
    expect(darkVr!.isDark, isTrue);
    expect(lightVr.accent, Brand.saffron);
    expect(darkVr.accent, Brand.saffronBright);
    expect(dark.scaffoldBackgroundColor, darkVr.page);
  });

  test('ThemeModeNotifier restores and persists theme preference', () async {
    SharedPreferences.setMockInitialValues({'vr_theme_mode': 'dark'});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Trigger build and allow async SharedPreferences restore to complete.
    container.read(themeModeProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(themeModeProvider), ThemeMode.dark);

    await container.read(themeModeProvider.notifier).setMode(ThemeMode.light);
    expect(container.read(themeModeProvider), ThemeMode.light);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('vr_theme_mode'), 'light');
  });

  testWidgets('PaymentMethodsScreen shows live COD and online checkout status', (tester) async {
    const cfg = AppConfig(
      minVersion: '1.0.0',
      latestVersion: '1.0.7',
      androidUrl: '',
      iosUrl: '',
      maintenance: false,
      maintenanceMessage: '',
      codEnabled: true,
      codMaxAmount: 5000,
      onlinePaymentsEnabled: true,
      paymentGateway: 'CASHFREE',
      paymentEnvironment: 'SANDBOX',
      currentVersion: '1.0.7',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appConfigProvider.overrideWith((_) async => cfg)],
        child: MaterialApp(
          theme: Brand.lightTheme(),
          darkTheme: Brand.darkTheme(),
          themeMode: ThemeMode.dark,
          home: const PaymentMethodsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment Methods'), findsOneWidget);
    expect(find.text('Cash on Delivery (COD)'), findsOneWidget);
    expect(find.textContaining('Cashfree Secure'), findsOneWidget);
    expect(find.text('Available'), findsNWidgets(2));
  });

  testWidgets('PaymentMethodsScreen shows honest fallback when config is unavailable', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appConfigProvider.overrideWith((_) async => null)],
        child: MaterialApp(
          theme: Brand.lightTheme(),
          home: const PaymentMethodsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live payment configuration could not be loaded right now.'), findsOneWidget);
    expect(find.text('Retry loading options'), findsOneWidget);
  });

  testWidgets('Valley Suite coming soon screens render cleanly without fake balances', (tester) async {
    final screens = <Widget>[
      ValleySuiteComingSoonScreen.rewards(),
      ValleySuiteComingSoonScreen.club(),
      ValleySuiteComingSoonScreen.daily(),
      ValleySuiteComingSoonScreen.assistant(),
    ];
    const titles = ['Rush Rewards', 'Rush Club', 'Daily Rush', 'Valley AI Assistant'];

    for (var i = 0; i < screens.length; i++) {
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.lightTheme(),
          darkTheme: Brand.darkTheme(),
          themeMode: ThemeMode.dark,
          home: screens[i],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(titles[i]), findsOneWidget);
      expect(find.text('COMING SOON'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Continue shopping'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Continue shopping'), findsOneWidget);
    }
  });
}
