# G39 — Admin app: golden tests, on-device flow test, release setup, store copy

Read `$HOME/.gemini/skills/INDEX.md` first and follow the "always" and Flutter skills. Name the skills you used in the notes file.

You cannot run shell commands. Claude runs analyze, tests and the simulator after you finish. Work only inside this worktree.
Never edit `apps/admin_app/lib/data/api` (generated). Never run a formatter over the whole folder. English only. No AI features.
Do not upload anything to a store and do not add any real key, password or keystore.

## Goal

Make the IronDost Admin app (`apps/admin_app`) ready for its first TestFlight / Play internal build: screen-picture (golden)
tests, an on-device full-flow test, Android upload signing, and the store listing copy. Copy the customer app's patterns
(`apps/customer`) — same tools, same layout — adapted to the admin app.

## 1. Golden tests (write these first; they must fail before the work)

Copy the setup of `apps/customer/test/goldens/golden_helpers.dart` and `apps/customer/dart_test.yaml`:

- Add `alchemist` to `apps/admin_app/pubspec.yaml` dev_dependencies at the same version the customer app uses
  (read `apps/customer/pubspec.yaml`).
- `apps/admin_app/dart_test.yaml` with the `golden` tag.
- `apps/admin_app/test/goldens/golden_helpers.dart`: phone size 390×844, the admin theme, English l10n, fonts loaded
  the same way the customer helper does, fake HTTP via the existing `FakeHttpClientAdapter` in `test/test_helpers.dart`,
  signed-in SUPER_ADMIN user. Fixed clock 10 Dec 2026 10:00 IST so dates never change.
- One golden test file per screen, each tagged `golden`, light theme only:
  1. `sign_in_golden_test.dart` — sign-in screen.
  2. `today_golden_test.dart` — Today with a "Next up · Delivery" card, 2 pickups, 2 at the workshop, needs-attention counts.
  3. `order_detail_golden_test.dart` — an order that is out for delivery, with items, price, Call / Directions, next step.
  4. `orders_golden_test.dart` — orders list with status filter chips and 4 orders.
  5. `more_golden_test.dart` — More tab, every section.
  6. `settings_golden_test.dart` — Settings for SUPER_ADMIN, top of the form.
  Use realistic Hyderabad data (names, localities like Banjara Hills, ₹ amounts in paise in the fake JSON).
- Put the expected images in `apps/admin_app/test/goldens/goldens/` — you cannot create PNGs, so leave that folder
  out; Claude generates them with `--update-goldens` and reviews each picture.
- The normal test run must not run goldens: the CI step becomes `flutter test --exclude-tags golden`, then
  `flutter test --tags golden`, uploading `apps/admin_app/test/goldens/failures/` on failure — copy the customer job in
  `.github/workflows/ci.yml` (job `admin-app`).

## 2. On-device full-flow test

Copy `apps/customer/integration_test/` and `apps/customer/tool/device_tests.sh` into the admin app:

- Add `integration_test: sdk: flutter` to dev_dependencies.
- `apps/admin_app/integration_test/app_test.dart`, against a local IronDost API with dev sign-in
  (`--dart-define=FLAVOR=dev --dart-define=DEV_ADMIN_PHONE=... --dart-define=API_BASE_URL=http://localhost:4010`).
  Flows, in order, each ending on a check of what the screen shows:
  1. Dev sign-in → Today tab shows.
  2. New order tab → pick an existing customer by phone search → add 2 items → book → order detail shows it.
  3. On that order: mark picked up (skip the photo step only if the screen allows it; otherwise use the test photo
     picker override the widget tests use) → at workshop → out for delivery → delivered with cash.
  4. Orders tab → search the order number → status shows Delivered.
  5. Me tab → sign out → sign-in screen shows.
  Use finders by `ValueKey` (the keys already in the screens), never by coordinates.
- `apps/admin_app/tool/device_tests.sh <device-id>` runs it (read the customer script; same flags, admin defines).
- A short "On-device tests" section in `apps/admin_app/README.md` on how to run it.

## 3. Android upload signing

Copy the `key.properties` block from `apps/customer/android/app/build.gradle.kts` into
`apps/admin_app/android/app/build.gradle.kts`: release builds use the upload key when `android/key.properties`
exists, else the debug key. Add `apps/admin_app/android/key.properties.example` (placeholder values only).
`key.properties` and `*.jks` are already in `apps/admin_app/android/.gitignore` — keep it that way.

## 4. Store listing copy

New file `docs/admin-app-release.md`, modelled on `docs/customer-app-release.md` and `docs/play-store-release-flow.md`:

- App name **IronDost Admin**, bundle / package `com.irondost.admin`, version 1.0.0 (1).
- Subtitle (≤30 chars), promotional text, description (≤4000 chars) written for IronDost staff: today's pickups and
  deliveries, order steps with photos and delivery code, cash/UPI at the door, dues, issues, customers, catalogue and
  prices, offers, settings. Plain English, no hype. Say clearly it is for IronDost staff and needs a staff account.
- Keywords, category (Business), age rating answers, privacy answers (what data the app reads: staff phone number,
  customer names/phones/addresses shown to staff, photos taken by staff, crash reports; no tracking, no ads).
- Screenshot list: which 5 screens, from the golden tests, at the store sizes.
- "Review notes" section: App Review needs a working staff sign-in. List it as an owner decision (see below).
- "Only the owner can do" checklist: Apple Developer app record, Play app record, upload key, APNs key in Firebase,
  review sign-in account, TestFlight and internal track testers, press submit.
- Open owner questions, as a list (do not decide them):
  1. Reviewer sign-in: a third staff account just for App Review, or a review-only test phone number?
  2. Apple suggests **unlisted** distribution for apps only a company's own staff can use; public listing may be
     questioned in review. Keep public, or ask Apple for unlisted?

## Tests Claude will run

- `flutter analyze` clean.
- `flutter test --exclude-tags golden` all pass (existing 157 + any new unit tests).
- New golden tests fail before the work (no helper / images), then pass after `--update-goldens` and review.
- `tool/device_tests.sh` on the iPhone 17 simulator against the local API.
- `flutter build appbundle --release` uses the debug key without `key.properties` and does not fail.

## Notes file

Write `docs/gemini-tasks/G39-admin-release-notes.md`: what you did, files, skills used, anything unsure.
