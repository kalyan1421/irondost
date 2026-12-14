# IronDost customer app

Flutter app for iOS (`com.irondost.customer`) and Android (`com.irondost.customer`,
a new Play listing). Plan, screens and API mapping: [docs/customer-app-plan.md](../../docs/customer-app-plan.md).

## Run it locally

1. Start the API (`pnpm --filter @laundry/api dev`); it must run with `AUTH_DEV_BYPASS=true`.
2. Run the app with dev sign-in, which skips Firebase SMS: any 6-digit code works, and `000000`
   behaves like a wrong code.

```bash
flutter run --dart-define-from-file=env/dev.json
```

On the Android emulator the API is at `10.0.2.2`:

```bash
flutter run --dart-define-from-file=env/dev-android.json
```

Real SMS codes through the `irondost-app` Firebase project need Phone sign-in enabled in the
Firebase console, and an API started with that project's service account
(`FIREBASE_SERVICE_ACCOUNT_BASE64`):

```bash
flutter run --dart-define-from-file=env/dev-firebase.json
```

| Setting | Meaning |
|---|---|
| `API_BASE_URL` | IronDost API, no trailing slash |
| `AUTH_MODE` | `firebase` (real SMS) or `dev` (`dev:<phone>` tokens) |
| `FLAVOR` | `dev`, `staging` or `prod` |

## Sign in with Apple, Google, and the mobile number

On iPhone, the welcome and mobile-number screens offer **Sign in with Apple** first and **Continue with Google** below it (meeting
App Store rule 4.8); on Android, they offer **Continue with Google**. A Google or Apple customer is signed up on the first use, with
any name and email shared by the provider (Apple lets the customer hide their email, and if no name is present the existing name
screen asks for it), and has **no mobile number yet**. They can browse, build a basket and pick times. The first time they book (or
from Account → Add mobile number) the app asks them to type a number our team can call. **There is no SMS code**: the app sends it
with `PATCH /v1/me { phone }` and the API stores it in `users.contact_phone`, kept apart from the unique, verified `users.phone`
that signs people in, so a mistyped number can never take over someone else's login. The number can be corrected later (checkout →
Change, or Edit profile); `phoneVerified` in the user record says whether it signs the customer in. `POST /v1/orders` answers
`PHONE_REQUIRED` until a number is there. A customer who signed in with a phone code keeps that verified number, which cannot be
swapped here (`PHONE_VERIFIED`). Accounts are never merged by email: an Apple sign-in and a Google sign-in with the same email stay
separate accounts.

In dev mode (`AUTH_MODE=dev`) the Google button signs in as `dev.customer@example.com` (token `dev-google:<email>`) and the Apple
button signs in as `dev.apple@example.com` (token `dev-apple:<email>`), so both flows work against a local API with
`AUTH_DEV_BYPASS=true`.

The social sign-in buttons show a friendly message instead of crashing when a build is not yet configured. To set them up:

1. **Firebase console** → project `irondost-app`:
   - Firebase → Authentication → Sign-in method → **Google** → Enable (pick a support email) → Save.
   - Firebase → Authentication → Sign-in method → Apple → Enable (no Services ID needed for the iOS app).
2. **iOS (`com.irondost.customer`).**
   - **Apple:** `ios/Runner/Runner.entitlements` declares `com.apple.developer.applesignin` (`Default`). Make sure the
     `com.irondost.customer` App ID in Apple Developer (or Xcode automatic signing) has the **Sign in with Apple** capability on.
   - **Google:** Project settings → Your apps → the iOS app (`com.irondost.customer`) → download the new `GoogleService-Info.plist`
     and replace `ios/Runner/GoogleService-Info.plist`; it now contains `CLIENT_ID` and `REVERSED_CLIENT_ID`. Then:
     - put the `CLIENT_ID` into the `ios` options in `lib/firebase_options.dart` as `iosClientId` (or run `flutterfire configure`);
       the app does not call Google on iOS until it is there;
     - in `ios/Runner/Info.plist` add a **second** entry to `CFBundleURLTypes` (keep the existing Firebase one) whose
       `CFBundleURLSchemes` holds the `REVERSED_CLIENT_ID` value. Without this scheme the Google SDK ends the app when sign-in starts.
