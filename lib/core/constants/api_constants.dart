class ApiConstants {
  ApiConstants._();

  /// Production API over HTTPS. For a local/staging build:
  ///   flutter run --dart-define=API_BASE=http://<host>:8080
  static const String baseUrl = String.fromEnvironment('API_BASE', defaultValue: 'https://api.valleyrush.shop');

  // ── Auth ─────────────────────────────────────────────────────
  static const String register  = '/api/auth/register';
  static const String login     = '/api/auth/login';
  static const String logout    = '/api/auth/logout';
  static const String me        = '/api/auth/me';
  static const String signupCheck    = '/api/auth/signup-check';
  static const String verifyPhone    = '/api/auth/verify-phone';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword  = '/api/auth/reset-password';

  // ── Home & Browse (public) ────────────────────────────────────
  static const String home           = '/api/home';
  static const String categories     = '/api/categories';
  static const String categoriesTree = '/api/categories/tree';
  static const String products       = '/api/products';
  static const String productFacets  = '/api/products/facets';
  static const String shops          = '/api/shops';

  // ── Food side (public): restaurants and dishes ────────────────
  static const String foodHome        = '/api/food/home';
  static const String foodRestaurants = '/api/food/restaurants';   // + /{id} for a menu
  static const String foodSearch      = '/api/food/search';

  // ── Product detail (public) ───────────────────────────────────
  // Full detail: GET /api/products/{id}
  // Add review:  POST /api/products/{id}/reviews

  // ── Cart (requires auth) ──────────────────────────────────────
  static const String cart       = '/api/cart';

  // ── Commerce (requires auth) ──────────────────────────────────
  static const String addresses  = '/api/addresses';
  static const String wishlist   = '/api/wishlist';
  static const String orders     = '/api/orders';
  static const String coupons    = '/api/coupons';
  static const String profile    = '/api/profile';
  static const String support    = '/api/support';
  static const String deviceToken = '/api/devices/token';

  // ── User (requires auth) ──────────────────────────────────────
  static const String analytics  = '/api/analytics';
}
