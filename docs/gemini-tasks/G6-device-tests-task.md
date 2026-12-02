# Task G6: on-device tests for the customer app (`apps/customer`)

Branch `gemini/device-tests`, worktree `Code/irondost-g6`. Coder: Gemini. Reviewer: Claude. Ships in 2.4.

Why: 905 widget tests run in a fake environment, but nothing drives the real app on a phone or simulator against a real API. The full audit (1 Dec) listed this as the biggest test gap. Claude will run these tests on the iOS simulator and an Android phone against a local API.

## Rules (read carefully)
- Edit files ONLY inside this worktree, under `apps/customer/` plus your notes file in `docs/gemini-tasks/`. You cannot run shell commands; Claude runs them and sends you failures.
- Flutter 3 / Dart 3.13, Riverpod 3, go_router 18. You may add ONE dev dependency: `integration_test: sdk: flutter` in `pubspec.yaml` (under `dev_dependencies`, next to `flutter_test`). No other packages.
- Do not change app behaviour in `lib/`, except adding `Key`s or `Semantics` labels a test needs. List every `lib/` change in your notes with the reason.
- Brand name is "IronDost" only.

## How the app runs for these tests
- Claude runs a local API (`apps/api`) with `AUTH_DEV_BYPASS=true` on `http://localhost:4010` (the Android phone reaches it through `adb reverse`), with the December rate card loaded and a service area around LB Nagar (pincode 500074, hub 17.3466, 78.5504, 6 km).
- The app is started with `--dart-define-from-file` holding `FLAVOR=dev`, `API_BASE_URL=http://localhost:4010`, `AUTH_MODE=dev`, `MAPS_ENABLED=true`. Read `lib/app/env.dart` and the sign-in code (`lib/features/auth/`) to see how dev sign-in works: with `AUTH_MODE=dev` the app sends a `dev:<phone>` token to the API instead of a Firebase OTP.
- Each test run must use a **new** phone number so runs don't collide: build it from the clock, e.g. `+9190000` + the last 5 digits of `DateTime.now().millisecondsSinceEpoch`.

## Changes required

### 1. Test files (new folder `apps/customer/integration_test/`)
- `app_test.dart` with `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` and the flows below as separate `testWidgets`, each starting the real app the way `lib/main.dart` does (reuse a helper in `integration_test/helpers.dart`; if `main()` cannot be called twice, give each flow its own fresh start through a small `bootApp(tester)` helper that pumps `IronDostApp` with real providers, and explain your choice in the notes).
- Use `find.text`, `find.byKey`, `find.bySemanticsLabel`; wait for network with a `pumpUntil(tester, finder, timeout: 20s)` helper (loop `pump(100ms)` until the finder matches or time runs out, then fail with a clear message). Never use a bare `pumpAndSettle` after a network call; the map and animations may never settle.
- English strings: read them from `lib/l10n/app_en.arb` keys via `lookupAppLocalizations(const Locale('en'))` so tests don't hard-code copy.

Flows:
1. **Sign up and onboarding:** new number → name step → add an address. If the map pin step is hard to drive, use the typed-address path if one exists; otherwise add a `Key` to the map's confirm button and confirm the default pin, then fill house number and pincode 500074. Ends on Home with the address shown.
2. **Book with cash:** from Home open Dry Cleaning, add Shirt and Trousers, Review basket (expect the ₹30 travel charge line), choose pickup time (first open slot), checkout, pick Cash on delivery, Place order. Expect the "Pickup booked" screen with an order number.
3. **Track and cancel:** open the order from the confirmation, expect "Booked" as step 1, cancel it with a reason, expect the cancelled state.
4. **Telugu:** Profile → Language → తెలుగు; Home shows the Telugu title for "Everything for your clothes" (from `app_te.arb`); switch back to English.
5. **Sign out and back in** with the same number: Home shows the saved address again.

### 2. A runner script (new `apps/customer/tool/device_tests.sh`)
`set -euo pipefail`. Usage: `tool/device_tests.sh <device-id> <env-json>`. Runs `flutter test integration_test/app_test.dart -d "$1" --dart-define-from-file="$2"`. Before that, if the device id is not an iOS simulator (no `-` in a UUID shape) and `adb` is on the PATH, run `adb -s "$1" reverse tcp:4010 tcp:4010`. Print a one-line hint if the API at `http://localhost:4010/v1/config` does not answer (use `curl -sf`).

### 3. Docs
- `apps/customer/README.md`: a short "On-device tests" section: start the local API, load the rate card, set the service area, run the script on a simulator and on an Android phone.
- `docs/gemini-tasks/G6-device-tests-notes.md`: what you built, every `lib/` change, and what Claude should run first.

## Done when
`flutter analyze` is clean, the 905 widget tests still pass, and Claude can run `tool/device_tests.sh` on the iOS simulator and an Android phone with all five flows passing.