3. **Android (`com.irondost.customer`).** Add the SHA-1 and SHA-256 fingerprints of the debug key
   (`cd android && ./gradlew signingReport`), the upload key, and the **Play App Signing** key (Play Console → App integrity)
   under Project settings → Your apps → Android; then download the new `google-services.json` into `android/app/`. Its
   `oauth_client` entries make the Google Services plugin generate `default_web_client_id`, which Google sign-in uses.
4. Rebuild the app (`2.4.3+114` or later, since `sign_in_with_apple` and the entitlement require a store build rather than a
   Shorebird patch). The API accepts Firebase `google.com` and `apple.com` ID tokens from this project.

## Maps and location

Pickup addresses are chosen on a map with a fixed centre pin (Google Maps SDK). Search and "use my
current location" use the phone's own geocoder, so they need no key.

The map needs a Google Maps Platform key with **Maps SDK for iOS** and **Maps SDK for Android** enabled.
The auto-created Firebase keys in `GoogleService-Info.plist` / `google-services.json` are not Maps keys.

1. Put the iOS key in `ios/Flutter/Secrets.xcconfig` (see the `.example`) and the Android key in
   `android/secrets.properties`. Both files are gitignored.
2. Run with `--dart-define-from-file=env/dev-maps.json` (`MAPS_ENABLED=true`).

Without `MAPS_ENABLED` the pin screen shows search and current location only, and everything else works.

On the iOS simulator set a location first: `xcrun simctl location booted set 17.4126,78.4482`.

## Booking

Home → catalogue (one tab per service, search) → basket (server quote, promo codes) → pickup and delivery
time → checkout → confirmation. The basket is saved on the phone (`shared_preferences`), prices and totals
always come from the API (`POST /v1/orders/quote`), and placing an order sends an `Idempotency-Key`, so a retry
after a timeout can never become a second order.

Orders are only taken from an address inside the service area; Home blocks the Book button otherwise.

## Online payments (Razorpay)

Choosing "Pay online" places the order, then opens Razorpay Checkout (`razorpay_flutter`). The server creates the
Razorpay order and checks the signature the SDK returns; the app never decides a payment succeeded. If the answer
to the check is lost, the app asks for the order until the webhook has marked it paid, and says "We're still
confirming" rather than asking the customer to pay twice. After a failed payment the customer can try again or
switch the order to cash on delivery (`POST /v1/orders/{id}/pay-on-delivery`).

Test mode needs `RAZORPAY_KEY_ID` and `RAZORPAY_KEY_SECRET` (a `rzp_test_` pair) in `apps/api/.env`. In Razorpay's
test window use card `4100 2800 0000 1007`, any CVV, expiry 12/26 (the demo bank page then lets you choose
Success or Failure), or UPI `test@razorpay`. The webhook (`RAZORPAY_WEBHOOK_SECRET`) needs a dashboard webhook
pointing at `/v1/webhooks/razorpay` on a public URL; without it, payments are still confirmed by the app's own check.

## Orders, tracking and notifications

- **Orders tab:** Active / Past, a page at a time. An order opens to its status, a five-step timeline, the partner (with a call button),
  what is owed and the bill. `order.updated` over Socket.IO (`/v1/realtime`, only while the app is on screen) refreshes the open order,
  the lists and the inbox, so a status change shows up without pulling to refresh.
- **Change pickup time** is offered until the clothes are picked up, and up to twice per order (the API decides: `canReschedule`, `reschedulesRemaining`
  on the order). It opens the booking's own time picker on the order's windows, keeps the delivery time while it is still allowed after the new
  pickup, asks for a confirmation, and sends `POST /v1/orders/{id}/reschedule` with an `Idempotency-Key` (reused when the same change is retried).
  A partner who had accepted the pickup is released by the API and the order goes back to Finding a partner.
- **Cancel** is offered until the clothes are picked up. **Pay what's due** opens the same Razorpay flow in "due" mode and ends on a
  receipt. Cancelling a paid order does not refund by itself: staff refund from the admin order page, and are notified (`refund_needed`).
