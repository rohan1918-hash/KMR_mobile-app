# Valley Rush — Mobile App Guide (Flutter Developer Reference)

Everything a developer needs to **learn** or **change** the customer app: how it's
structured, how data flows, every screen and the exact backend APIs it uses, and
why. Backend API details: see the server repo `docs/SERVER_GUIDE.md` +
`docs/SWAGGER_GUIDE.md`.

## 1. Stack & architecture
- **Flutter** (Dart) · **Riverpod** (state) · **go_router** (navigation) ·
  **dio** (HTTP) · **shared_preferences/hive** (local) · `cached_network_image`,
  `shimmer`, `smooth_page_indicator`, `intl`, `razorpay_flutter`.
- **Pattern:** UI (screens/widgets) → **Provider** (state + calls) → **ApiClient**
  (dio) → backend. Screens never call dio directly; they watch/read providers.

```
Screen (ConsumerWidget)
   │ ref.watch(provider)            ← rebuilds on state change
   │ ref.read(provider.notifier)... ← triggers actions
   ▼
Provider / Notifier (Riverpod)
   │ ApiClient.dio.get/post(...)
   ▼
ApiClient  ──► adds "Authorization: Bearer <token>" via _AuthInterceptor
   ▼
Backend (Spring Boot)
```

## 2. Folder map (`lib/`)
```
core/
  constants/  app_colors.dart (theme)   api_constants.dart (every endpoint path)
  network/    api_client.dart (dio + JWT interceptor)
  storage/    token_storage.dart (JWT persistence)
router/       app_router.dart (all go_router routes)
features/
  auth/         splash, login, register, otp  + auth/home/analytics providers & models
  onboarding/   onboarding_screen (first launch)
  home/         home shell (bottom nav), home feed, categories tab, widgets
  search/       search results + filter/sort sheet + provider + query model
  product/      product detail (gallery, vendor picker, reviews) + provider
  cart/         cart screen + provider + model
  checkout/     checkout, order confirmation, checkout+coupon services + models
  orders/       orders list, order detail (tracking) + providers + models
  wishlist/     wishlist screen + provider + model
  address/      address list + form + provider + model
  profile/      profile edit + provider
  support/      support_service (raise tickets)
  notifications/ device_service (FCM token registration)
```

## 3. Navigation map (`app_router.dart`)
`/` splash → decides: logged-in → `/home`, first launch → `/onboarding`, else
`/login`. Other routes: `/login`, `/register`, `/otp`, `/home`, `/analytics`,
`/product/:id`, `/cart`, `/search` (takes an optional `ProductQuery`).
Deeper screens (checkout, orders, addresses, profile) are pushed with
`Navigator.push` from their entry points.

## 4. Screen-by-screen (what it does · providers/services · APIs · why)

| Screen | Purpose | State / service | Backend API | Why |
|---|---|---|---|---|
| **Splash** | Route on launch | `authProvider`, prefs | `GET /api/auth/me` | Decide onboarding/login/home from token + first-launch flag |
| **Onboarding** | 3-slide intro | `shared_preferences` | — | Explain the multi-vendor idea once |
| **Login** | Email+password | `authProvider.login` | `POST /api/auth/login` | Get JWT, persist it |
| **Register** | Sign up | auth + OTP | `POST send-otp / verify-otp / register` | Phone-verified accounts |
| **OTP** | Enter code | auth | `POST /api/auth/verify-otp` | Verify phone |
| **Home shell** | Bottom nav (Home/Categories/Wishlist/Cart/Account) | — | — | App skeleton |
| **Home feed** | Storefront | `homeProvider`, `cartCountProvider` | `GET /api/home` | Banners, deals, rails, greeting |
| **Categories** | Browse by category | `homeProvider`, `categoryProductsProvider` | `GET /api/products?categoryId` | Sidebar + product grid |
| **Search results** | Search + filter + sort | `searchProvider` | `GET /api/products`, `GET /api/products/facets` | The discovery engine; editable query, sort sheet, facets filter, infinite scroll |
| **Product detail** | Full product + buy | `productDetailProvider`, `wishlistProvider`, `cartProvider` | `GET /api/products/{id}`, `POST /api/wishlist/{id}`, `POST /api/cart/{shopProductId}` | Gallery, specs, reviews, **vendor picker**, wishlist heart, add-to-cart |
| **Cart** | Review items | `cartProvider` | `GET/PUT/DELETE /api/cart` | Qty, remove, totals → checkout |
| **Checkout** | Address→payment→place | `cartProvider`, `addressProvider`, `CheckoutService`, Razorpay | `POST /api/coupons/apply`, `GET /api/coupons`, `POST /api/orders`, `POST /api/orders/{id}/payment/verify` | Coupon, COD/online (Razorpay UPI/cards/netbanking), places order |
| **Order confirmation** | Success screen | — | — | Reassure + link to tracking |
| **Orders list** | History | `ordersProvider` | `GET /api/orders` | See past orders |
| **Order detail** | Tracking + help | `orderDetailProvider`, `SupportService` | `GET /api/orders/{id}`, `POST /api/orders/{id}/cancel`, `POST /api/support` | Timeline, breakdown, cancel, raise issue |
| **Wishlist** | Saved products | `wishlistProvider` | `GET/DELETE /api/wishlist` | Grid, remove, tap→product |
| **Address list/form** | Manage addresses | `addressProvider` | `GET/POST/PUT/DELETE /api/addresses` | Reused as checkout picker |
| **Profile edit** | Update details | `profileProvider` | `GET/PUT /api/profile` | Name/phone |
| **Analytics** | Platform stats | `analyticsProvider` | `GET /api/analytics` | In-app metrics (admin sees more) |

