# G39 — Admin App Release Readiness Notes

## What was done

1. **Golden tests & CI (`apps/admin_app/test/goldens/`, `.github/workflows/ci.yml`)**
   - Added `alchemist: ^0.15.0` and `integration_test` (`sdk: flutter`) to `apps/admin_app/pubspec.yaml` `dev_dependencies`.
   - Added `apps/admin_app/dart_test.yaml` (`tags: golden:`) and ignored `test/goldens/failures/` in `apps/admin_app/.gitignore`.
   - Added `apps/admin_app/test/flutter_test_config.dart` configuring `en_IN` date symbols, Alchemist CI goldens (`CiGoldensConfig(enabled: true)`, `PlatformGoldensConfig(enabled: false)`), and `TolerantGoldenComparator` (modelled on `apps/customer/test/flutter_test_config.dart`).
   - Added `apps/admin_app/test/goldens/golden_helpers.dart` with phone size `390×844` (plus `moreFullPhoneSize = Size(390, 1260)` for the 16-row `MoreScreen` so every section renders without clipping), admin light theme (`plainFont`), English l10n, `flatImageBundle`, `FakeHttpClientAdapter`, signed-in `SUPER_ADMIN` user, and fixed IST clock (`10 Dec 2026 10:00 IST` = `2026-12-10T04:30:00Z`).
   - Added six `@Tags(['golden'])` light-theme golden test suites with realistic Hyderabad customer names, localities (Banjara Hills, Jubilee Hills, Madhapur, Kondapur, Gachibowli), and paise amounts:
     - `sign_in_golden_test.dart`
     - `today_golden_test.dart`
     - `order_detail_golden_test.dart`
     - `orders_golden_test.dart`
     - `more_golden_test.dart`
     - `settings_golden_test.dart`
   - Left `apps/admin_app/test/goldens/goldens/` out as instructed so baseline PNGs can be generated and reviewed via `flutter test --tags golden --update-goldens`.
   - Updated `.github/workflows/ci.yml` (`admin-app` job) to run `flutter test --exclude-tags golden`, then `flutter test --tags golden` (`id: goldens`), and upload `apps/admin_app/test/goldens/failures/` via `actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9` on failure.

