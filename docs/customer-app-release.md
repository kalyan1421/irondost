# Customer app release (Phase 6)

Status as of 3 Oct 2026. Phases 1–5 are built and pushed. This is what is left to put the IronDost customer app in the stores,
what I can do in the repo, and what only you can do.

## Status

| Step | State | Who |
|---|---|---|
| Launcher icons (adaptive and monochrome on Android, 1024 on iOS) | Done in Phase 1, checked | n/a |
| Native splash screens, light and dark | Done, checked on the iOS simulator and an Android 16 emulator | n/a |
| Android release signing | Wired to `android/key.properties`; needs your upload keystore | you |
| Release builds | `flutter build appbundle --release` builds (debug-signed until the keystore is added) | n/a |
| iOS signing, App ID and APNs key | Needs you | you |
| Production config (API URL, Maps release key, Razorpay live) | Needs you | you |
| Store listing copy | Drafted below | you review |
| App Privacy and Data safety answers | Drafted below; iOS privacy manifest added | you review |
| Privacy policy and account-deletion web pages | Live: https://irondost-app.web.app/privacy and /delete-account (move to your own domain later) | you review the text |
| Store assets | Current icons, Google Play feature graphic and 5 screenshots per platform exported; see [`store-submission-assets.md`](store-submission-assets.md) | you review |
| Play internal testing, TestFlight | Needs the steps above | you upload, I prepare builds |

## Done in Phase 6 so far

