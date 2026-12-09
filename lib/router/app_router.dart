import 'package:go_router/go_router.dart';
import '../features/address/area_gate.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/otp_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/home/screens/analytics_screen.dart';
import '../features/product/screens/product_detail_screen.dart';
import '../features/cart/screens/cart_screen.dart';
import '../features/checkout/screens/payment_methods_screen.dart';
import '../features/search/models/product_query.dart';
import '../features/search/screens/search_results_screen.dart';
import '../features/suite/screens/valley_suite_screens.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/otp',
      builder: (context, state) {
        final regData = (state.extra as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v.toString()));
        return OtpScreen(regData: regData ?? {});
      },
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/analytics',
      builder: (context, state) => const AnalyticsScreen(),
    ),
    GoRoute(
      path: '/product/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
        return AreaGate(child: ProductDetailScreen(productId: id));
      },
    ),
    GoRoute(
      path: '/cart',
      builder: (context, state) => const AreaGate(child: CartScreen()),
    ),
    GoRoute(
      path: '/search',
      builder: (context, state) {
        // extra: a ProductQuery (category/department scope) or null (open search).
        final q = state.extra as ProductQuery?;
        return AreaGate(
          child: SearchResultsScreen(
            initial: q ?? const ProductQuery(),
            autofocus: q == null,
          ),
        );
      },
    ),
    GoRoute(
      path: '/payment-methods',
      builder: (context, state) => const PaymentMethodsScreen(),
    ),
    GoRoute(
      path: '/rush-rewards',
      builder: (context, state) => ValleySuiteComingSoonScreen.rewards(),
    ),
    GoRoute(
      path: '/rush-club',
      builder: (context, state) => ValleySuiteComingSoonScreen.club(),
    ),
    GoRoute(
      path: '/daily-rush',
      builder: (context, state) => ValleySuiteComingSoonScreen.daily(),
    ),
    GoRoute(
      path: '/valley-ai',
      builder: (context, state) => ValleySuiteComingSoonScreen.assistant(),
    ),
  ],
);
