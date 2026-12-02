# Task G1: customer app stability pack (`apps/customer`)

Branch `gemini/stability-pack`, worktree `Code/irondost-g1`. Coder: Gemini. Reviewer: Claude. Release owner: Kalyan.
Why: customers say the app sometimes closes on its own. Crashlytics has almost no data yet, so this task (a) fixes the likely native-side causes and (b) makes the next crash diagnosable. Ships in 2.3.1.

## Rules (read carefully)
- Edit files ONLY inside this worktree, and only under `apps/customer/` plus `docs/customer-app-release.md`. You cannot run shell commands; Claude runs `flutter analyze` and `flutter test` afterwards and sends you any failures.
- Flutter 3 / Dart 3.13, Riverpod 3 (`flutter_riverpod` 3.4: `Notifier`, `ref.mounted`), go_router 18. Follow the existing style: small files, `///` doc comments that say *why*, no new packages.
- Keep every existing test passing (853). Update tests only where this task changes behaviour, and add the new tests listed below. Shared fakes live in `apps/customer/test/helpers.dart`.
- User-facing text goes through `context.l10n` / `appStrings`. If you add a string, add it to BOTH `lib/l10n/app_en.arb` and `lib/l10n/app_te.arb` (Telugu; if unsure, copy the English and add `"@key": {"description": "TODO te"}`), and to the generated `app_localizations*.dart` files by hand in the same pattern. Prefer reusing existing strings; this task should need none or very few.
- Never log personal data to Crashlytics (no phone, name, address, tokens, query strings or request bodies).
- Brand name is "IronDost" only.

## Changes required

### 1. Crash reporting that reflects real crashes (`lib/main.dart`, new `lib/core/crash_log.dart`)
1. Initialise Firebase first, then call `_setUpCrashReporting()`, and only then do the release-config check (`AppEnv.releaseProblem`), `initializeDateFormatting`, `SharedPreferences.getInstance()` and `createNotificationChannels()`. A failure in any of those must now reach Crashlytics (uncaught async errors go to `PlatformDispatcher.instance.onError`).
2. `FlutterError.onError` must record **non-fatal**: `crashlytics.recordFlutterError(details)` (not `recordFlutterFatalError`). A Flutter framework error does not close the app, and counting it as fatal hides real crashes. Keep calling the previous handler. `PlatformDispatcher.instance.onError` stays non-fatal (`recordError(error, stack)`), returning true.
3. New `lib/core/crash_log.dart`:
   ```dart
   /// Breadcrumbs for the next crash report. A no-op until main() connects Crashlytics, so tests need nothing.
   abstract final class CrashLog {
     static void Function(String message) sink = _ignore;
     static void log(String message) => sink(message);
     static void _ignore(String _) {}
   }
   ```
   In `_setUpCrashReporting`, when enabled, set `CrashLog.sink = crashlytics.log;`.
4. Breadcrumbs, all through `CrashLog.log`:
   - **Screens:** a `NavigatorObserver` subclass `CrashLogObserver` (in `crash_log.dart`) logging `screen <route name or settings.name>` on `didPush`, `didReplace` and `didPop` (log the route that becomes visible). Add it to the `GoRouter(observers: [CrashLogObserver()])` in `lib/app/router.dart`. go_router sets `settings.name` to the matched location for page routes; when null, log `screen ?`.
   - **API errors:** a small Dio `Interceptor` `_CrashLogInterceptor` in `lib/data/api_client.dart`, added last in `dio.interceptors`, whose `onError` logs `api <METHOD> <path without query> -> <statusCode or err.type.name>` then calls `handler.next(err)`. Use `err.requestOptions.uri.path`.
   - **App lifecycle:** in `main()`, after `runApp`, keep a top-level `final AppLifecycleListener` (assign to a top-level `late final` variable so it is not collected) that logs `lifecycle <state.name>` on `onStateChange`. This shows whether the app was in the background (likely killed by the OS) before a restart.

