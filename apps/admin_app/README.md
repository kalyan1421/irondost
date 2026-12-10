# IronDost Admin (`apps/admin_app`)

Flutter mobile app for iOS and Android (`com.irondost.admin`, display name **IronDost Admin**).

Built for IronDost staff (`ADMIN` and `SUPER_ADMIN` accounts only; no delivery-partner, cash-handover, or dispatch screens):

- **Authentication**: Email + password custom-token sign-in via Firebase (`/v1/auth/admin-login` → `FirebaseAuth.signInWithCustomToken` → `/v1/auth/session` with `app: ADMIN`), plus a dev-only phone bypass (`dev:<+91phone>`) when running locally without Firebase.
- **Five primary tabs**: Today (`/today`), Orders (`/orders`), New order (`/new`), More (`/more`), and Me (`/me`).
- **More sections (16)**: Customers, Payments, Dues, Issues, Catalogue and prices, Promotions, Banners, Campaigns, Referrals, Insights, Outside area, Notification log, Settings, Staff, App versions, and Audit log.
- **Live updates & push**: Socket.IO admin room (`/v1/realtime`, `order.updated` and `issue.updated`) while signed in and in the foreground, plus post-sign-in FCM registration (`/v1/me/devices`) and `/orders/:id` notification deep-linking when Firebase is enabled.
- **Language**: English only (`lib/l10n/app_en.arb`).
- **Design system**: Shared IronDost brand tokens (`ink`, `royal`, `sky`, `sun`) with light and dark themes.

## Build-time Configuration (`--dart-define`)

`lib/app/env.dart` reads four `--dart-define` values:

| Define | Default | Values / Notes |
|---|---|---|
| `FLAVOR` | `dev` | `dev`, `staging`, or `prod` |
| `API_BASE_URL` | `http://localhost:4000` | Base URL of the IronDost API (no trailing slash) |
| `FIREBASE_ENABLED` | `false` | Set `true` after `flutterfire configure` generates `lib/firebase_options.dart` |
| `DEV_ADMIN_PHONE` | `""` | Optional `+91…` phone pre-filled in the dev-only **Dev sign-in** section |

Release builds enforce a startup safety check (`AppEnv.releaseProblem`): a release binary refuses to boot unless `FLAVOR=prod`, `API_BASE_URL` is a non-local `https://` URL, and `FIREBASE_ENABLED=true`.

## Run Each Flavor

First fetch packages and generate localization bindings:

```bash
cd apps/admin_app
flutter pub get
flutter gen-l10n
```

### Dev (local API without Firebase)

When the local API runs with `AUTH_DEV_BYPASS=true`, the `/sign-in` screen exposes a **Dev sign-in** card (`AppEnv.isDev` only) that sends `Authorization: Bearer dev:<+91phone>` and persists it in `flutter_secure_storage`.

iOS simulator or physical device on localhost/port-forwarding:

```bash
flutter run \
  --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://localhost:4000 \
  --dart-define=DEV_ADMIN_PHONE=+919876543210
```

Android emulator (reaches host machine via `10.0.2.2`):

```bash
flutter run \
  --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://10.0.2.2:4000 \
  --dart-define=DEV_ADMIN_PHONE=+919876543210
```

### Configuring Firebase (`flutterfire configure`)

`lib/firebase_options.dart` is checked in as a placeholder that throws `UnsupportedError('Run flutterfire configure for com.irondost.admin')` until the Firebase apps for `com.irondost.admin` are registered. Until then, keep `FIREBASE_ENABLED=false` (its default): email/password sign-in displays a clear build notice and dev sign-in works normally.

Once the Firebase iOS and Android apps are registered:

1. Run `flutterfire configure` inside `apps/admin_app` to generate the real `lib/firebase_options.dart`, `android/app/google-services.json`, and `ios/Runner/GoogleService-Info.plist`.
2. Pass `--dart-define=FIREBASE_ENABLED=true` to enable email/password sign-in, Crashlytics crash reporting, and FCM push notifications.

### Staging

```bash
flutter run \
  --dart-define=FLAVOR=staging \
  --dart-define=FIREBASE_ENABLED=true \
  --dart-define=API_BASE_URL=https://staging-api.irondost.in
```

### Prod

```bash
flutter run --release \
  --dart-define=FLAVOR=prod \
  --dart-define=FIREBASE_ENABLED=true \
  --dart-define=API_BASE_URL=https://api.irondost.in
```

## Static Analysis and Tests

Run from `apps/admin_app`:

```bash
flutter gen-l10n
flutter analyze
flutter test --exclude-tags golden
flutter test --tags golden
```

## On-device tests

`integration_test/app_test.dart` runs five end-to-end staff flows on a real simulator or device against a local IronDost API:

1. Dev sign-in → Today tab loads.
2. New order tab → search existing customer by phone → add 2 items → book → Order detail shows the new order.
3. On that order → mark picked up (with photo upload) → at workshop → out for delivery → delivered with cash.
4. Orders tab → search the order number → status shows Delivered.
5. Me tab → sign out → Sign-in screen shows.

Prerequisites:

1. Start `apps/api` locally on port `4010` with `AUTH_DEV_BYPASS=true` and seeded admin + catalogue data (`SEED_SUPER_ADMIN_PHONE=+919000000000` by default).
2. Pick a booted iOS simulator UDID or connected Android device ID from `flutter devices`.

Run from `apps/admin_app`:

```bash
bash tool/device_tests.sh <device-id>
```

Override `API_BASE_URL` or `DEV_ADMIN_PHONE` via environment variables (or pass a `--dart-define-from-file` JSON path as the optional second argument):

```bash
DEV_ADMIN_PHONE=+919000000000 API_BASE_URL=http://localhost:4010 bash tool/device_tests.sh <device-id>
```
