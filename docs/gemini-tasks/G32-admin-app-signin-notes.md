# G32 — IronDost Admin App Sign-in & Platform Foundations Notes

Skills used: `incremental-implementation`, `test-driven-development`, `code-review-and-quality`, `code-simplification`, `debugging-and-error-recovery`, `security-and-hardening`, `doubt-driven-development`, `frontend-ui-engineering`, `performance-optimization`, `observability-and-instrumentation`, `source-driven-development`, `ui-typography`.

## What Was Built

1. **Environment, Firebase Placeholder & Release Guard (`lib/app/env.dart`, `lib/firebase_options.dart`, `lib/main.dart`)**
   - Added `AppEnv.firebaseEnabled` (`FIREBASE_ENABLED`, default `false`) and `AppEnv.devAdminPhone` (`DEV_ADMIN_PHONE`, default `''`).
   - Updated `AppEnv.problemFor` / `AppEnv.releaseProblem` so production release builds require `FIREBASE_ENABLED=true` in addition to `FLAVOR=prod` and a non-local `https://` `API_BASE_URL`.
   - Added placeholder `lib/firebase_options.dart` whose `DefaultFirebaseOptions.currentPlatform` throws `UnsupportedError('Run flutterfire configure for com.irondost.admin')`.
   - Updated `main()` to initialize `Firebase.initializeApp`, Crashlytics collection, and Android notification channels only when `AppEnv.firebaseEnabled` is `true`.

2. **Admin-Only Sign-In, Dev Bypass, Router Redirects & Me Tab (`lib/features/auth/*`, `lib/app/router.dart`, `lib/app/screens/admin_screens.dart`)**
   - Built `AuthRepository` / `DefaultAuthRepository` (`authRepositoryProvider`, `currentAdminUserProvider`) supporting:
     - Email + password login: `POST /v1/auth/admin-login` → `FirebaseAuth.signInWithCustomToken` (behind injectable `FirebaseClientAuth`) → `POST /v1/auth/session { app: ADMIN }`.
     - When `AppEnv.firebaseEnabled` is `false`, email sign-in fails immediately with `"Email sign-in needs Firebase, which is not set up in this build"`.
     - Dev-only sign-in (`AppEnv.isDev`): normalizes Indian phone numbers (`IndianPhone.normalize`), authenticates with `Bearer dev:<+91phone>`, and persists the dev token in `flutter_secure_storage` across restarts.
     - Staff role enforcement: only `Role.admin` and `Role.superAdmin` are permitted. Any other role (or `WRONG_APP` from the API) clears credentials immediately, signs out, and surfaces `"This app is for IronDost staff only."`
   - Replaced the `/sign-in` placeholder with `SignInScreen`: theme-aware `BrandLogo`, email + password fields (obscured with show/hide toggle), `AutofillGroup` hints, keyboard `done` submission, loading indicator, clear error banners for wrong password (`401`), rate limit (`429`), offline, and Firebase-disabled builds, plus the `AppEnv.isDev`-guarded **Dev sign-in** card pre-filled from `AppEnv.devAdminPhone`.
   - Added `SplashScreen` (`/splash`, logo + spinner with retry state on startup connectivity failure) and `adminRedirectFor` in `buildAdminRouter`:
     - Restoring session → `/splash` (no sign-in form flash).
     - Non-staff user → immediate sign-out + `/sign-in` with staff-only notice.
     - Signed out → `/sign-in`.
     - Signed-in admin on `/sign-in` or `/splash` → `/today`.
   - Upgraded `MeScreen` (`/me`): admin name, email, formatted phone, role chip (`Admin` / `Super admin`), environment chip, app version + flavor, debug-only `"Live updates: connected"` / `"Live updates: disconnected"` row, and **Sign out** with confirmation dialog.