2. **On-device full-flow integration test (`apps/admin_app/integration_test/`, `tool/device_tests.sh`)**
   - Added explicit `ValueKey<String>('admin-tab-${tab.name}')` keys on `NavigationDestination` in `lib/app/shell.dart` and `ValueKey<String>('order-detail-back-button')` in `lib/features/order_detail/order_detail_screen.dart` so all navigation in `integration_test` uses `ValueKey` finders (never coordinates).
   - Added `apps/admin_app/integration_test/helpers.dart` and `apps/admin_app/integration_test/app_test.dart` implementing the five sequential flows against a local `AUTH_DEV_BYPASS=true` API on port `4010`:
     1. Dev sign-in → Today tab shows.
     2. New order tab → search existing customer by phone → add 2 items → book → Order detail shows the booked order.
     3. On that order → mark picked up (with bundled PNG photo upload through `/v1/admin/uploads/intake-photos`) → at workshop → ready → out for delivery → delivered with cash (reading the customer's 4-digit delivery code via the customer endpoint).
     4. Orders tab → switch to Done filter & search the order number → status shows Delivered.
     5. Me tab → sign out → Sign-in screen shows.
   - Added `apps/admin_app/tool/device_tests.sh` supporting `tool/device_tests.sh <device-id>` (with `FLAVOR=dev`, `API_BASE_URL=http://localhost:4010`, `DEV_ADMIN_PHONE=+919000000000` defaults, overridable via env vars or an optional second `<env-json>` argument) and documented `"On-device tests"` in `apps/admin_app/README.md`.

3. **Android upload signing (`apps/admin_app/android/`)**
   - Copied the `key.properties` / `upload` `signingConfig` block from `apps/customer/android/app/build.gradle.kts` into `apps/admin_app/android/app/build.gradle.kts`, falling back to `debug` signing when `android/key.properties` is absent.
   - Added `apps/admin_app/android/key.properties.example` with placeholder values only; kept `apps/admin_app/android/.gitignore` (`key.properties`, `**/*.keystore`, `**/*.jks`) intact.

4. **Store release documentation (`docs/admin-app-release.md`)**
   - Wrote `docs/admin-app-release.md` covering identity/version (`IronDost Admin`, `com.irondost.admin`, `1.0.0 (1)`), character-checked store copy (subtitle, promotional text, Play short description, keywords, full description), category (`Business`), age rating, privacy/Data safety table, 5-screen screenshot list mapped to the golden tests at App Store and Play dimensions, review notes, owner-only checklist, and the two undecided open owner questions.

## Files changed

- `.github/workflows/ci.yml`
- `apps/admin_app/.gitignore`
- `apps/admin_app/README.md`
- `apps/admin_app/android/app/build.gradle.kts`
- `apps/admin_app/android/key.properties.example`
- `apps/admin_app/dart_test.yaml`
- `apps/admin_app/integration_test/app_test.dart`
- `apps/admin_app/integration_test/helpers.dart`
- `apps/admin_app/lib/app/shell.dart`
- `apps/admin_app/lib/features/order_detail/order_detail_screen.dart`
- `apps/admin_app/pubspec.yaml`
- `apps/admin_app/test/flutter_test_config.dart`
- `apps/admin_app/test/goldens/golden_helpers.dart`
- `apps/admin_app/test/goldens/more_golden_test.dart`
- `apps/admin_app/test/goldens/order_detail_golden_test.dart`
- `apps/admin_app/test/goldens/orders_golden_test.dart`
- `apps/admin_app/test/goldens/settings_golden_test.dart`
- `apps/admin_app/test/goldens/sign_in_golden_test.dart`
- `apps/admin_app/test/goldens/today_golden_test.dart`
- `apps/admin_app/tool/device_tests.sh`
- `docs/admin-app-release.md`
- `docs/gemini-tasks/G39-admin-release-notes.md`

## Skills used

Skills used: `incremental-implementation`, `test-driven-development`, `code-review-and-quality`, `code-simplification`, `debugging-and-error-recovery`, `security-and-hardening`, `doubt-driven-development`, `frontend-ui-engineering`, `performance-optimization`, `ci-cd-and-automation`, `shipping-and-launch`, `documentation-and-adrs`, `humanizer`, `aso`.

## Notes / items to verify when running shell commands

- **Executable bit on `tool/device_tests.sh`:** Because shell commands could not be run in this session, `apps/admin_app/tool/device_tests.sh` was created with default `0644` permissions; run `chmod +x apps/admin_app/tool/device_tests.sh` before invoking `./tool/device_tests.sh <device-id>` directly (or invoke via `bash tool/device_tests.sh <device-id>`).
- **Golden baseline generation:** Run `flutter pub get && flutter test --tags golden --update-goldens` inside `apps/admin_app` to generate `test/goldens/goldens/ci/*.png` and visually inspect the six rendered golden images (`more_golden_test.dart` uses `390×1260` so all 16 sections across all 4 groups are visible without vertical clipping; the other five use `390×844`).
- **Forward status transitions in Flow 3:** The API state machine requires `PROCESSING` (`At workshop`) → `READY_FOR_DELIVERY` (`Mark ready`) → `OUT_FOR_DELIVERY` (`Mark out for delivery`), so Flow 3 confirms `Mark ready` between `At workshop` and `Out for delivery` before completing cash delivery.

## Claude review (10 Dec 2026)

- Fixed made-up names in Gemini's tests: `AdminRoutes.moreSettings` (route is `/more/settings`), `SignInScreen(isDevFlavor:)`, `settingsControllerGet` (real: `adminControllerGetSettings`).
- **Real bug found by the on-device run and fixed:** the live-updates status provider refreshed itself from a listener while Riverpod was disposing the old connection on sign-out ("Cannot use Ref … inside life-cycles"). The refresh now waits a microtask and checks `ref.mounted`. New widget test in `test/realtime_and_push_test.dart` failed before the fix and passes after.
- On-device test fixes: dev builds sign in by themselves, so flow 1 accepts either the sign-in form or Today; an old message bar covered the pinned confirm button because the test draws frames only now and then, so tap helpers clear message bars first.
- Goldens generated with `--update-goldens` and reviewed (CI style: text as blocks; no overflow). Store screenshots must come from the simulator, as the doc says.
- Result: analyze clean, 158 tests + 6 goldens pass, `tool/device_tests.sh` 5/5 on iPhone 17 against the local API, `flutter build appbundle --release` builds with the debug key when there is no `key.properties`.
