# Task G1: Stability Pack — Implementation Notes

## Summary per section

### 1. Crash reporting & breadcrumbs (`lib/main.dart`, `lib/core/crash_log.dart`, `lib/app/router.dart`, `lib/data/api_client.dart`)
- **Initialization order (`lib/main.dart`):** `Firebase.initializeApp` runs first, immediately followed by `await _setUpCrashReporting()`, and only then the `kReleaseMode` `AppEnv.releaseProblem` check, `initializeDateFormatting('en_IN')`, `SharedPreferences.getInstance()`, and `createNotificationChannels()`. Any uncaught failure in those steps now occurs after `PlatformDispatcher.instance.onError` is wired to Crashlytics.
- **Non-fatal framework errors:** Changed `FlutterError.onError` in `_setUpCrashReporting` from `recordFlutterFatalError(details)` to `recordFlutterError(details)` while still forwarding to the previous handler and keeping `PlatformDispatcher.instance.onError` non-fatal (`recordError(error, stack)` returning `true`).
- **`CrashLog` & breadcrumbs (`lib/core/crash_log.dart`):**
  - Created `CrashLog` (a no-op sink until `_setUpCrashReporting` sets `CrashLog.sink = crashlytics.log;`).
  - Added `CrashLogObserver` (`NavigatorObserver` logging `screen <settings.name or ?>` on `didPush`, `didReplace`, and `didPop` for the route becoming visible) and registered it on `GoRouter(observers: [CrashLogObserver()])` in `lib/app/router.dart`.
  - Added `_CrashLogInterceptor` last in `dio.interceptors` (`lib/data/api_client.dart`), logging `api <METHOD> <uri.path> -> <statusCode or err.type.name>` with no query parameters or bodies.
  - Added a top-level `late final AppLifecycleListener lifecycleListener` in `lib/main.dart`, initialized right after `runApp`, logging `lifecycle <state.name>`.