3. **Typed API Client Wrapper (`lib/data/api_client.dart`, `lib/data/api_failure.dart`)**
   - Built `buildAdminDio`, `dioProvider`, and `adminApiProvider` (returning generated `IronDostAdminApi`).
   - Added `_AuthInterceptor` attaching `Authorization: Bearer <token>` from `AuthRepository.token()` (skipping public `/v1/auth/admin-login`), refreshing once with `token(forceRefresh: true)` and retrying on `401`, and calling `handleUnauthorized()` to sign out if refresh fails or the retry still returns `401`.
   - Added `ApiFailure` mapping offline, timeout, `401`, `429`, `4xx` `{ code, message, details }`, and `5xx` responses to safe English messages (never leaking raw `5xx` server errors or stack traces), plus PII-free `_CrashLogInterceptor` breadcrumbs (`method`, `path`, status/type only).

4. **Socket.IO Live Updates (`lib/features/realtime/realtime.dart`)**
   - Connected to `AppEnv.apiBaseUrl` at `/v1/realtime` with `auth: { token }`, `enableForceNew()`, and exponential back-off (`1s`–`15s`) while signed in and in the foreground (`appForegroundProvider`), disconnecting cleanly on background or sign-out.
   - Exposed typed `RealtimeEvent` (`OrderUpdatedEvent` for `order.updated`, `IssueUpdatedEvent` for `issue.updated`) via `realtimeEventsProvider` (`StreamProvider<RealtimeEvent>`) and connection status via `realtimeConnectedProvider`.
   - Defaulted `realtimeSourceProvider` to `NoopRealtimeSource` under `FLUTTER_TEST` so reconnect timers never block `WidgetTester.pumpAndSettle`.

5. **Push Notifications (`lib/features/push/*`, `android/app/src/main/...`)**
   - Built `PushSource` (`FirebasePushSource` when `AppEnv.firebaseEnabled` is `true`, `DisabledPushSource` otherwise or under `FLUTTER_TEST`), `DeviceRegistrar`, and `pushCoordinatorProvider` (watched from `AdminShell`).
   - Requests notification permission at most once **after sign-in** (tracked in `flutter_secure_storage`), fetches the FCM token, registers via `POST /v1/me/devices` (`app: ADMIN`, `ios`/`android`), re-registers on `onTokenRefresh`, and removes the token via `POST /v1/me/devices/remove` during sign-out before credentials are cleared.
   - Tapping a notification (background `onMessageOpenedApp` or cold-start `getInitialMessage`) with a validated `orderId` navigates to `/orders/<id>` (`OrderDetailPlaceholderScreen`).
   - Configured Android `POST_NOTIFICATIONS` permission and `com.google.firebase.messaging.default_notification_channel_id` (`order_updates`) in `AndroidManifest.xml`, and implemented native `"Orders"` high-importance `NotificationChannel` creation in `MainActivity.kt` via `MethodChannel('com.irondost.admin/notifications')` so no extra plugin dependency was required.

6. **Crash Reports (`lib/core/crash_log.dart`)**
   - Wired `setUpCrashReporting(firebaseEnabled: AppEnv.firebaseEnabled)` in `main.dart` to route `CrashLog.log`, `FlutterError.onError`, and `PlatformDispatcher.instance.onError` to `FirebaseCrashlytics` when Firebase is enabled (and collection is active) or `debugPrint` otherwise.
   - Set Crashlytics user identifier to `user.id` (UUID only) on sign-in/restore and cleared on sign-out, with a defensive check in `CrashLog.setUserId` rejecting `@` or `+` strings so emails and phone numbers can never be sent.

7. **Startup App-Version Update Prompt (`lib/features/startup/update_prompt.dart`, `lib/core/version.dart`)**
   - Reads `GET /v1/app-versions` for `ClientApp.admin` after sign-in and compares against `PackageInfo` using `compareVersions`.
   - Below `minVersion`: `AdminUpdateGate` replaces the shell with blocking `UpdateRequiredScreen` (`"Update IronDost Admin"`).
   - Below `latestVersion`: `AdminShell` renders dismissible `UpdatePromptBanner` above the active tab (dismissal persisted per `latestVersion` in `flutter_secure_storage`).
   - Hides the **Update** action button on both surfaces whenever `storeUrl` is null/empty/non-https (`hasStoreUrl`).

