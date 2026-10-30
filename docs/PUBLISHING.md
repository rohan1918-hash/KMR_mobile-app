# Publishing the Valley Rush apps on Google Play

Covers all three apps. The steps are the same for each; only the values in this table differ.

| App | Folder | Package name | Upload key file |
|---|---|---|---|
| Customer — "Valley Rush" | `kmr_marketplace` | `com.valleyrush.customer` | `android/keys/valleyrush-customer-upload.jks` (already exists) |
| Rider — "VR Rider" | `kmr_delivery` | `com.valleyrush.delivery` | `android/keys/valleyrush-rider-upload.jks` (create it, step 1) |
| Seller — "VR Seller" | `kmr_vendor` | `com.valleyrush.seller` | `android/keys/valleyrush-seller-upload.jks` (create it, step 1) |

Release branch in each repo: `release/play-cod`. Version: **1.0.1** (`pubspec.yaml`).

---

## 1. Create the upload key (once per app; the customer app already has one)

Play rejects files signed with Flutter's debug key. Each app needs its own **upload key**. Run this inside the app folder:

```bash
mkdir -p android/keys
keytool -genkeypair -v -keystore android/keys/valleyrush-rider-upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

(For the seller app, use `valleyrush-seller-upload.jks`.) It asks for a password: pick one and **write it down**. For "first and last name", enter `Valley Rush`. The other questions can be anything.

Then create `android/key.properties` with:

```
storeFile=../keys/valleyrush-rider-upload.jks
keyAlias=upload
storePassword=THE_PASSWORD_YOU_CHOSE
keyPassword=THE_PASSWORD_YOU_CHOSE
```

The build already reads this file (`android/app/build.gradle.kts`). **Back up both files** (the `.jks` and `key.properties`) in a password manager or on a USB drive.
If you ever lose the upload key, Play can reset it (Play Console → App integrity → Request upload key reset), but that takes a few days.

## 2. Build the file Play wants (an AAB, not an APK)

```bash
git checkout release/play-cod
flutter clean
flutter pub get
flutter build appbundle --release
```

The file is `build/app/outputs/bundle/release/app-release.aab`. Upload this one.

Check it's signed with **your** key, not the debug key:

```bash
jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab | grep -m1 CN=
```

It must show `CN=Valley Rush`. If it says `CN=Android Debug`, `key.properties` wasn't found.

`flutter build apk --release` still works for installing directly on a phone. Play doesn't accept APKs for new apps.

**Every new upload needs a higher build number.** In `pubspec.yaml`, `version: 1.0.1+3` means version 1.0.1, build 3. Next time use `1.0.2+4`, and so on.

## 3. Create the app in Play Console (rider and seller; the customer app exists)

Play Console → **Create app** → app name (`VR Rider` / `VR Seller`), language English (India), **App**, **Free** → accept the declarations → Create.

## 4. "Set up your app" (Dashboard): fill every task

| Task | What to enter |
|---|---|
| Privacy policy | `https://valleyrush.shop/policies/privacy-policy` |
| App access | "All or some functionality is restricted" → add the test login (see section 7) |
| Ads | No, my app does not contain ads |
| Content rating | Category **All other app types**. Customer app: user content sharing **Yes** (reviews), report **Yes**, block **No**, online content **Yes**, everything else **No**. Rider/seller: online content **Yes**, everything else **No**. |
| Target audience | **18 and over** only |
| News app | No |
| Data safety | Collects: name, email, phone, address, precise location (customer: delivery pin; rider: live location during deliveries), photos (rider/seller: KYC and proof photos), app activity. Encrypted in transit: Yes. Users can request deletion: Yes, at `https://valleyrush.shop/policies/account-deletion`. Shared with: delivery partners and shops (to fulfil orders). Payment info: **No** (cash on delivery only). |
| Government apps | No |
| Financial features | "My app doesn't provide any financial features" |
| Health | No |
| Store listing | Short description (80 chars), full description, app icon 512×512 PNG, feature graphic 1024×500, at least 2 phone screenshots |
| **Rider app only: Foreground service** | App content → **Foreground service permissions** → *Location*. Explain: "Shares the delivery partner's live location with the customer during an active delivery." Attach a short screen recording of a delivery with tracking. |