### 2. Startup does not depend on the app-versions call (`lib/features/startup/startup.dart`, `lib/app/redirect.dart`)
1. In `startupProvider`, run three things in parallel: `WakeRetry.run(() => api.config.publicConfigControllerGet())`, `WakeRetry.run(() => api.appVersions.appVersionsControllerGet(...))` with any error turned into `null` (log `CrashLog.log('app-versions unavailable: ${ApiFailure.from(e).kind.name}')`), and `PackageInfo.fromPlatform()`. Only a config failure fails startup (still thrown as `ApiFailure.from(e)`). Keep `eagerError: true` semantics for the config call and the existing doc comments.
2. In `redirectFor` (`lib/app/redirect.dart`), a startup *refresh* that fails while an earlier value exists must not send the customer to the unavailable screen (checkout invalidates `startupProvider` at `lib/features/checkout/checkout.dart:190`). Change the check to `if (startup.hasError && !startup.isLoading && !startup.hasValue) return to(Routes.unavailable);` and use `startup.value` as today. Riverpod 3 keeps the previous value on an `AsyncError` after a refresh.
3. Tests: in `test/app/redirect_test.dart`, add a case: `AsyncError` carrying a previous value (build it with `const AsyncError<Startup>(ApiFailure(ApiFailureKind.offline), StackTrace.empty).copyWithPrevious(ok)` or the Riverpod 3 equivalent available in this version; check the package source in `~/.pub-cache` is not reachable to you, so if unsure use `AsyncValue<Startup>.error(...)` plus a comment and Claude will adjust) stays on the current screen / follows the session as with `ok`. Add a startup test (new `test/features/startup_test.dart`, or extend `launch_test.dart` if it already builds `startupProvider` with a fake API) proving a failing app-versions call gives `Startup.version == null` and no error.

### 3. Decode images at the size they are shown (memory)
Large photos decoded at full resolution can make Android kill the app on 2–3 GB phones. The catalogue, service tiles and notification images already set `cacheWidth`; fix the rest:
- `lib/features/issues/issue_screens.dart:175` (48×48 thumbnail): `cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context)).round()`.
- `lib/features/issues/issue_screens.dart:255` (height 180, `BoxFit.contain`): `cacheHeight: (180 * MediaQuery.devicePixelRatioOf(context)).round()`.
- `lib/features/checkout/care_note_section.dart:193` (`Image.network`) and `:204` (`Image.file`): both `cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round()` where `size` is the tile size already in scope.
- `lib/features/orders/care_note_view.dart:93` (full-screen zoom viewer): cap at twice the screen width in pixels: `cacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) * 2).round()`.
- `lib/features/home/banners.dart:48`: `bannerImageProvider` returns `ResizeImage(NetworkImage(url), width: 1080, policy: ResizeImagePolicy.fit)`. Keep it a `Provider.family<ImageProvider, String>` so tests can still override it.
If any of these sit in a `const` context or a widget without `context`, pass the value down rather than reading a global.

### 4. A payment survives the app being closed by the phone (`lib/features/payment/`)
When the customer is in a UPI app, Android may close IronDost to free memory. Today the result of that payment is lost and the customer comes back to Home with no word about it.
1. New `lib/features/payment/pending_payment.dart`:
   - `class PendingPaymentStore` over `SharedPreferences` with key `pending_payment_v1` storing JSON `{"orderId": ..., "at": <epoch ms>}`; methods `void save(String orderId)`, `String? read({DateTime? now})` (returns null and clears when older than 30 minutes or unreadable), `void clear()`. Wrap decoding in try/catch.
   - `final pendingPaymentStoreProvider = Provider<PendingPaymentStore>((ref) => PendingPaymentStore(ref.watch(sharedPreferencesProvider)));` (`sharedPreferencesProvider` is in `lib/features/basket/basket.dart`).
   - `class ResumePendingPayment extends ConsumerStatefulWidget` with a `child`. In `initState`, after the first frame, once per app run (a `static bool _checked`), if `read()` returns an order id and `mounted`, `context.push(Routes.pay(orderId, resume: true))`. It only wraps; it renders `child`.