## 5. Providers (state) — quick reference
| Provider | Type | Backing API |
|---|---|---|
| `authProvider` | AsyncNotifier<User?> | auth/me, login, logout |
| `homeProvider` | AsyncNotifier<HomeData> | /api/home |
| `categoryProductsProvider(catId)` | StateNotifier.family | /api/products?categoryId |
| `searchProvider(query)` | StateNotifier.family (autoDispose) | /api/products (+facets) |
| `productDetailProvider(id)` | AsyncNotifier.family | /api/products/{id} |
| `cartProvider` / `cartCountProvider` | AsyncNotifier / Provider | /api/cart |
| `wishlistProvider` / `wishlistIdsProvider` | AsyncNotifier / Provider | /api/wishlist |
| `addressProvider` | AsyncNotifier | /api/addresses |
| `ordersProvider` / `orderDetailProvider(id)` | AsyncNotifier(.family) | /api/orders |
| `profileProvider` | AsyncNotifier | /api/profile |
| `analyticsProvider` | AsyncNotifier | /api/analytics |

**Conventions:** list/detail data uses `AsyncNotifier` (gives `loading/error/data`
via `.when(...)`); screens that add local UI state (search filters, pagination)
use `StateNotifier`. `.family` = one instance per key (id or query).

## 6. Networking & auth
- `ApiClient.dio` is the single dio instance. `_AuthInterceptor` attaches the JWT
  from `TokenStorage` to every request automatically.
- **Base URL** is in `core/constants/api_constants.dart` (`baseUrl`). Point it at
  your backend — a dev tunnel now, your production API before release.
- Every endpoint path is a constant in `ApiConstants` (single source of truth).

## 7. Design system
`core/constants/app_colors.dart` — Amazon-style palette: primary `#FF9900`
(orange), dark `#232F3E` app bars, plus surface/border/text/success/error.
Brand assets (Valley Rush logo, icon, splash) live in `assets/branding/`.
Reusable widgets: `ProductCard`/`ProductGridCard`, category chips, skeletons
(shimmer), shared error views.

## 8. How to add a feature (recipe)
1. **Model** (`features/x/models/…`) with `fromJson`.
2. **Provider** (`features/x/providers/…`) calling `ApiClient.dio` with a path
   from `ApiConstants` (add the path there).
3. **Screen** (`ConsumerWidget`/`ConsumerStatefulWidget`) that `ref.watch`es the
   provider and renders `loading/error/data`.
4. **Route** in `app_router.dart` or a `Navigator.push` from the entry point.
5. `flutter analyze lib` (keep it at 0 errors) and test.

## 9. Run / build
```bash
flutter pub get
flutter run                 # set ApiConstants.baseUrl first
flutter analyze lib         # static checks (target: 0 errors)
dart run flutter_launcher_icons          # regenerate app icon
dart run flutter_native_splash:create    # regenerate splash
```
Release/signing + store listings: see `docs/RELEASE.md` and `docs/store/`.
Push setup: see the server repo `docs/FCM_GUIDE.md`.
