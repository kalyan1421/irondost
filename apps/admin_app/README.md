# IronDost Admin (`apps/admin_app`)

Flutter mobile app for iOS and Android (`com.irondost.admin`, display name **IronDost Admin**).

Built for IronDost administrators (single admin role; no delivery-partner, cash-handover, or dispatch screens):

- **Five primary tabs**: Today (`/today`), Orders (`/orders`), New order (`/new`), More (`/more`), and Me (`/me`).
- **More sections (16)**: Customers, Payments, Dues, Issues, Catalogue and prices, Promotions, Banners, Campaigns, Referrals, Insights, Outside area, Notification log, Settings, Staff, App versions, and Audit log.
- **Language**: English only.
- **Design system**: Shared IronDost brand tokens (`ink`, `royal`, `sky`, `sun`) with light and dark themes.

## Build-time Configuration (`--dart-define`)

`lib/app/env.dart` reads two `--dart-define` values:

| Define | Default | Values / Notes |
|---|---|---|
| `FLAVOR` | `dev` | `dev`, `staging`, or `prod` |
| `API_BASE_URL` | `http://localhost:4000` | Base URL of the IronDost API (no trailing slash) |

Release builds enforce a startup safety check (`AppEnv.releaseProblem`): a release binary refuses to boot unless `FLAVOR=prod` and `API_BASE_URL` is a non-local `https://` URL.

## Run Each Flavor

First fetch packages and generate localization bindings:

```bash
cd apps/admin_app
flutter pub get
flutter gen-l10n
```

### Dev (local API)

iOS simulator or physical device on localhost/port-forwarding:

```bash
flutter run \
  --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://localhost:4000
```

Android emulator (reaches host machine via `10.0.2.2`):

```bash
flutter run \
  --dart-define=FLAVOR=dev \
  --dart-define=API_BASE_URL=http://10.0.2.2:4000
```

### Staging

```bash
flutter run \
  --dart-define=FLAVOR=staging \
  --dart-define=API_BASE_URL=https://staging-api.irondost.in
```

### Prod

```bash
flutter run --release \
  --dart-define=FLAVOR=prod \
  --dart-define=API_BASE_URL=https://api.irondost.in
```

## Static Analysis and Tests

Run from `apps/admin_app`:

```bash
flutter gen-l10n
flutter analyze
flutter test
```
