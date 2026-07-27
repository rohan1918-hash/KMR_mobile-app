# Valley Rush — Release & Signing Guide

App identity (set in this repo):
- **Name:** Valley Rush
- **Android applicationId / iOS bundle id:** `com.valleyrush.customer`
- **Icon + splash:** generated from `assets/branding/` via `flutter_launcher_icons`
  and `flutter_native_splash` (re-run the commands below after changing art).

Regenerate branding after editing `assets/branding/*`:
```bash
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

---

## Android — signing (do this when you're ready to publish)

The Gradle build already reads `android/key.properties` if it exists and signs
release builds with it; otherwise it falls back to the debug key so the app still
builds today. **You** create the keystore (it needs passwords I must not handle):

1. Create an upload keystore (keep the file + passwords safe — losing them means
   you can't update the app):
   ```bash
   keytool -genkey -v -keystore ~/valleyrush-upload.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` (this file is git-ignored — never commit it):
   ```properties
   storePassword=<the store password you chose>
   keyPassword=<the key password you chose>
   keyAlias=upload
   storeFile=/absolute/path/to/valleyrush-upload.jks
   ```
3. Build the release artifacts:
   ```bash
   flutter build appbundle --release   # -> build/app/outputs/bundle/release/app-release.aab  (Play Store)
   flutter build apk --release         # -> build/app/outputs/flutter-apk/app-release.apk      (direct install)
   ```
4. On Play Console, enable **Play App Signing** (recommended) and upload the `.aab`.

You also need a **Google Play Developer account** (one-time $25) before you can
create the store entry. This can wait until all three apps are built.

## iOS — signing (needs an Apple Developer account, $99/yr)

Bundle id is already `com.valleyrush.customer`. When the account is ready:
1. In Xcode: open `ios/Runner.xcworkspace` → Runner target → Signing & Capabilities
   → select your Team; Xcode manages certificates/profiles automatically.
2. Register the bundle id in the Apple Developer portal (if not auto-created).
3. Build/upload:
   ```bash
   flutter build ipa --release   # -> build/ios/ipa/*.ipa
   ```
   then upload via Xcode Organizer or `xcrun altool` / Transporter to App Store Connect.

## Store submission
Draft listing copy, privacy policy, terms, and the Play Data-safety / Apple
App-Privacy answers are in [`docs/store/`](store/) — replace the `[PLACEHOLDER]`
values with your real company details before submitting.

## Pre-submit checklist
- [ ] `flutter build appbundle --release` succeeds with the real keystore
- [ ] App icon + splash look correct on a device (light + dark)
- [ ] Backend reachable from the built app (set `ApiConstants.baseUrl` to the
      production API, not the ngrok/localhost dev URL)
- [ ] Razorpay live keys in server `.env`; test one real ₹1 payment
- [ ] Privacy Policy + Terms hosted at public URLs; linked in both stores
- [ ] Play Data-safety form + Apple App-Privacy form completed
- [ ] Screenshots (phone + tablet/6.7") uploaded