- **Notifications:** the bell on Home opens the inbox (`GET /v1/me/notifications`). After the first booking the app explains why it wants
  to send notifications, then shows the system prompt. A push that arrives while the app is open is a banner; tapping one opens its order.
  Android channels (`order_updates`, `offers`) are created at start.

To try live updates locally, move an order along as staff with the dev admin token (`dev:+919000000000`):
`POST /v1/admin/orders/{id}/assign` (leg `PICKUP`, a driver id), then `POST /v1/admin/orders/{id}/status`
(`PICKED_UP`, `PROCESSING`, `READY_FOR_DELIVERY`, …).

On the iOS simulator a push can be tried with `xcrun simctl push booted com.irondost.customer payload.json`
(include `"gcm.message_id"` and `orderId`/`type` fields next to `aps`).

## Account

The Account tab shows who is signed in, saved addresses, notifications, Help and support, the three policies (Terms, Privacy, Cancellation
and refunds, drafted from the old app and kept in `features/account/legal_content.dart`), Log out and Delete account.

- **Edit profile** changes name and email. The mobile number signs the customer in, so it is read only.
- **Log out** stops this phone getting push and signs out.
- **Delete account** revokes the Apple token first when the customer signed in with Apple (getting a fresh authorization code with
  `SignInWithApple.getAppleIDCredential` and calling `FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code)`, as App Store
  rules require; cancelling the Apple prompt aborts without deleting), then calls `DELETE /v1/me` and signs this phone out. The API
  refuses with `ACTIVE_ORDERS` while orders are in progress; the sheet then says how many and leads to Orders. A failed deletion
  never signs the customer out.

## Release

See `docs/customer-app-release.md`: signing, production settings, store listing, privacy answers and the pre-submit checklist.
Store screenshots are in `store/`. Start from `env/prod.example.json`, run `tool/check_release.sh` first, build with obfuscation,
and upload the Dart symbols to Crashlytics:

```bash
# Android
tool/check_release.sh
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json
firebase crashlytics:symbols:upload --app=1:264618787416:android:ad3c715399093417c7c02d build/symbols

# iOS
tool/check_release.sh
flutter build ipa --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json
firebase crashlytics:symbols:upload --app=1:264618787416:ios:cb0f4ba0c34909cec7c02d build/symbols
```

Keep the `build/symbols` folder for each release (Crashlytics needs it to read stack traces).

## Offline

`lib/data/reachability.dart` learns from real requests whether the API can be reached: a connection failure or timeout means no,
any answer (even an error) means yes. While no, the tabs show "You're offline" above the tab bar with a Retry button, and when
the API answers again the catalogue, offers, notifications and orders reload by themselves. Screens that never loaded keep their own
"Couldn't load" state with Try again.

## Accessibility

`test/a11y/accessibility_test.dart` draws every screen in light and dark, at normal text and at 200%. At normal size it checks tap
targets (Android and iOS), labels and text contrast; at 200% it fails on any overflow. Keep new screens in that file. Layouts that
would not fit at large text change shape (the cart bar stacks, long values wrap, short sheets scroll) rather than clip.

## Push notifications (iOS)

`ios/Runner/Runner.entitlements` enables push. For a device or App Store build you also need:

- an App ID `com.irondost.customer` with Push Notifications enabled (Xcode creates it with automatic signing),
- an APNs auth key (.p8) uploaded in Firebase console → Project settings → Cloud Messaging → `irondost-app`.

## Code layout

```
lib/
  app/       env, routes, redirect rules (pure, unit-tested), router, MaterialApp
  design/    tokens.g.dart (generated), theme.dart, widgets/ (IdButton, IdTextField, OtpInput, StateView, StatusChip, cards)
  data/      api/ (generated client), api_client.dart (Dio + auth), api_failure.dart
  core/      phone, money, version, order status copy
  features/  auth, startup, system screens, shell, home, addresses, catalogue, basket, schedule, checkout,
             payment, orders, notifications, realtime, offers, account, push, support
```

## Generated code

| What | Source | Command |
|---|---|---|
| API client `lib/data/api` | `packages/contracts/openapi.json` (run `pnpm openapi` in `apps/api` first) | `dart run swagger_parser && dart run build_runner build -d` |
| Design tokens `lib/design/tokens.g.dart` | `packages/design-tokens/tokens.json` | `dart run tool/gen_tokens.dart` |
| Launcher icons | `packages/brand/icons` | `dart run flutter_launcher_icons` |
| Firebase options | `irondost-app` project | `flutterfire configure --project=irondost-app` |