### 2. Startup resilient to `app-versions` (`lib/features/startup/startup.dart`, `lib/app/redirect.dart`, tests)
- **`startupProvider` (`lib/features/startup/startup.dart`):** Runs `WakeRetry.run(() => api.config.publicConfigControllerGet())`, `loadVersion()` (which wraps `WakeRetry.run(() => api.appVersions.appVersionsControllerGet(...))` and converts any error into `null` after logging `CrashLog.log('app-versions unavailable: ${ApiFailure.from(e).kind.name}')`), and `PackageInfo.fromPlatform()` in parallel via `Future.wait<Object?>(..., eagerError: true)`. Only a config (or `PackageInfo`) failure fails startup.
- **`redirectFor` (`lib/app/redirect.dart`):** Changed the startup error redirect check to `if (startup.hasError && !startup.isLoading && !startup.hasValue) return to(Routes.unavailable);` so a failed refresh (such as checkout's `ref.invalidate(startupProvider)`) keeps using the earlier `startup.value`.
- **Tests:** Added the failed-refresh case in `test/app/redirect_test.dart` and created `test/features/startup_test.dart` verifying that a failing `/v1/app-versions` call produces `Startup.version == null` (logging the breadcrumb) without failing startup while a `/v1/config` failure still throws `ApiFailure`.

### 3. Image decode bounds (`issue_screens.dart`, `care_note_section.dart`, `care_note_view.dart`, `banners.dart`)
- `lib/features/issues/issue_screens.dart`: Added `cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context)).round()` on the 48×48 report photo thumbnail and `cacheHeight: (180 * MediaQuery.devicePixelRatioOf(context)).round()` on the 180 dp report detail evidence photo.
- `lib/features/checkout/care_note_section.dart`: Added `cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round()` on both `Image.network` and `Image.file` tiles.
- `lib/features/orders/care_note_view.dart`: Added `cacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) * 2).round()` on the zoomable dialog viewer.
- `lib/features/home/banners.dart`: Updated `bannerImageProvider` to return `ResizeImage(NetworkImage(url), width: 1080, policy: ResizeImagePolicy.fit)` while keeping the `Provider.family<ImageProvider, String>` signature intact for test overrides.

### 4. Surviving OS process kills during UPI payment (`lib/features/payment/`, `routes.dart`, `router.dart`, `app_shell.dart`, `payment_test.dart`)
- Created `lib/features/payment/pending_payment.dart` with `PendingPaymentStore` (`pending_payment_v1`, 30-minute TTL, defensive `try/catch` JSON decoding), `pendingPaymentStoreProvider`, and `ResumePendingPayment` (checks once per app run after the first frame and pushes `Routes.pay(orderId, resume: true)`).
- Updated `PaymentController` (`lib/features/payment/payment.dart`) to `save(orderId)` right before opening Razorpay Checkout, `clear()` whenever entering `paid`, `cash`, or any `failed` state (leaving the marker set during `confirming` and `unconfirmed`), and added `resume()` running `_settle(attempts: 3)` unless `_starting` is already true.
- Added `resume` (`default: false`) to `PaymentScreen`, updated `Routes.pay` and `router.dart` for `?resume=1` (combining cleanly with `due=1`), and wrapped `AppShell`'s `Scaffold` in `ResumePendingPayment`.
- Extended `test/features/payment_test.dart` with `SharedPreferences` setup and tests covering marker save/clear lifecycle, `resume()` for paid and unpaid orders, 31-minute expiry, garbage JSON handling, `Routes.pay` query strings, and `ResumePendingPayment` navigation.

### 5. Android R8 / ProGuard rules & Maps key guard (`android/app/proguard-rules.pro`, `android/app/build.gradle.kts`)
- Created `apps/customer/android/app/proguard-rules.pro` with Razorpay keep/dontwarn/inlining rules and Crashlytics `SourceFile,LineNumberTable` + `Exception` keep rules.
- Enabled `isMinifyEnabled = true`, `isShrinkResources = true`, and `proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")` in `buildTypes.release` (preserving `signingConfig`).
- Added the `tasks.configureEach` `preReleaseBuild` check throwing `GradleException` when `MAPS_API_KEY` is missing or blank in `android/secrets.properties`.

### 6. Pre-release check script & release documentation (`tool/check_release.sh`, `README.md`, `docs/customer-app-release.md`)
- Created `apps/customer/tool/check_release.sh` (`set -euo pipefail`, checks `env/prod.json`, `android/key.properties`, `android/secrets.properties`, and `ios/Flutter/Secrets.xcconfig` for a non-empty uncommented `MAPS_API_KEY` via `awk` without ever printing secret values).
- Updated `apps/customer/README.md` and `docs/customer-app-release.md` with `tool/check_release.sh`, `--obfuscate --split-debug-info=build/symbols`, `firebase crashlytics:symbols:upload` for both Android and iOS app IDs, and the note to archive `build/symbols` for each release.

---

## Things to note / potential subtleties for review

1. **Riverpod 3 `AsyncError`-with-previous-value in `test/app/redirect_test.dart`:**
   - Because `AsyncValue.copyWithPrevious` is `@internal` in Riverpod 3 (`flutter_riverpod: ^3.4.3`), I followed the exact pattern already used by `reloadingFrom` in `redirect_test.dart` (lines 167–177): a `FutureProvider<Startup>` inside a `ProviderContainer(retry: noAutomaticRetry)` that resolves to `previous` first, is invalidated, and then rejects with `ApiFailure`. That produces a genuine Riverpod 3 `AsyncError<Startup>` carrying the previous `Startup` value (`hasError: true, isLoading: false, hasValue: true`) using only public Riverpod APIs.
2. **Generated l10n files:**
   - No new user-facing strings were needed (`PaymentScreen` reuses its existing `confirming`, `paid`, and `unconfirmed` copy during `resume()`), so `app_en.arb`, `app_te.arb`, and `app_localizations*.dart` did not need hand edits.
3. **`pendingPaymentStoreProvider` fallback in widget tests without `SharedPreferences`:**
   - Existing widget tests in `test/features/payment_screen_test.dart` pump `PaymentScreen` without overriding `sharedPreferencesProvider` (which throws `UnimplementedError` by default). To keep all 853 existing tests passing without touching unrelated test files, `pendingPaymentStoreProvider` catches `UnimplementedError` and falls back to a no-op `const PendingPaymentStore(null)` when `sharedPreferencesProvider` is not overridden, while using the real `SharedPreferences` in `main()` and in `payment_test.dart`.
4. **Executable bit on `apps/customer/tool/check_release.sh`:**
   - Since file creation without shell access writes mode `0644`, please run `chmod +x apps/customer/tool/check_release.sh` before committing so `tool/check_release.sh` can be invoked directly without `bash`.

---

## What Claude / Kalyan should check on a real device

1. **Minified Android release build (`--release --obfuscate`):**
   - Build a release APK/AAB and complete a test Razorpay payment end-to-end (UPI intent + card) to verify R8 + `proguard-rules.pro` preserve `onPaymentSuccess` / `onPaymentError` / `onExternalWallet` callbacks without class-stripping or method-inlining crashes.
   - Open the address pin screen on the release build to confirm Google Maps tiles render and `preReleaseBuild` fails cleanly when `MAPS_API_KEY` is blanked out.
2. **UPI background kill & payment resume:**
   - On Android, enable Developer Options → **Don't keep activities** (or kill `com.irondost.customer` from background while on the Razorpay/UPI sheet), complete or cancel the payment, then reopen IronDost: verify `ResumePendingPayment` opens `/order/<id>/pay?resume=1`, polls 3 times, and lands on Order Confirmed (when paid) or "We're still confirming" (when unpaid) rather than silently dropping on Home.
   - Verify reopening a second time in the same process does not re-push the screen (`_checked`), and that switching to cash or completing payment clears `pending_payment_v1`.
3. **Crashlytics breadcrumbs & symbolicated stack traces:**
   - Run with `--dart-define=CRASHLYTICS_DEBUG=true` (or a release test build after uploading `build/symbols`), navigate a few screens, trigger a failed API request and background/foreground the app, then force a test error to confirm `screen ...`, `api ...`, and `lifecycle ...` breadcrumbs appear in the Firebase Crashlytics console with de-obfuscated Dart frames and zero PII.
4. **Low-RAM image decoding:**
   - Attach 3–5 full-resolution camera photos to a care note and an issue report, open the zoomable care-note photo dialog, and swipe through Home offer banners while watching Flutter DevTools memory to confirm raster allocations stay bounded.

---

## Review fixes

1. **`apps/customer/lib/features/payment/pending_payment.dart`:**
   - Simplified `pendingPaymentStoreProvider` to `Provider<PendingPaymentStore>((ref) => PendingPaymentStore(ref.watch(sharedPreferencesProvider)))` (removing the ineffective `try { ... } on UnimplementedError`, since Riverpod 3 wraps provider build errors in `ProviderException`).
   - Made `PendingPaymentStore._prefs` non-nullable (`final SharedPreferences _prefs;`) and dropped the null checks in `save`, `read`, and `clear`.
   - Removed the redundant `package:flutter/foundation.dart` import (`visibleForTesting` is re-exported by `package:flutter/widgets.dart`).
2. **`apps/customer/test/features/payment_screen_test.dart`:**
   - Added a `setUp` initializing mock `SharedPreferences` (`SharedPreferences.setMockInitialValues({})` + `SharedPreferences.getInstance()`) and passed `sharedPreferencesProvider.overrideWithValue(prefs)` into all five `themedRouter(...)` override lists.
3. **`apps/customer/test/features/payment_test.dart`:**
   - Updated the cash branch of `"saves the marker when checkout opens, and clears it after paid, cancelled, or cash"` to first transition `PaymentController` out of `preparing` into `failed` (`await setUp(results: [const CheckoutCancelled()]); await pay().start();`) before saving the marker and calling `payCash()`.

---

## Review fixes 2

1. **`apps/customer/lib/features/payment/pending_payment.dart`:**
   - Updated `PendingPaymentStore.save(String orderId, {required String customerId, DateTime? now})` to store `{"orderId", "customerId", "at"}` and `read({required String customerId, DateTime? now})` to return `orderId` only when the stored `customerId` is non-empty and matches `customerId`, calling `clear()` and returning `null` otherwise (including old-format entries without `customerId`).
   - Added `signedInCustomerId(Ref ref)` and `_customerId(WidgetRef ref)` reading `SignedIn(:final profile) => profile.id` from `sessionProvider`.
   - Updated `ResumePendingPayment` to read the marker with the signed-in customer's ID, doing nothing without setting `_checked` when nobody is signed in (and listening to `sessionProvider` so it still checks once someone signs in during the same app run).
2. **`apps/customer/lib/features/payment/payment.dart`:**
   - Updated `PaymentController._run` to look up `signedInCustomerId(ref)` before opening Razorpay Checkout and skip `save(...)` when `null`.
3. **`apps/customer/lib/features/auth/session.dart`:**
   - Called `ref.read(pendingPaymentStoreProvider).clear()` in both `SessionController.accountDeleted()` and `SessionController.signOut()`.
4. **`apps/customer/test/features/payment_test.dart`, `apps/customer/test/features/payment_screen_test.dart`, `apps/customer/test/features/account_test.dart`:**
   - Overrode `sessionProvider` with `SignedInSession.new` in `payment_test.dart` and `payment_screen_test.dart`, and updated existing marker tests to pass `customerId`.
   - Added tests in `payment_test.dart` verifying that a marker saved for customer A returns `null` for customer B and is cleared by that read, old-format markers without `customerId` are cleared, unsigned checkouts skip saving the marker, and `ResumePendingPayment` waits while signed out and checks once someone signs in.
   - Provided `sharedPreferencesProvider` in `account_test.dart` and verified that both `Log out` (`signOut()`) and `Delete account` (`accountDeleted()`) clear the pending-payment marker.

### Files changed in Review fixes 2
- `apps/customer/lib/features/payment/pending_payment.dart`
- `apps/customer/lib/features/payment/payment.dart`
- `apps/customer/lib/features/auth/session.dart`
- `apps/customer/test/features/payment_test.dart`
- `apps/customer/test/features/payment_screen_test.dart`
- `apps/customer/test/features/account_test.dart`
- `docs/gemini-tasks/G1-stability-pack-notes.md`

---

## Review fixes 3a

1. **Keep `due` through a resume (`pending_payment.dart`, `payment.dart`, `payment_screen.dart`):**
   - Updated `PendingPaymentStore.save(orderId, {required customerId, bool due = false, now})` to persist `"due": due`, and `PendingPaymentStore.read(...)` to return `({String orderId, bool due})?` (defaulting a missing `due` key to `false` and clearing invalid non-boolean `due` entries).
   - Added `{bool due = false}` to `PaymentController.start({bool due = false})` and saved `due` with the pending marker before opening Razorpay Checkout.
   - Updated `PaymentScreen` to pass `due: widget.due` on both initial `start(...)` and `onRetry` (`Try again`).
   - Updated `ResumePendingPayment` to push `Routes.pay(pending.orderId, due: pending.due, resume: true)` so a resumed due-payment finishes at the receipt (`Routes.paid`) rather than the new-order confirmation.
2. **Stop reopening the pay screen on every launch (`payment.dart`):**
   - Cleared the pending-payment marker in `PaymentController.resume()` once `_settle(attempts: 3)` completes regardless of whether it settled as `paid` or `unconfirmed`, while keeping the marker set after a first `unconfirmed` in the normal `start()` flow so an OS kill during confirmation still gets one recheck on the next launch.
3. **Tests (`payment_test.dart`, `payment_screen_test.dart`):**
   - Updated `PendingPaymentStore.read` assertions for `({String orderId, bool due})`, covered `due: true` and missing `due` defaulting to `false`, added a test verifying `resume()` clears the marker after ending `unconfirmed`, and tested `ResumePendingPayment` + `PaymentScreen` preserving `due=1` through to the receipt screen.
4. **Release doc (`docs/customer-app-release.md`):**
   - Rewrote the section 6 intro sentences around line 120 to state that IronDost has no advertising SDK and uses Firebase for phone sign-in, push notifications, Firebase Analytics (usage events), and Firebase Crashlytics (crash and diagnostic data, not linked to the user, with no user ID set), leaving the privacy table unchanged.

### Files changed in Review fixes 3a
- `apps/customer/lib/features/payment/pending_payment.dart`
- `apps/customer/lib/features/payment/payment.dart`
- `apps/customer/lib/features/payment/payment_screen.dart`
- `apps/customer/test/features/payment_test.dart`
- `apps/customer/test/features/payment_screen_test.dart`
- `docs/customer-app-release.md`
- `docs/gemini-tasks/G1-stability-pack-notes.md`

---

## Review fixes 3b

1. **Share the cold-start launch notification check (`lib/features/push/push_handler.dart`):**
   - Added `launchPushProvider = FutureProvider<PushMessage?>((ref) => ref.watch(pushSourceProvider).launchedBy())` so the platform's initial notification message (`FirebaseMessaging.getInitialMessage`) is queried at most once per `PushSource`.
   - Updated `pushHandlerProvider` to read `ref.read(launchPushProvider.future).then(...)` (with `onError: (_) {}` and `ref.mounted` guard) instead of calling `source.launchedBy()` directly.
2. **Notification tap or website link wins over payment resume on cold start (`lib/features/payment/pending_payment.dart`):**
   - Imported `pendingLinkProvider` from `lib/app/links.dart` and `launchPushProvider` / `pushTapProvider` from `lib/features/push/push_handler.dart` (no `export` or eager-init cycles).
   - In `ResumePendingPayment`, once a customer is signed in after the first frame:
     - Tracks whether `pendingLinkProvider` or `pushTapProvider` was already non-null (`initState` / `build`) or became non-null via `ref.listen` (so `AppShell`'s own post-frame callback or listener clearing `pendingLinkProvider` / `pushTapProvider` via `.done()` before `_check()` runs still suppresses the resume), and calls `WidgetsBinding.instance.ensureVisualUpdate()` when scheduling a check.
     - Checks `pendingLinkProvider != null` first (setting `_checked = true` and leaving the marker untouched to expire on its own), then checks whether a pending payment marker exists for the signed-in customer, awaits `launchPushProvider.future` with a 2-second timeout (catching errors as `null`) and skips when it returns a `PushMessage`, and finally pushes `Routes.pay(current.orderId, due: current.due, resume: true)` only if still `mounted` and `pushTapProvider == null` and `pendingLinkProvider == null`.
3. **Tests (`test/features/push_test.dart`, `test/features/payment_test.dart`):**
   - Extended `push_test.dart` to verify `launchPushProvider.future` and `pushHandlerProvider` share a single `launchedBy()` call (`launchedByCalls == 1`).
   - Updated the existing `ResumePendingPayment` widget tests in `payment_test.dart` to provide a fake `PushSource` and added widget tests verifying that `ResumePendingPayment` does not push the pay screen (and leaves the marker intact) when `launchedBy()` returns a `PushMessage`, when `pendingLinkProvider` is set (both standalone and when a shell parent clears `pendingLinkProvider` in an earlier post-frame callback), and that it still resumes both after the 2-second timeout when `launchedBy()` never answers and when `launchedBy()` throws an error.

### Files changed in Review fixes 3b
- `apps/customer/lib/features/push/push_handler.dart`
- `apps/customer/lib/features/payment/pending_payment.dart`
- `apps/customer/test/features/push_test.dart`
- `apps/customer/test/features/payment_test.dart`
- `docs/gemini-tasks/G1-stability-pack-notes.md`