## 5. Closed test (required: 12 testers for 14 days, for EACH app)

Your developer account is a **personal** account, so Google requires a closed test with **at least 12 testers opted in for 14 days in a row** before you can publish to everyone. This applies **separately to each of the three apps**. The same 12+ people can test all three.

1. Make a Google Group (groups.google.com), e.g. `valleyrush-testers@googlegroups.com`, and add **14–15** Gmail addresses. The extra people are a buffer in case someone drops out.
2. Play Console → **Test and release → Testing → Closed testing** → Manage track:
   - **Testers** → Google Groups → paste the group email. Feedback email: `support@valleyrush.shop`.
   - **Countries** → India.
   - **Releases** → Create new release → upload the `.aab` → release name `1.0.1` → notes → Next → Save.
3. **Publishing overview** → Send for review. Google usually approves it within a few hours to 2 days.
4. **Testers** tab → copy the **"Join on Android"** link and send it to everyone.

### Message to send to testers (copy and paste)

> Hi! Please help us test Valley Rush before launch. It takes a few minutes a day for 2 weeks.
> 1. Open this link on your Android phone with your Gmail account: <LINK>
> 2. Tap **Become a tester**, then **Download it on Google Play** and install the app.
> 3. Use it at least **every 2–3 days for 14 days**: browse, add to cart, place a cash-on-delivery order, check your orders, use Help & Support. (Rider/seller testers: sign in with the test account we give you and look around.)
> 4. **Don't uninstall it and don't leave the test** until we say the 14 days are over.
> 5. If something doesn't work, use "Send feedback" on the app's Play Store page, or email support@valleyrush.shop.

The 14 days only count while **12 or more** testers are opted in. Check the count on the Closed testing → Testers page.

## 6. Production

After 14 days: Dashboard → **Apply for production access**. Answer the questions about your testers, what feedback you got and what you changed. Approval usually takes up to 7 days.
Then: **Production → Create new release** → add the same (or a newer) AAB → roll out. The public Play Store link is `https://play.google.com/store/apps/details?id=<package name>`.

## 7. Test logins for Google's reviewer (App access)

Google's reviewer can't sign up (sign-up needs SMS codes and KYC approval), so give them an account that works:

| App | Login | Notes for the reviewer |
|---|---|---|
| Customer | `test@rushvalley.com` / its password | Has a saved address in Srinagar. Choose Cash on Delivery at checkout. |
| Rider | an **approved** rider account | "Sign in with email and password. The account is approved; go online on Home to receive tasks." |
| Seller | an **approved** seller account | "Sign in with email and password. The shop is approved; orders and products are on the tabs." |

Keep these passwords unchanged: Google uses them every time you send an update.

## 8. After the first upload: Firebase (SMS sign-up codes)

Phone verification only works for app builds whose fingerprints Firebase knows. For each app:
Play Console → **Test and release → App integrity → App signing** → copy the **App signing key certificate** SHA-1 and SHA-256 → Firebase console → Project settings → that Android app → **Add fingerprint** (both).
Also add your **upload key's** SHA-1 and SHA-256, which apply to APKs you install directly. Get them with:
`keytool -list -v -keystore android/keys/<file>.jks -alias upload`

## 9. Cash on delivery: how it runs

- Customers can only choose **Cash on delivery**. "Pay online" is hidden while admin → Settings → **Online payments (Cashfree)** is OFF. That's the default after the server deploy. No app update is needed to turn it on later.
- Raise **admin → Settings → Cash on delivery limit**. The default ₹5,000 blocks bigger orders (laptops, phones).
- At the door, the rider picks **Cash** or **UPI** (the customer pays into the rider's own UPI) and enters the customer's delivery code.
- Admin → **Payments → Cash on delivery** shows how much money each rider is holding. Press **Received** when they hand it over.