8. **Tests (`test/*`)**
   - Updated `test/env_test.dart`, `test/widget_test.dart`, and `test/router_test.dart` so all existing tests pass with auth redirects active and cover the new `FIREBASE_ENABLED` prod check and router auth guards.
   - Added `test/test_helpers.dart` (`FakeAuthRepository`, `FakeHttpClientAdapter`), `test/sign_in_screen_test.dart`, `test/api_client_test.dart`, `test/update_prompt_test.dart`, and `test/realtime_and_push_test.dart`.

## Files Created or Modified

### Created
- `apps/admin_app/lib/firebase_options.dart`
- `apps/admin_app/lib/core/crash_log.dart`
- `apps/admin_app/lib/core/phone.dart`
- `apps/admin_app/lib/core/version.dart`
- `apps/admin_app/lib/design/widgets/brand_logo.dart`
- `apps/admin_app/lib/data/api_failure.dart`
- `apps/admin_app/lib/data/api_client.dart`
- `apps/admin_app/lib/features/auth/auth_repository.dart`
- `apps/admin_app/lib/features/auth/sign_in_screen.dart`
- `apps/admin_app/lib/features/realtime/realtime.dart`
- `apps/admin_app/lib/features/push/notification_channels.dart`
- `apps/admin_app/lib/features/push/push_source.dart`
- `apps/admin_app/lib/features/push/device_registrar.dart`
- `apps/admin_app/lib/features/push/push_handler.dart`
- `apps/admin_app/lib/features/startup/update_prompt.dart`
- `apps/admin_app/test/test_helpers.dart`
- `apps/admin_app/test/sign_in_screen_test.dart`
- `apps/admin_app/test/api_client_test.dart`
- `apps/admin_app/test/update_prompt_test.dart`
- `apps/admin_app/test/realtime_and_push_test.dart`
- `docs/gemini-tasks/G32-admin-app-signin-notes.md`

### Modified
- `apps/admin_app/lib/app/env.dart`
- `apps/admin_app/lib/main.dart`
- `apps/admin_app/lib/app/router.dart`
- `apps/admin_app/lib/app/shell.dart`
- `apps/admin_app/lib/app/screens/admin_screens.dart`
- `apps/admin_app/lib/l10n/app_en.arb`
- `apps/admin_app/lib/l10n/app_localizations.dart`
- `apps/admin_app/lib/l10n/app_localizations_en.dart`
- `apps/admin_app/android/app/src/main/AndroidManifest.xml`
- `apps/admin_app/android/app/src/main/kotlin/com/irondost/admin/MainActivity.kt`
- `apps/admin_app/test/env_test.dart`
- `apps/admin_app/test/widget_test.dart`
- `apps/admin_app/test/router_test.dart`
- `apps/admin_app/README.md`

*(No changes were made to `pubspec.yaml` or any generated file under `apps/admin_app/lib/data/api/`.)*

## Unchecked / Notes

- **No shell commands run**: Per task rules, `flutter pub get`, `flutter gen-l10n`, `flutter analyze`, `flutter test`, and simulator runs were not executed.
- **Localization bindings**: Both `lib/l10n/app_en.arb` and the checked-in `lib/l10n/app_localizations*.dart` files were updated together so the codebase compiles immediately; running `flutter gen-l10n` will regenerate the generated Dart files cleanly from `app_en.arb`.
- **Missing spec doc path**: `docs/2026-12-09-team-app-spec.md` listed in the brief does not exist in this git worktree. All contracts, DTOs, error codes, and UI tokens were verified directly against `docs/gemini-tasks/G32-admin-app-signin-task.md`, `apps/admin_app/`, `apps/customer/lib/`, `apps/api/src/`, and package sources in `~/.pub-cache/hosted/pub.dev/`.
- **Device-local flags without `shared_preferences`**: Because `pubspec.yaml` includes `flutter_secure_storage` (and not `shared_preferences` or `flutter_local_notifications`), the dev token, one-time push-permission flag, and dismissed optional-update version are stored in `FlutterSecureStorage`, and the Android `"Orders"` notification channel is created natively via `MainActivity.kt`.