2. `PaymentController` (`payment.dart`):
   - Call `ref.read(pendingPaymentStoreProvider).save(orderId)` right before `razorpayCheckoutProvider.open(params)`.
   - Call `.clear()` whenever the state becomes `paid`, `cash`, or `failed` (any failure). Leave it set for `confirming` and `unconfirmed` (the money may still be moving).
   - New `Future<void> resume()`: if `_starting` is set, return; otherwise run `_settle(attempts: 3)` (it ends in `paid` or `unconfirmed`, both existing states with existing UI).
3. `PaymentScreen` gets `final bool resume;` (default false). In `initState` call `resume()` instead of `start()` when it is true. Everything else is unchanged.
4. `lib/app/routes.dart`: `static String pay(String orderId, {bool due = false, bool resume = false})` builds `?due=1` and/or `resume=1` (joined with `&`). `lib/app/router.dart`: pass `resume: state.uri.queryParameters['resume'] == '1'`.
5. Wrap the signed-in shell: in `lib/features/shell/app_shell.dart`, wrap what `AppShell.build` returns in `ResumePendingPayment(child: ...)`.
6. Tests in `test/features/payment_test.dart` (follow its `ProviderContainer` set-up and override `sharedPreferencesProvider` the way other tests do, e.g. `SharedPreferences.setMockInitialValues({})`):
   - marker saved when checkout opens; cleared after paid, after cancelled, after cash;
   - `resume()` with the server reporting paid → `PaymentPhase.paid`; with unpaid → `unconfirmed`;
   - `PendingPaymentStore.read` returns null after 31 minutes and for garbage JSON.

### 5. Android release builds keep what Razorpay, Maps and Firebase need (`android/`)
1. New `apps/customer/android/app/proguard-rules.pro`:
   ```
   # Razorpay (from Razorpay's Android integration guide)
   -keepattributes *Annotation*
   -dontwarn com.razorpay.**
   -keep class com.razorpay.** {*;}
   -optimizations !method/inlining/*
   -keepclasseswithmembers class * { public void onPayment*(...); }
   # Crashlytics: readable stack traces
   -keepattributes SourceFile,LineNumberTable
   -keep public class * extends java.lang.Exception
   ```
2. In `android/app/build.gradle.kts` `buildTypes.release`: `isMinifyEnabled = true`, `isShrinkResources = true`, `proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")`. Keep the signing line.
3. Fail a release build that has no Maps key (a release without it shows a blank map). After the `android { }` block:
   ```kotlin
   // A release without the Maps key would ship a blank map; stop the build instead (see secrets.properties.example).
   tasks.configureEach {
       if (name == "preReleaseBuild" && secrets.getProperty("MAPS_API_KEY").isNullOrBlank()) {
           doFirst { throw GradleException("MAPS_API_KEY is missing from android/secrets.properties") }
       }
   }
   ```

### 6. Release commands: obfuscation, symbols and a pre-release check
1. New `apps/customer/tool/check_release.sh` (bash, `set -euo pipefail`, run from `apps/customer`): fails with a clear message when `android/secrets.properties` or `ios/Flutter/Secrets.xcconfig` lacks a non-empty `MAPS_API_KEY`, when `android/key.properties` is missing, or when `env/prod.json` is missing. It must never print key values.
2. Update the build commands in `apps/customer/README.md` (lines ~142-143) and `docs/customer-app-release.md` (lines ~162-164) to: run `tool/check_release.sh` first, then build with `--obfuscate --split-debug-info=build/symbols` added, then upload Dart symbols with `firebase crashlytics:symbols:upload --app=<Firebase app id> build/symbols` (Android app id `1:264618787416:android:ad3c715399093417c7c02d`, iOS `1:264618787416:ios:cb0f4ba0c34909cec7c02d`). Keep the rest of those docs unchanged. Add one line saying the build/symbols folder must be kept for each release (Crashlytics needs it to read stack traces).

## Out of scope (do not change)
Location error handling, the double `context.pop()` in checkout, `ref.mounted` checks, design tokens, Shorebird, the update prompt. Those are later tasks.

## Done when
- All six sections are implemented, with the tests in sections 2 and 4.
- You list every file you changed, and write `docs/gemini-tasks/G1-stability-pack-notes.md`: what you did per section, anything you were unsure about (especially the Riverpod 3 `AsyncError`-with-previous-value API and the generated l10n files), and anything Claude should check on a device.
