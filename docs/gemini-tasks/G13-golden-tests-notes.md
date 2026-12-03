# G13 Golden Tests Notes

## Golden tests and screens covered

All golden tests live under `apps/customer/test/goldens/`, are tagged `@Tags(['golden'])` (declared in `apps/customer/dart_test.yaml`), and compare **Alchemist CI goldens only** (`PlatformGoldensConfig(enabled: false)`, `CiGoldensConfig(enabled: true)` in `apps/customer/test/flutter_test_config.dart`). Each test file produces one side-by-side image under `apps/customer/test/goldens/goldens/ci/`:

| Test file | Output image (`test/goldens/goldens/ci/`) | Screen & fixture state | Variants | Viewport & text scale |
| --- | --- | --- | --- | --- |
| `home_golden_test.dart` | `home.png` | `HomeScreen` — signed in, primary serviceable address, 1 unread notification, 1 active `PROCESSING` order, 4-service catalogue with Popular prices | Light, Dark, Telugu Light, Telugu Dark | `390×844` @ `1.0×` |
| `home_compact_golden_test.dart` | `home_compact.png` | `HomeScreen` — same signed-in fixture state on narrow/short viewport | Light, Dark | `320×640` @ `1.3×` |
| `order_detail_in_progress_golden_test.dart` | `order_detail_in_progress.png` | `OrderDetailScreen` — active `PROCESSING` order (`ID001042`, 12 items, assigned pickup partner) | Light, Dark, Telugu Light, Telugu Dark | `390×844` @ `1.0×` |
| `order_detail_delivered_golden_test.dart` | `order_detail_delivered.png` | `OrderDetailScreen` — `DELIVERED` cash-paid order (`ID001038`) with `DeliveryProof` rendered from local fixture bytes (`test/fixtures/admin-offer-banner.webp`) | Light, Dark, Telugu Light, Telugu Dark | `390×844` @ `1.0×` |
| `basket_golden_test.dart` | `basket.png` | `BasketScreen` — three item lines (`Shirt / T-shirt ×2`, `Trousers / Jeans ×1`, `Saree ×1`) with quoted bill | Light, Dark, Telugu Light, Telugu Dark | `390×844` @ `1.0×` |
| `checkout_golden_test.dart` | `checkout.png` | `CheckoutScreen` — evening pickup (`testToday`) and evening delivery (`2026-10-04`) selected, Cash on delivery chosen | Light, Dark | `390×844` @ `1.0×` |
| `account_golden_test.dart` | `account.png` | `AccountScreen` — signed-in profile, 2 saved addresses, 1 unread notification, app version `2.4.0` | Light, Dark | `390×844` @ `1.0×` |
| `sign_in_golden_test.dart` | `sign_in.png` | `PhoneScreen` — mobile number entry with `FakeAuth` | Light, Dark | `390×844` @ `1.0×` |

Shared helpers in `apps/customer/test/goldens/golden_helpers.dart` reuse `test/helpers.dart` fakes/fixtures, keep `orderClock` pinned in `test/flutter_test_config.dart`, pre-cache raster and SVG assets deterministically, clear autofocus so paired scenarios render identically, and rebuild each scenario's `LocaleSync` subtree in its own frame so English and Telugu variants side by side in one `GoldenTestGroup` do not clobber global `appStrings` or `Intl.defaultLocale`.

## Why `care_note_view.dart` changed (testability only, no user-facing change)

`OrderDetailScreen` renders a delivered order's handover photo via `DeliveryProof` (`lib/features/orders/delivery_proof.dart`), which delegates each thumbnail to `PhotoThumbnail(url: photos[i].url, ...)` in `lib/features/orders/care_note_view.dart`. Previously, `PhotoThumbnail` was a `StatelessWidget` calling `Image.network(url, ...)` directly, which always fails in offline widget/golden tests (`HttpClient` returns 400 and falls back to `_PhotoMissing`) and offered no seam to supply a local placeholder image from test assets as required by the brief.

Following the exact pattern already used by `bannerImageProvider` in `lib/features/home/banners.dart`, `care_note_view.dart` adds:

```dart
final orderPhotoProvider = Provider.family<ImageProvider<Object>, String>(
  (ref, url) => ResizeImage(NetworkImage(url), width: 264),
);
```

and switches `PhotoThumbnail` to a `ConsumerWidget` watching `orderPhotoProvider(url)`. Production behaviour is unchanged (`ResizeImage(NetworkImage(url), width: 264)`), while `order_detail_delivered_golden_test.dart` overrides `orderPhotoProvider` with `MemoryImage(placeholderPhotoBytes)` loaded from `test/fixtures/admin-offer-banner.webp`.

## How to generate, run, and update goldens

From `apps/customer`:

```bash
# Install alchemist dev dependency
flutter pub get

# Generate or update stored CI goldens under test/goldens/goldens/ci/
flutter test --tags golden --update-goldens

# Run only the golden suite
flutter test --tags golden

# Run normal unit/widget suite with coverage (as CI does)
flutter test --exclude-tags golden --coverage
dart run tool/check_coverage.dart 82
```

When a golden test fails, diff images are written to `apps/customer/test/goldens/failures/` (ignored via `apps/customer/.gitignore` and uploaded as the `customer-golden-failures` artifact in `.github/workflows/ci.yml` when the golden step fails).

## Skills used

Skills used: `incremental-implementation`, `test-driven-development`, `code-review-and-quality`, `code-simplification`, `debugging-and-error-recovery`, `security-and-hardening`, `doubt-driven-development`, `frontend-ui-engineering`, `performance-optimization`, `ci-cd-and-automation`, `source-driven-development`.