- **Native splash.** The IronDost logo with its tagline on the app's surface colour, white or dark navy to match the phone's
  setting, at the same size as the app's own launch screen so nothing jumps. iOS uses `LaunchBackground.colorset` and a
  light and dark `LaunchImage`; Android uses `launch_background.xml` plus a `values-v31` theme for Android 12 and later
  (those versions draw the app icon on the same colour instead of the logo, which is how Android's own splash works).
- **Android release.** Signing reads `android/key.properties` (template in `key.properties.example`; the real file and any
  `.jks` are already gitignored) and falls back to the debug key when it is missing. The manifest asks for
  `POST_NOTIFICATIONS` (Android 13+) and locks the phone to portrait. The merged release manifest has no cleartext traffic.
- **iOS release.** iPhone only and portrait only (no iPad build to review), `ITSAppUsesNonExemptEncryption` is false so uploads
  skip the export-compliance question, and `Runner/PrivacyInfo.xcprivacy` declares no tracking, the data the app collects and
  its use of `UserDefaults`.
- **Bug found while preparing screenshots:** a returning customer who signed in briefly saw the address-setup screen and the system
  location prompt before Home, because the address list still held its empty signed-out value while it reloaded. The redirect now
  waits for the real list (with a regression test).
- **Android emulator run.** The Android debug build was run end to end on a Pixel 9 emulator for the first time: sign-in, catalogue,
  basket, pickup time, order tracking and offers all work. Push and Razorpay on Android are still untested.

## Screenshots

The current exports are in `apps/customer/store/app-store/` and `apps/customer/store/google-play/`. They use the most recent
screens captured on 5 October 2026: Services, Basket, Pickup, Checkout and Search. The App Store set is 1260 × 2736; the Play set is
1080 × 1920. The Play feature graphic and both store icons are included. The older Phase 6 screenshots are archived under
`apps/customer/store/archive/phase6-2026-10-03/` and should not be uploaded. See [`store-submission-assets.md`](store-submission-assets.md)
for official asset specs and the export command. The current mock order-tracking capture contains a past estimated delivery date,
so it is not in the upload set.

## 1. Identity and versions

- Android application ID is `com.irondost.customer`, a new Play listing (changed on 6 Oct 2026; see `play-store-release-flow.md`). The old
  `com.cloudironingfactory.customer` listing is separate: customers of the old app are not moved over automatically.
- iOS bundle ID is `com.irondost.customer`, Apple team `AQLMTLP6PD`.
- App version is `2.0.0+101` (versionName 2.0.0, versionCode / build number 101). Build 100 is already in App Store Connect, so iOS needs
  101 or higher; Play has not received a bundle yet. Raise the `+101` if either console already holds a higher number.
- The app is called IronDost; the store listing for the live app will change its name when this update goes out.

## 2. Icons and splash

- Source art is in `packages/brand` (washer and iron mark, white icon background). The icons were generated in Phase 1 with
  `flutter_launcher_icons` and checked: iOS has the 1024 px opaque icon, Android has an adaptive icon with a monochrome layer.
- The splash screens are covered under "Done in Phase 6 so far".

## 3. Signing

**Android.** Release builds are signed with the upload key in `android/key.properties` when that file exists, and with the debug key
when it does not (fine for a local test, rejected by Play). I need from you one of:

- the existing upload keystore and its passwords for `com.irondost.customer`, or
- if Play App Signing is on and the upload key is lost, a new upload key registered through Play Console → App integrity.

Do not paste keystore passwords into chat; put them in `android/key.properties` yourself.

**iOS.** Open `apps/customer/ios/Runner.xcworkspace`, set the team to `AQLMTLP6PD`, keep automatic signing, and let Xcode create the
App ID `com.irondost.customer` with Push Notifications. Then upload an APNs auth key (.p8) in Firebase console →
Project settings → Cloud Messaging for `irondost-app`. The team already has two keys (Apple's limit), so reuse an existing
`.p8` rather than creating a new one.

## 4. Production configuration

| Setting | Value / action |
|---|---|
| `API_BASE_URL`, `AUTH_MODE`, `FLAVOR` | Copy `env/prod.example.json` to `env/prod.json`, put the deployed API's HTTPS URL in it, and pass it with `--dart-define-from-file=env/prod.json` |
| Google Maps (Android) | Add the Play App Signing SHA-1 (Play Console → App integrity) to the Android Maps key |
| Google Maps (iOS) | Key is restricted to `com.irondost.customer`; nothing more to do |
| Firebase Phone sign-in (Android) | Add release SHA-1 and SHA-256 to the Android app in `irondost-app` |
| Razorpay | Swap the test key for the live key id in the API's environment, set `RAZORPAY_WEBHOOK_SECRET`, and add the webhook in the Razorpay dashboard |
| Test phone number for store review | Firebase console → Authentication → Phone → add a test number with a fixed code, and give it to Apple and Google reviewers |

The API has to be deployed and reachable on HTTPS before the first store build can be tested end to end. That is the main open
decision: where to host it (Postgres, the API process and the pg-boss worker).

## 5. Store listing draft

**Name:** IronDost: Laundry & Ironing
**Subtitle (iOS, 30):** Pickup and delivery in a day
**Short description (Play, 80):** Book ironing, wash and dry cleaning. We pick up and deliver to your door.
**Category:** Lifestyle (Play: Lifestyle; App Store primary: Lifestyle, secondary: Shopping).
**Keywords (iOS, 100):** laundry,ironing,dry clean,wash,pickup,delivery,clothes,Hyderabad,press,steam iron

**Full description:**

> IronDost collects your clothes, cleans or irons them, and brings them back to your door.
>
> • Choose ironing, wash and iron, or dry cleaning, with prices shown before you book.
> • Pick the pickup and delivery times that suit you.
> • Pay online with UPI, cards or netbanking, or pay cash when your clothes arrive.
> • Follow your order from pickup to delivery and get a notification at each step.
> • Apply offers and promo codes in your basket.
> • Cancel before pickup, or call us from the app if something is wrong.
>
> Available in Hyderabad. Sign in with your mobile number (we send a one-time code by SMS), or with Google (and Sign in with Apple on iPhone).

**What's new (2.0.0):** A new, faster IronDost: easier booking, live order tracking, online payment and offers.

Check that "Available in Hyderabad" is still true when you submit (service area is set in admin).

## 6. Privacy answers (draft, please review)

IronDost has no advertising SDK. It uses Firebase for phone sign-in, push notifications, Firebase Analytics (usage events) and Firebase
Crashlytics (crash and diagnostic data, not linked to the user, with no user ID set). Payments are handled by Razorpay's checkout, so card
and UPI details never reach IronDost.

| Data | Collected | Linked to the user | Purpose | Shared |
|---|---|---|---|---|
| Phone number | Yes | Yes | Account and sign-in, order updates | Firebase (SMS verification) |
| Name | Yes | Yes | Account, so the partner can address the customer | No |
| Email (optional) | Yes | Yes | Receipts | No |
| Physical address | Yes | Yes | Pickup and delivery | Delivery partner for that order |
| Precise location | Only while choosing a pickup address on the map | Saved with the address | Pickup address | No |
| Order history and amounts | Yes | Yes | Service, support, receipts | No |
| Purchases / payment info | Not collected by IronDost | n/a | Handled by Razorpay | Razorpay |
| Device or push token | Yes | Yes | Push notifications | Firebase (FCM, APNs) |
| Photos, contacts, health, browsing, search history, advertising ID | No | n/a | n/a | n/a |

- **Encrypted in transit:** yes (HTTPS only in production).
- **Account and data deletion:** in the app (Account → Delete account). Past orders stay without the customer's details.
  Play also asks for a web page where deletion can be requested, so the marketing site needs a `/delete-account` page.
- **Tracking (Apple):** no. **Data used to track you:** none.
- **Apple privacy manifest:** the iOS project must declare the required-reason APIs its plugins use (shared preferences uses
  `UserDefaults`). Check `ios/Runner/PrivacyInfo.xcprivacy` and the plugins' manifests before archiving.
- **Permissions in the Android manifest** that come from the Razorpay SDK rather than IronDost's own code: `NFC`,
  `READ_BASIC_PHONE_STATE`, `ACCESS_NETWORK_STATE`, `VIBRATE`, `WAKE_LOCK`. Razorpay's checkout also collects payment and device
  details itself, so check Razorpay's own data-safety guidance before submitting the Play Data safety form.
- **Permissions shown to the user:** location (when using the map pin or "use my location"), notifications (asked after the
  first booking, not at launch).
- **Privacy policy URL:** `https://irondost-app.web.app/privacy` (or your own domain once connected). The Play Data safety form's
  account-deletion URL is `https://irondost-app.web.app/delete-account`. The text is drafted from the old app's policy and needs the
  business to review it.

## 7. Store screenshots

| Store | Sizes | Count |
|---|---|---|
| App Store | 6.9" iPhone (1260×2736) | 1–10 |
| Play | Phone, 1080×1920 portrait | At least 2; 4+ recommended for promotion |

The current five-screen set and the required Play feature graphic are complete. Screenshot capture sources, formats, requirements,
and current release dependencies are documented in [`store-submission-assets.md`](store-submission-assets.md).

## 8. Test tracks

1. **Play internal testing:** run `tool/check_release.sh`, then `shorebird release android --flutter-version=3.47.2 --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json` (needs `android/key.properties`; see **Shorebird** below), upload Dart symbols one file at a time (the CLI fails on the whole folder) with `firebase crashlytics:symbols:upload --app=1:264618787416:android:ad3c715399093417c7c02d build/symbols/app.android-<arch>.symbols` for `arm`, `arm64` and `x64`, upload the `.aab` in Play Console → Internal testing, and add testers by email.
2. **TestFlight:** register every test iPhone first (Apple Developer → Devices; a phone added later cannot install this release), then run `tool/check_release.sh`, then `shorebird release ios --flutter-version=3.47.2 --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json` (**no `--no-codesign`, no `--export-method`**: Xcode signs the archive with the Release configuration's automatic Apple Development signing, so registered iPhones can install it with `shorebird preview`, and exports the App Store `.ipa` from it). Upload the archive's dSYMs (the CLI cannot read `app.ios-arm64.symbols`) with `<DerivedData>/Runner-*/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/upload-symbols -gsp ios/Runner/GoogleService-Info.plist -p ios build/ios/archive/Runner.xcarchive/dSYMs`, then upload with `tool/upload_ios.sh` (re-signs the archive for the App Store and uploads it, keeping the build number so Shorebird patches match). It needs an Apple account signed in to Xcode (Settings → Accounts) for team AQLMTLP6PD. Never upload an older `.ipa` left in `build/ios/ipa/`.
   Add internal testers; external testers need a short Beta App Review.
3. Keep the `build/symbols` folder for each release (Crashlytics needs it to read stack traces).

### Shorebird (code push, from 2.3.1)

Store builds are made with `shorebird release`, not `flutter build`, so they can take Dart-only patches later without a store update. The Shorebird account is irondost5@gmail.com, app "IronDost" (`apps/customer/shorebird.yaml`).

- **Pin the Flutter version** with `--flutter-version=3.47.2`, the version CI uses (`.github/workflows/ci.yml`). Without it Shorebird uses its newest Flutter, which on 2 Dec 2026 (3.50.1) refused to build because the project's Android Gradle Plugin is 9.1.0 and it wants 9.1.1. Change the pin only together with CI.
- **iOS:** release with signing on (see Test tracks above). A `--no-codesign` release (2.3.1 to 2.4.2+113) has no signed app inside, so `shorebird preview` cannot install it on an iPhone ("No previewable iOS releases"); a release signed only for the App Store cannot either. To get a 2.4.2+113 test install that takes patches, install it from the App Store. If you ever sign in Xcode → Distribute App instead, **untick "Manage Version and Build Number"**: if Xcode rewrites the build number, the shipped app no longer matches the Shorebird release and patches never apply.
- **Try a release or patch on a phone before customers get it:** `shorebird preview --release-version=<version+build> --platform ios` (or `android`) installs the release on a connected, registered phone. Publish a patch to the staging track first with `shorebird patch ios --release-version=<version+build> --track=staging ...` and check it with `shorebird preview --release-version=<version+build> --track=staging`; then promote it to stable in the Shorebird console.
- **Local test builds** (`flutter build`, `flutter run`, or Xcode) do not contain Shorebird and never receive patches; use them only for testing code, not patches.
- **A Dart-only fix after release:** `shorebird patch android --release-version=<version+build>` and `shorebird patch ios --release-version=<version+build>`, with the same flags. Patches cannot change native code, plugins or assets that need a store update.
- Each release version can be released to Shorebird once per platform; bump the build number for a new store build.
4. Both need the production API and the steps in sections 3 and 4.

## 9. Before submitting

- [ ] TalkBack on an Android phone and VoiceOver on an iPhone, through booking, tracking and Account.
- [ ] Policy text reviewed by the business; privacy policy and deletion pages live on the web.
- [ ] A real push arrives on a physical iPhone (needs the APNs key) and on an Android phone.
- [ ] A live-mode Razorpay payment of a small amount, refunded afterwards.
- [ ] Release SHA-1 on the Android Maps key; map tiles show in the release build.
- [ ] Sign in works with the Firebase test phone number the reviewers will use.
- [ ] Fresh-install run on both platforms: sign in, add an address, book, pay, track, cancel, delete the account.
