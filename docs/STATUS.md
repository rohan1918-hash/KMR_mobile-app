# KMR Customer App (Flutter) — Status

> Program hub & full roadmap live in the **backend** repo `marketplace/docs/`
> (ARCHITECTURE, ROADMAP, PROGRESS, FEATURE_SPEC). This file is the Flutter-side
> snapshot. Update it as screens land.

## Architecture
Flutter · Riverpod (state) · go_router (nav) · dio (network) · hive/shared_prefs
(local). Amazon-style theme in `core/constants/app_colors.dart`. API base URL in
`core/constants/api_constants.dart` (currently an ngrok tunnel for the Spring Boot
backend — point at your server before running).

```
lib/
  core/            network (ApiClient+auth interceptor), storage, constants
  router/          app_router.dart (go_router routes)
  features/
    auth/          login, register, OTP, splash + auth/home/analytics models & providers
    home/          home shell (bottom nav), home feed, categories tab, widgets
    product/       product detail
    cart/          cart
    search/        search + filter/sort results (NEW)
```

## Screens
| Screen | Status |
|---|---|
| Splash / Login / Register / OTP | ✅ |
| Home shell (bottom nav: Home/Categories/Wishlist/Cart/Account) | ✅ |
| Home feed — banners, categories, **Deals**, Featured, New Arrivals, Top Selling, **Recommended** | ✅ |
| Categories tab (sidebar + grid) | ✅ |
| **Search + filter/sort results** (`/search`) | ✅ NEW |
| Product detail (vendor list) | ✅ base |
| Cart | ✅ base |
| Wishlist tab | ⛳ placeholder |
| Account (menu items stubbed) | ⛳ wire up |
| Checkout flow (address → payment → review → confirm) | ⛳ next |
| Orders list / detail / tracking | ⛳ next |
| Address book | ⛳ next |
| Onboarding, profile edit, support, localization, push | ⛳ |

## ▶ Next (this app)
Wire the commerce screens against the backend APIs (already built & tested):
Address book → Checkout (COD + Razorpay) → Orders list/detail/track → Wishlist tab
→ Account menu actions. Then onboarding, profile, support, EN/Urdu, push, polish.

## Run
```bash
flutter pub get
flutter run           # set ApiConstants.baseUrl to your backend first
flutter analyze lib   # static checks
```
