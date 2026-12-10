# G41 — Customer app 2.4.3: Sign in with Apple + Google on iPhone, team wording, faster item pictures

## Decisions

### 1. Order detail when no `pickupDriver` / `deliveryDriver` is sent
- **Decision:** Hide the person card when `partnerFor(order)` is `null`, while continuing to render `_PartnerRow` (`Pickup team` / `Delivery team`, person name, role caption, and call button) whenever the API sends a `pickupDriver` or `deliveryDriver` on legacy orders.
- **Why:** In `OrderDetailScreen`, `_Hero` directly above and `OrderStages` (`OrderNow`) directly below already tell the customer what is happening and when, and `Chat on WhatsApp` plus the app-bar help sheet (`?`) already give one-tap team contact (alongside `_CallUs` in late/missed notices). Previously, `OrderDetailScreen` already hid the person card for `pickedUp`, `processing`, and `outForDelivery` orders whenever no driver was recorded; only `pending` showed `_PartnerPending` ("Your pickup partner and their phone number appear here once they accept."). Removing `_PartnerPending` eliminates the retired "once they accept" promise without duplicating the status hero or adding a second support call button on every normal order.

### 2. Why `ItemPhoto` rendered empty grey boxes while loading (and how it was fixed)
Three separate causes combined to make price-list thumbnails look like blank grey squares for several seconds on every cold start:
1. **`Image.network` `loadingBuilder` + memory-only cache (`lib/design/widgets/item_photo.dart`):**
   - `Image.network` only cached decoded frames in memory, re-downloading every ~70 KB item photo on every cold app launch.
   - Worse, `loadingBuilder: (_, child, progress) => progress == null ? child : fallback` returned `child` (an empty `RawImage(image: null)`) whenever `progress == null`. Flutter's `Image` keeps `loadingProgress == null` throughout DNS, TLS, and HTTP request/header latency until the first response chunk arrives, so `ItemPhoto` painted zero pixels on `c.surfaceSoft` during the slowest part of the load.
   - **Fix:** Switched `ItemPhoto` to `CachedNetworkImage` (disk-cached across launches, `memCacheWidth` still sized to `(size * devicePixelRatio).round()`), using `placeholder: (_, _) => fallback` (`OctoImage`'s `frameBuilder`, which shows `fallback` from frame 0 while `frame == null`), `errorWidget: (_, _) => fallback`, `placeholderFadeInDuration: Duration.zero`, and `fadeInDuration` / `fadeOutDuration` of `150 ms`.
2. **Low-contrast default `shirt.svg` on `surfaceSoft` (`assets/illustrations/shirt.svg` + `item_photo.dart`):**
   - `ServiceArt.shirt` is the default fallback, and `shirt.svg` drew a `#FFFFFF → #E6EEFF` body with **no outline stroke** on `c.surfaceSoft` (`#F0F3F7` in light mode — ~1.08:1 contrast, invisible at 44–56 dp).
   - **Fix:** Backed `ItemPhoto`'s fallback state with `c.primarySoft` (matching `ServiceArtTile`) and added a `#1F4FD1` royal-blue stroke and `#FFFFFF → #CFE0FF` fill contrast to `assets/illustrations/shirt.svg`.
3. **Unmapped rate-card garment names in `ServiceArt.match` (`lib/design/widgets/service_art.dart`):**
   - Most Indian and household garments in `2026-12-rate-card.json` (`Kurta`, `Pyjama / Salwar / Leggings`, `Shorts / Nightwear`, `Dupatta`, `Lehenga`, `Sherwani`, `Jacket`, `Sweater`, `Shawl`, `Dress / Gown`, `Tie`, `Quilt / Comforter`, `Pillow cover`, `Cushion cover`, `Sofa cover`, `Soft toy`, and `home-and-bulky`) fell straight through to `ServiceArt.shirt`.
   - **Fix:** Expanded `ServiceArt.match` keyword matching (preserving `"laundry"` before `"dry"` and `"petticoat"` before `"coat"`) so rate-card garments map to `saree`, `dryClean`, `shirt`, `trousers`, `washFold`, `carpets`, `ironing`, or `laundry`.
4. **Home screen:** `_PopularPrices` in `lib/features/home/home_screen.dart` already renders `ItemPhoto(name: item.name, url: item.imageUrl, size: 52)`, so Home item tiles pick up disk caching and visible fallback illustrations automatically while banners (`banners.dart`, `offer_banners.dart`) remain untouched.

### 3. Verification notes for Claude
- Run `flutter pub get` (and `flutter gen-l10n` if desired — `app_localizations*.dart` were also updated in sync) in `apps/customer`.
- Run `pnpm --filter @laundry/api test` and `pnpm --filter @laundry/api test:e2e`.
- Run `flutter analyze` and `flutter test --exclude-tags golden` in `apps/customer`.
- Because Sign-in (iOS), Order detail (pending order without a driver), team wording, and `ItemPhoto` fallback tiles intentionally changed visual output, check `flutter test --tags golden` and run `flutter test --tags golden --update-goldens` if stored CI goldens under `test/goldens/goldens/ci/` need refreshing.

---

## Files Changed and Created

### API (`apps/api`)
- `apps/api/src/auth/token-verifier.ts` — Accept Firebase `apple.com` tokens (`provider: 'apple'`, optional lower-cased `email` or `null` when hidden/omitted, trimmed `name` or `null`), widen `VerifiedIdentity.provider` to `'google' | 'apple'`, and add `dev-apple:<email>[:<phone>]` dev-bypass parsing gated by `AUTH_DEV_BYPASS` alongside `dev-google:`.
- `apps/api/src/auth/auth.service.ts` — Treat `identity.provider === 'google' || identity.provider === 'apple'` uniformly as social sign-in: customer app only (`WRONG_APP` on `ADMIN`/`PARTNER`), create customer on first sign-in with `email` and `name` (or `null`) and no phone, block claiming a staff phone (`WRONG_APP`), link a verified phone or reject duplicates with `PHONE_IN_USE`, and never merge accounts by email.
- `apps/api/src/auth/token-verifier.spec.ts` — Unit tests for `apple.com` tokens (with email, without email/name, with linked Indian phone) and `dev-apple:` dev-bypass tokens (gated by `AUTH_DEV_BYPASS`, with and without phone, malformed input).
- `apps/api/src/auth/auth.service.spec.ts` — Unit tests for first Apple sign-in (with email/name and with hidden email/name), `WRONG_APP` on `ADMIN`/`PARTNER`, `WRONG_APP` when carrying a staff member's phone, `PHONE_IN_USE` when linking a phone owned by another user, and non-merging when an Apple user shares an email with a Google user.
- `apps/api/test/app.e2e-spec.ts` — E2E test verifying a `dev-apple:` customer signs in, receives `PHONE_REQUIRED` from `POST /v1/orders` before adding a mobile number, saves a contact number via `PATCH /v1/me { phone }` (`phoneVerified: false`), and then books an order.

### Customer app (`apps/customer`)
- `apps/customer/pubspec.yaml` — Bump version to `2.4.3+114`; add `sign_in_with_apple: ^8.2.0`, `crypto: ^3.0.7`, and `cached_network_image: ^4.0.0` to `dependencies`, plus `file: ^7.0.1` and `flutter_cache_manager: ^3.4.1` (already transitive dependencies) to `dev_dependencies` for deterministic cache-stream widget tests.
- `apps/customer/ios/Runner/Runner.entitlements` — Add `com.apple.developer.applesignin` = `["Default"]` alongside `aps-environment`.
- `apps/customer/lib/features/auth/auth_repository.dart` — Add `AuthFailureKind.appleCancelled` and `AuthFailureKind.appleUnavailable`; add `signInWithApple()` and `revokeAppleIfNeeded()` to `AuthRepository`, `FirebaseAuthRepository` (random nonce + SHA-256 → `SignInWithApple.getAppleIDCredential` → `OAuthProvider('apple.com').credential` → `signInWithCredential` → `updateDisplayName` + `getIdToken(true)` when first sign-in provides a name, and `revokeTokenWithAuthorizationCode` before account deletion), and `DevAuthRepository` (`dev-apple:dev.apple@example.com`).
- `apps/customer/lib/features/auth/login_controller.dart` — Add `appleBusy`, `anyBusy`, and `LoginController.signInWithApple()` blocking concurrent taps across phone, Google, and Apple sign-in.
- `apps/customer/lib/features/auth/google_sign_in_button.dart` — Add `AppleSignInButton` (Apple black button style with `AppleLogoPainter`), enable `GoogleSignInOption.offered` on both iOS and Android (`SocialSignInOptions` alias), show Apple above Google on iOS and Google-only on Android, and disable both buttons while any sign-in is busy.
- `apps/customer/lib/features/auth/phone_screen.dart` — Disable `Send code` while `appleBusy` is active (matching `googleBusy`).
- `apps/customer/lib/features/account/delete_account.dart` — Call `authRepositoryProvider.revokeAppleIfNeeded()` before `accountRepositoryProvider.deleteAccount()`; abort deletion without an error message if the customer cancels the Apple prompt.
- `apps/customer/lib/features/orders/order_detail_screen.dart` — Remove `_PartnerPending` ("once they accept") when `partnerFor(order)` is `null`, keeping `_PartnerRow` for legacy orders that carry a driver.
- `apps/customer/lib/l10n/app_en.arb` — Replace all 46 `"partner"` English message values (and `@` metadata descriptions) with team / `"we"` phrasing, preserving placeholders and ICU plurals; add `appleSignInContinue`, `appleSignInFailed`, and `appleSignInUnavailable`.
- `apps/customer/lib/l10n/app_te.arb` — Replace all 46 `"పార్ట్‌నర్"` Telugu message values with `"మా టీమ్"` / `"మేము"` phrasing matching the updated English copy; add Telugu translations for `appleSignInContinue`, `appleSignInFailed`, and `appleSignInUnavailable`.
- `apps/customer/lib/l10n/app_localizations.dart`, `apps/customer/lib/l10n/app_localizations_en.dart`, `apps/customer/lib/l10n/app_localizations_te.dart` — Keep checked-in localization classes in sync with `app_en.arb` and `app_te.arb`.
- `apps/customer/lib/design/widgets/item_photo.dart` — Switch from `Image.network` to `CachedNetworkImage` with disk caching, thumbnail-sized `memCacheWidth`, 150 ms cross-fade, and a `c.primarySoft`-backed `ServiceArtImage(ServiceArt.match(name))` visible immediately while loading and on error.
- `apps/customer/lib/design/widgets/service_art.dart` — Expand `ServiceArt.match` so rate-card garments and service slugs map to recognisable `ServiceArt` illustrations instead of collapsing to `ServiceArt.shirt`.
- `apps/customer/assets/illustrations/shirt.svg` — Add `#1F4FD1` royal-blue strokes and deeper `#CFE0FF` cloth gradient contrast so `ServiceArt.shirt` is clearly visible at thumbnail size in light and dark themes.
- `apps/customer/test/flutter_test_config.dart` — Configure an offline in-memory default `BaseCacheManager` (`OfflineTestCacheManager`) so headless widget and golden tests never invoke `sqflite` or `path_provider` platform channels.
- `apps/customer/test/helpers.dart` — Add Apple sign-in and Apple revocation hooks/counters to `FakeAuth` and `onDelete` callback to `FakeAccountRepository`.
- `apps/customer/test/features/ios_sign_in_test.dart` — Test iOS (Apple first, then Google) vs Android (Google only, no Apple), Apple cancel/unavailable/error snackbars, cross-button busy disabling, and `NameScreen` redirect for an Apple user with no name or email.
- `apps/customer/test/features/login_controller_test.dart` — Test `signInWithApple()` success, cancel, unavailable, cross-method busy locking, and `DevAuthRepository` (`dev-apple:dev.apple@example.com`).
- `apps/customer/test/features/add_phone_flow_test.dart` — Test that an Apple customer with no phone (and hidden email) is routed through `AddPhoneScreen` before placing their first order.
- `apps/customer/test/features/account_test.dart` — Test that deleting an Apple user's account revokes the Apple token before calling server delete, and that cancelling the Apple prompt leaves the account untouched; update profile validation assertion to `"Enter your name"`.
- `apps/customer/test/l10n/l10n_test.dart` — Add test verifying no English or Telugu value in `app_en.arb` or `app_te.arb` contains `"partner"` / `"పార్ట్‌నర్"` / `"పార్ట్నర్"` (case-insensitive).
- `apps/customer/test/features/order_detail_test.dart`, `apps/customer/test/core/order_timeline_test.dart`, `apps/customer/test/features/checkout_screen_test.dart`, `apps/customer/test/features/reschedule_test.dart`, `apps/customer/test/features/missed_pickup_test.dart`, `apps/customer/test/features/how_it_works_test.dart`, `apps/customer/test/features/delivery_code_test.dart`, `apps/customer/test/features/delivery_proof_test.dart` — Update existing string expectations to match the new team wording and add tests verifying Order detail hides the person card and shows no `"once they accept"` copy when an order has no driver while keeping the legacy driver card working.
- `apps/customer/test/design/item_photo_test.dart` (created) — Test that `ItemPhoto` renders `ServiceArtImage` while `CachedNetworkImage` is loading, fades in the cached image over 150 ms once available, keeps `ServiceArtImage` on error or blank URL, maps rate-card garments via `ServiceArt.match`, and keeps `shirt.svg` outlined for visibility.

### Documentation
- `apps/customer/README.md` — Update social sign-in section for iOS Apple + Google, `dev-apple:` dev mode, Firebase Apple provider enablement (`Firebase → Authentication → Sign-in method → Apple → Enable (no Services ID needed for the iOS app)`), iOS entitlement, and Apple token revocation on account deletion.
- `docs/customer-app-release.md` — Update store listing description line to `"or with Google (and Sign in with Apple on iPhone)"`.
- `docs/gemini-tasks/G41-customer-apple-google-notes.md` (created) — Record decisions, root causes, changed files, and skills used.

## Skills used
Skills used: `incremental-implementation`, `test-driven-development`, `code-review-and-quality`, `code-simplification`, `debugging-and-error-recovery`, `security-and-hardening`, `doubt-driven-development`, `frontend-ui-engineering`, `performance-optimization`, `nestjs-best-practices`, `api-and-interface-design`, `database-migration`, `prisma-client-api`, `supabase-postgres-best-practices`, `source-driven-development`, `ui-typography`, `humanizer`, `documentation-and-adrs`.

## Claude review (10 Dec 2026)

Checked: API typecheck, 568 unit + 223 e2e tests; customer `flutter analyze`, 995 tests, 8 golden tests; red check (new
API auth tests fail on main); iPhone 17 simulator against the live API (sign-in screen, price list).

Fixed by Claude:
- `item_photo.dart`: `errorWidget` takes three arguments in cached_network_image 3.x/4.x (analyze error).
- `item_photo_test.dart`: the stream-driven tests hung 10 min each (file decode inside `runAsync`); rewritten to a cache
  manager that never answers (placeholder visible) and the default offline manager (error → illustration).
- `accessibility_test.dart`: Account sheets now override `authRepositoryProvider` (delete flow reads it); the
  reschedule sheet test scrolls the day row clear of the bottom bar at 200% text.
- Old tests still looking for partner wording (care note intro, order stages) updated to the new copy.
- Apple button's raw `FilledButton` marked `token-ignore` with its reason, on the same line as the lint needs.
- Goldens updated (basket, checkout, home, two order-detail screens): illustrations instead of grey boxes, new wording.