## Checks

```bash
flutter analyze
```

```bash
flutter test
```

## Golden tests

`test/goldens/` checks the main customer screens (Home, Order detail, Basket, Checkout, Account and Sign-in) in light and
dark, with Telugu and a compact `320×640` `@ 1.3×` Home check alongside `390×844`. Stored images live under
`test/goldens/goldens/ci/` and are Alchemist **CI goldens** (blocks for text, shadows disabled) so macOS and the Linux CI
runner produce identical pixels.

Run only the golden tests (CI runs unit and widget tests separately with `flutter test --exclude-tags golden --coverage`):

```bash
flutter test --tags golden
```

After an intended UI change, update the stored CI goldens and review the image diffs before committing:

```bash
flutter test --tags golden --update-goldens
```

Failed comparisons write diff images to `test/goldens/failures/` (git-ignored locally and uploaded as an artifact in CI).

## On-device tests

`integration_test/app_test.dart` drives the real app on a simulator or phone against a local API, in five flows that
build on each other: sign up and add an address, book Dry Cleaning with cash on delivery, track and cancel that order,
switch to Telugu and back, sign out and back in. Each run signs up a new customer (`+9190000` and five digits from the
clock) and leaves that customer and a cancelled order in the local database. Never point it at a shared API.

1. Start the local API on port 4010 with dev sign-in (from `apps/api`, with `DATABASE_URL` on your local Postgres):

   ```bash
   AUTH_DEV_BYPASS=true PORT=4010 pnpm dev
   ```

2. Load the rate card (the flows book Dry Cleaning `Shirt / T-shirt` and `Trousers / Jeans`):

   ```bash
   node scripts/rate-card-sql.mjs prisma/catalogue/2026-12-rate-card.json > /tmp/rate-card.sql
   psql "$DATABASE_URL" -f /tmp/rate-card.sql
   ```

3. Set the service area around the LB Nagar hub (the tests put the phone there):

   ```bash
   psql "$DATABASE_URL" -c "update business_settings set service_center_latitude = 17.346688,
     service_center_longitude = 78.550438, service_radius_km = 6, service_pincodes = '{500074}'"
   ```

   Check it with `curl -sf http://localhost:4010/v1/config`.

4. Make an env file, e.g. `env/device-tests.json` (git-ignored if you like; it holds no secrets):

   ```json
   {"FLAVOR": "dev", "API_BASE_URL": "http://localhost:4010", "AUTH_MODE": "dev", "MAPS_ENABLED": "true"}
   ```

5. Run the flows. On an iOS simulator (its UDID from `flutter devices`):

   ```bash
   tool/device_tests.sh 0D9DD623-XXXX-XXXX-XXXX-XXXXXXXXXXXX env/device-tests.json
   ```

   On an Android phone (USB or `adb` over Wi-Fi), the script first runs `adb reverse tcp:4010 tcp:4010` so the phone
   reaches the Mac's `localhost:4010`:

   ```bash
   tool/device_tests.sh 192.168.1.20:5555 env/device-tests.json
   ```

   `flutter test` installs a debug build of the app over whatever is on the device, so use a test phone, not one
   with the store app you rely on. `MAPS_ENABLED=true` needs the Maps key in `ios/Flutter/Secrets.xcconfig` or
   `android/secrets.properties`.

Flow 1 starts from a clean slate: it clears the app's saved settings and sign-in on the device (the iOS keychain
survives reinstalling, so the app would otherwise still be signed in, in its last language).

Flow 1 sends the name step's real `"phone": null`, so it fails if the API bug fixed in #26 (PATCH /v1/me answered 500)
ever comes back. Against an API older than #26, add `"G6_NULL_PHONE_WORKAROUND": "true"` to the env file.

The phone's location is the one thing replaced: the flows answer "where am I" with the hub, because the system
location prompt is native UI a Flutter test cannot tap. A failed step says what it waited for and lists the text that
was on screen instead.
