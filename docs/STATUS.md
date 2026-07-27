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
| **Wishlist tab** (grid, remove, → product) | ✅ |
| **Address book** (list/add/edit/default/delete) | ✅ |
| **Checkout** (address → payment → review → place; COD + Razorpay + dev-mode) | ✅ |
| **Order confirmation** | ✅ |
| **Orders list** + **detail/tracking timeline** + cancel + help/support sheet | ✅ |
| Account menu wired (Orders / Addresses / Wishlist) | ✅ |
| Product-detail wishlist heart (API-backed) + vendor picker | ✅ |
| **Coupon at checkout** + available-offers sheet | ✅ |
| **Profile edit** (name/phone) | ✅ |
| **Support ticket** from order-help sheet | ✅ |
| **Branding: Valley Rush** — icon, splash, app name, package id | ✅ |
| **Release prep** — signing config, store-listing drafts, RELEASE.md | ✅ |
| FCM device registration (client ready; needs Firebase project) | ~ |
| Onboarding, localization (EN/Urdu), live FCM push | ⛳ |

## Payments
Checkout uses **razorpay_flutter** (`payment/screens/checkout_screen.dart`). The
backend returns a Razorpay order id + key; the app opens Razorpay's sheet which
covers **UPI, cards, net banking, wallets**. With no keys set the backend runs
dev-mode and the app **simulates** a successful payment so the flow is testable.
Native setup needed before a device run: Android `minSdkVersion 21`, and the
Razorpay iOS pod (see razorpay_flutter README). Keys/accounts: see backend
`docs/INTEGRATIONS.md`.

## ▶ Next (this app)
Product-detail: wishlist heart + polished vendor picker. Then onboarding, profile
edit, coupons at checkout, EN/Urdu localization, FCM push, then store assets + build.

## Run
```bash
flutter pub get
flutter run           # set ApiConstants.baseUrl to your backend first
flutter analyze lib   # static checks
```