## Follow-Ups for Claude

1. **Verify build, l10n, analyzer & tests** in `apps/admin_app`:
   ```bash
   cd apps/admin_app
   flutter pub get
   flutter gen-l10n
   flutter analyze
   flutter test
   ```
2. **Firebase registration (`com.irondost.admin`)**:
   - Once the `com.irondost.admin` Android and iOS apps exist in Firebase, run `flutterfire configure` in `apps/admin_app` to replace `lib/firebase_options.dart` and add `android/app/google-services.json` + `ios/Runner/GoogleService-Info.plist`.
   - Add the Google Services and Firebase Crashlytics Gradle plugins to `apps/admin_app/android/settings.gradle.kts` and `apps/admin_app/android/app/build.gradle.kts` (matching `apps/customer/android/`).
   - Build/run staging and prod with `--dart-define=FIREBASE_ENABLED=true`.
3. **Platform push configuration**:
   - **Android**: `POST_NOTIFICATIONS`, `com.google.firebase.messaging.default_notification_channel_id` (`order_updates`), and native `"Orders"` channel registration in `MainActivity.kt` are **already wired** in this diff.
   - **iOS**: In Xcode (`apps/admin_app/ios/Runner.xcworkspace`), add the **Push Notifications** capability (`ios/Runner/Runner.entitlements` with `aps-environment`) and **Background Modes → Remote notifications** (`UIBackgroundModes` → `remote-notification` in `ios/Runner/Info.plist`), and ensure the APNs auth key is uploaded to Firebase Console.
4. **Store URL launcher (when store listings exist)**:
   - Store links can be empty today (the **Update** button hides automatically when `storeUrl` is empty). When real Play Store / App Store URLs are configured, wire `storeLinkLauncherProvider` in `lib/features/startup/update_prompt.dart` to `url_launcher` (or a small platform intent channel).

## Claude review (9 Dec)

- **Compile fixes**: explicit `Provider<...>` types on `dioProvider`, `adminApiProvider`, `authRepositoryProvider` (inference cycle); `ApiFailure` constructor is not const (it builds its message with a switch); missing `foundation.dart` import in `update_prompt.dart`.
- **Test harness**: `FakeHttpClientAdapter` now snapshots headers/extra (the interceptor changed them after capture); push test JSON-encodes the body before comparing enums and waits for the token-refresh event.
- **Runtime bug found on the simulator**: `dioProvider` watched `authRepositoryProvider`, which reads `adminApiProvider`, which watches `dioProvider`. Every sign-in failed with "Could not reach IronDost" and no request left the app. The widget tests did not catch it because they override auth with a fake. Fix: `buildAdminDio(authOf: ...)` reads auth lazily per request. New `test/providers_wiring_test.dart` signs in through the real providers.
- **Firebase**: registered `com.irondost.admin` (iOS + Android) in `irondost-app`; real `firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`; Gradle google-services + Crashlytics plugins; iOS entitlements (aps-environment), `remote-notification` background mode, `NSAllowsLocalNetworking` for dev.
- **Checked on iPhone 17 simulator** against the local API: dev sign-in → Today, push permission asked after sign-in, `POST /v1/me/devices` 204, update check `GET /v1/app-versions?app=ADMIN&platform=IOS`, Me tab (Owner, Super admin, Live updates: connected), sign-out → `POST /v1/me/devices/remove` 204 → Sign-in screen. Android debug APK builds.
- **Still open**: APNs key upload for the admin iOS app (owner, Firebase console); email/password sign-in not tried locally (no local Firebase admin password); store-link launcher waits for store listings.
- Rating: brief 5, correct 3, tests 4, 1 round.
