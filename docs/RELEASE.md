# Releasing the Valley Rush customer app (Android)

Package name: `com.valleyrush.customer`. The Play Console app is already created.

## Files

| What | Where |
|---|---|
| Upload key (keystore) | `android/keys/valleyrush-customer-upload.jks` |
| Key alias and passwords | `android/key.properties` (alias `upload`) |
| Gradle signing setup | `android/app/build.gradle.kts` (it reads `android/key.properties`) |
| App version | `pubspec.yaml` → `version: 1.0.0+1` (name + build number) |
| Built files (not in git, too big) | `release-builds/` |

Both key files are committed to this **private** repo on purpose, so any machine can sign a release.
Keep it private. Also keep a copy of both files somewhere offline, such as a password manager or a USB drive.

### Upload key fingerprints

```
SHA-1:   55:68:90:13:6D:53:FA:8A:77:A4:10:03:BC:0E:17:99:A1:2B:8B:10
SHA-256: E4:9F:DD:80:97:12:42:7A:56:0E:F8:0B:31:E0:28:3D:5F:36:65:89:16:A1:F3:EA:E3:8E:31:BC:33:98:8C:F9
```

### How signing works (Play App Signing)

- You sign each upload with the **upload key** above.
- Google re-signs the app for users with its own **app signing key**. Google creates and holds it the first time you upload.
- If the upload key is ever lost or leaked, you can ask for a new one: Play Console → Test and release → App integrity → "Request upload key reset". The app itself isn't affected.

## Build a release

1. Raise the build number in `pubspec.yaml`. Every upload needs a higher number than the last one:
   `version: 1.0.1+2`, then `1.0.2+3`, and so on. The part after `+` is the versionCode.
2. Build:
   ```
   flutter build appbundle --release   # → build/app/outputs/bundle/release/app-release.aab  (upload to Play)
   flutter build apk --release         # → build/app/outputs/flutter-apk/app-release.apk     (install directly / share)
   ```
   The release build talks to `https://api.valleyrush.shop`.
3. Copy them into `release-builds/` with the version in the name, so you know what you uploaded.

If `android/key.properties` is missing, the release build quietly signs with the debug key, and Play rejects that file.
A correct build is signed by `CN=Valley Rush`. Check with:
`jarsigner -verify -verbose -certs app-release.aab | grep -m1 CN=`

## Upload for testing (internal testing)

1. Play Console → **Test and release → Testing → Internal testing**.
2. **Testers** tab → Create email list → add the testers' Gmail addresses → Save.
3. **Releases** → Create new release → upload the `.aab` → release name e.g. `1.0.0 (1)` → Next → Save and publish.
   The first upload asks you to accept Play App Signing: accept it.
4. **Testers** tab → copy the "Join on the web" link and send it.
   Only the Gmail addresses on the list can open it. Anyone else sees "not found".

## After the first upload: Firebase (needed for SMS OTP sign-in)

Phone sign-in only works for apps whose signing fingerprints are registered in Firebase:

1. Play Console → **Test and release → App integrity → App signing** → copy the
   **App signing key certificate** SHA-1 and SHA-256 (Google's key, used for Play installs).
2. Firebase console → Project settings → Android app `com.valleyrush.customer` → **Add fingerprint**:
   add Google's SHA-1 and SHA-256 from step 1, **and** the upload key's SHA-1 and SHA-256 above (used by APKs you install directly).
3. Download the new `google-services.json` into `android/app/` and rebuild.

## Going public (production)

This is a personal developer account, so Google requires a **closed test with at least 12 testers opted in for 14 days in a row**
before you can apply for production. Run that from Testing → Closed testing. When the 14 days are done, use **Apply for production**
on the Dashboard.

## Branding (icon + splash)

After editing `assets/branding/*`: `flutter pub get && dart run flutter_launcher_icons && dart run flutter_native_splash:create`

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

