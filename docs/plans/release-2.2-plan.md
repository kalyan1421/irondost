# IronDost release 2.2 — implementation plan

Branch: `claude/determined-kalam-a325dc` (customer 2.1.0+105). Target: customer **2.2.0**, API and admin deployed with it.
2.2 = the 2.1.0 work already here + the 28 Nov audit fixes (3 branches, merged first) + the items below. Owner decisions
are final; this plan only says how to build them. Status of everything else: [feature-status-2026-11-28.md](feature-status-2026-11-28.md).

## 1. Workstreams

| # | Workstream | Size | Owner type | Depends on |
|---|---|---|---|---|
| A | Referral (friend ₹50, referrer ₹50 code, Invite friends) | L | API + app + admin | migration |
| B | First-order offer ₹50 off ₹200+ | S | owner (admin data) + app copy | — |
| C | Order rating 1–5★ + admin averages | M | API + app + admin | migration |
| D | Crashlytics + privacy text + Data safety | S | app + web + owner | — |
| E | Support number 79934 34932 + email | S | owner data + app | — |
| F | Turnaround per category (20 / 48 / 72 h) | M | API + admin + app | migration |
| G | Intake receipt (pickup count + photos) | M | API + admin (mobile) + app | migration |
| H | Insights page | M | API + admin | C, G data |
| I | Share/download receipt | S | app | — |
| J | Notification settings (offers on/off) | S | API + app + campaign session | migration |
| K | Telugu (gen-l10n) | L | app + native reviewer | all app work merged |
| L | iOS Notification Service Extension | S | owner (target) + app | — |
| M | Release: version, store forms, ops | S | owner + lead | everything |

## 2. One migration, one contract

All schema changes go in **one** migration owned by WP1: `apps/api/prisma/migrations/20261201090000_release_2_2/migration.sql`
(applied on Render container start by `prisma migrate deploy`). Additive only: new tables, nullable columns or columns with
defaults. No renames, no drops.

```prisma
enum ReferralStatus { PENDING QUALIFIED REWARDED VOID }
enum PromotionKind  { PUBLIC REFERRAL_FRIEND REFERRAL_REWARD }

model User {                       // add
  referralCode String?  @unique @map("referral_code")   // e.g. RAVI7K2Q, generated on first GET /me/referral
  offersPush   Boolean  @default(true) @map("offers_push")
  isTest       Boolean  @default(false) @map("is_test") // excluded from Insights
}
model Referral {
  id               String @id @default(uuid()) @db.Uuid
  referrerId       String @map("referrer_id") @db.Uuid
  referredId       String @unique @map("referred_id") @db.Uuid    // one reward per referred customer
  referredPhoneHash String @unique @map("referred_phone_hash")    // SHA-256 of E.164; survives account deletion
  code             String
  firstOrderId     String? @unique @map("first_order_id") @db.Uuid
  status           ReferralStatus @default(PENDING)
  rewardPromotionId String? @unique @map("reward_promotion_id") @db.Uuid
  createdAt DateTime @default(now()) @map("created_at")
  rewardedAt DateTime? @map("rewarded_at")
  @@index([referrerId]) @@map("referrals")
}
model Promotion {                  // add
  kind    PromotionKind @default(PUBLIC)
  ownerId String? @map("owner_id") @db.Uuid    // personal reward code: only this customer may use it; hidden from others
  @@index([ownerId])
}
model CatalogCategory { turnaroundHours Int? @map("turnaround_hours") }  // null = BusinessSettings.minTurnaroundHours; CHECK 1..168
model Order {                      // add
  referralCode    String?   @map("referral_code")
  turnaroundHours Int?      @map("turnaround_hours")   // snapshot at booking; recomputed on item edit
  intakeCount     Int?      @map("intake_count")       // CHECK >= 0
  intakeNote      String?   @map("intake_note")
  intakeAt        DateTime? @map("intake_at")
  intakeById      String?   @map("intake_by_id") @db.Uuid
}
model OrderRating {
  id String @id @default(uuid()) @db.Uuid
  orderId String @unique @map("order_id") @db.Uuid
  customerId String @map("customer_id") @db.Uuid
  stars Int                                   // CHECK 1..5
  comment String?                             // ≤ 500
  pickupDriverId String? @map("pickup_driver_id") @db.Uuid     // snapshots, for per-partner averages
  deliveryDriverId String? @map("delivery_driver_id") @db.Uuid
  createdAt DateTime @default(now()) @map("created_at")
  updatedAt DateTime @updatedAt @map("updated_at")
  @@index([createdAt(sort: Desc)]) @@index([stars]) @@map("order_ratings")
}
model OrderIntakePhoto {           // same storage + processing as OrderCarePhoto
  id String @id @default(uuid()) @db.Uuid
  orderId String? @map("order_id") @db.Uuid   // null between upload and save
  uploadedById String @map("uploaded_by_id") @db.Uuid
  key String @unique
  createdAt DateTime @default(now()) @map("created_at")
  @@index([orderId]) @@map("order_intake_photos")
}
```

SQL extras in the same file: CHECKs above; seed the system promotion `REFERRAL` (kind `REFERRAL_FRIEND`, FLAT 5000,
`minOrderPaise` 20000, `perCustomerLimit` 1, valid 10 years, not listed in Offers); index `orders(delivered_at)` for Insights.
Category hours are **admin data**, not SQL (production slugs differ from the seed's `ironing`, `wash-and-iron`, `dry-cleaning`).

**Client regeneration** (after the contract commit, and again whenever DTOs change):

```bash
pnpm --filter @laundry/api openapi                  # nest build + scripts/export-openapi.mjs -> packages/contracts/openapi.json
pnpm --filter @laundry/admin gen:api                # -> apps/admin/src/lib/api/schema.d.ts
cd apps/customer && dart run swagger_parser && dart run build_runner build -d   # -> lib/data/api (swagger_parser.yaml)
```

New customer paths are already covered by `include_paths` (`/v1/me/**`, `/v1/orders/**`, `/v1/schedule/**`). Generated
files are committed by WP1 only; other packages never hand-edit `lib/data/api` or `schema.d.ts`.

## 3. Features

### A. Referral
- **Rules.** Friend: ₹50 off their first order through a referrer's code. Referrer: a single-use ₹50 code once that
  order is DELIVERED. One reward per referred customer (`referredId` and `referredPhoneHash` unique), never self (code
  owner, or same verified phone / contact phone), phone-based (friend must have a phone on the account; first order =
  no earlier non-cancelled order for the user and no Referral row for the phone hash). No wallet. One discount per
  order: a typed promo code replaces the referral discount, but attribution (and the referrer's reward) still stands.
- **API.**
  - `GET /v1/me/referral` (customer) → `{ code, shareUrl: "https://irondost.in/r/<code>", shareText, joined, rewarded, rewards: [{ code, validTo, usedAt|null }] }`. Generates the code lazily (name prefix + 4 base32, retry on clash).
  - `POST /v1/orders/quote` and `POST /v1/orders`: `QuoteRequestDto.referralCode?: string` (A–Z0–9_-, ≤32). `QuoteDto` adds `referralApplied: boolean`, `referralError: 'REFERRAL_NOT_FOUND'|'REFERRAL_SELF'|'REFERRAL_NOT_FIRST_ORDER'|'REFERRAL_PHONE_USED'|null`. An invalid referral never blocks the order (unlike `PROMO_INVALID`): it is dropped and reported.
  - On place: create `Referral(PENDING)` in the order transaction; store `Order.referralCode`. Cancel of that order → back to no Referral (row deleted, so a later first order can use a code).
  - New `apps/api/src/referrals/` (module, service, dto, `referrals.listener.ts`): on `OrderStatusChanged` to DELIVERED with a PENDING referral → create Promotion (kind `REFERRAL_REWARD`, FLAT 5000, min 0, limit 1, `ownerId` = referrer, valid 90 days, code `THANKS-XXXX`), set REWARDED, push + inbox to referrer: "Your friend's first order is delivered. Here's ₹50 off your next order: THANKS-XXXX", link `/offers`.
  - `promotions.controller.ts` `GET /v1/promotions`: hide `REFERRAL_*` system rows and others' owner codes; include the caller's own reward codes (auth optional → own codes only when signed in). `orders.service.ts buildQuote`: refuse an owner code for anyone else (`PROMO_NOT_FOUND`).
  - Admin: `GET /v1/admin/referrals?status&page` (ADMIN) → rows with referrer, friend, order, status; `POST /v1/admin/referrals/:id/void`.
- **Admin.** `/referrals` page (list + void), sidebar entry under Promotions. Customer page shows "Referred by".
- **App.** New `lib/features/referral/` (`referral.dart` repository + `myReferralProvider`, `invite_screen.dart`):
  Account → "Invite friends" opens code, ₹50/₹50 explainer, Share (share_plus, text + link), Copy. Checkout
  (`checkout.dart`) sends `referralCodeProvider` in quote and place; clears it only after a successful place. Basket bill
  and checkout show "Friend's code applied · −₹50" or the `referralError` text once. Home banner optional (later).
- **Edge cases.** Code arrives after the first order → ignored with `REFERRAL_NOT_FIRST_ORDER`. Friend deletes account → phone hash still blocks a second reward. Referrer deleted → reward skipped, row VOID. Google sign-in without phone → `REFERRAL_PHONE_USED` cannot be checked; require phone (checkout already collects a contact phone; use verified `phone` or `contactPhone`).
- **Acceptance.** Link `irondost.in/r/CODE` → install → first order ₹250 shows −₹50; delivered → referrer gets push and a usable code that nobody else can apply; second friend order gets no discount; self-code refused.
- **Tests.** `referrals.service.spec.ts` (self, phone reuse, cancel, reward once, idempotent DELIVERED replays); quote/place specs in `orders.service.spec.ts`; app `referral_test.dart`, checkout test sends code.

### B. First-order offer
- Admin data only: promo e.g. `FIRST50`, FLAT ₹50, min ₹200, `perCustomerLimit` 1. "First order only" is not enforced by
  the FLAT type; it is per-customer once. (Enforcing truly-first needs `firstOrderOnly` — not in 2.2.)
- App copy: there is no `WELCOME20` in app code (only in archived designs). Check Home/Offers/first-pickup copy and
  store listing text for "20%" mentions and change to "₹50 off your first order of ₹200 or more".

### C. Order rating
- **API.** `PUT /v1/orders/:id/rating` (customer, own order, status DELIVERED, within 14 days; upsert) body `{ stars: 1..5, comment?: string ≤500 }` → `OrderRatingDto { stars, comment, createdAt }`. `OrderDto.rating: OrderRatingDto|null`. Admin: `GET /v1/admin/ratings?from&to&maxStars&driverId&page`; rating shown in admin `OrderDto`. Files: `apps/api/src/ratings/` (module, controller, service, dto).
- **Push.** DELIVERED push (`notifications.listener.ts`) body: "Order X delivered. How did we do? Tap to rate." with `data.link = /orders/<id>?rate=1`.
- **App.** `lib/features/orders/rating_card.dart` on `order_detail_screen.dart` for delivered, unrated orders; `?rate=1` scrolls to it. ≤3★ → after saving, open Report a problem prefilled (category `QUALITY`, text "Rated N★: <comment>"). 4–5★ → `OrderMilestones.maybeAskForReview` (`order_milestones.dart`), replacing the "2nd delivery" rule; still once ever, never with an open report.
- **Admin.** Order page "Rating" card; Insights ratings section (average, per partner, low-rating list linking to orders).
- **Acceptance.** Rate 2★ → report screen prefilled, admin low list shows it; rate 5★ → store sheet requested once.
- **Tests.** API ratings spec (not delivered → 409, other customer → 404, upsert); app `rating_card_test.dart`, update `review_prompt_test.dart`.

### D. Crashlytics and privacy
- **App.** `firebase_crashlytics`; `main.dart`: `FlutterError.onError` + `PlatformDispatcher.instance.onError` → Crashlytics; collection off in debug; **no user identifier** (keeps data "not linked"). Android: `com.google.firebase.crashlytics` Gradle plugin (`android/settings.gradle(.kts)`, `android/app/build.gradle(.kts)`). iOS: dSYM upload run-script phase in `Runner.xcodeproj`; `ios/Runner/PrivacyInfo.xcprivacy` add Crash Data + Performance Data (not linked, not tracking).
- **Policy.** Edit `packages/legal/legal.json` (Firebase Analytics usage events, Crashlytics crash/diagnostic data, referral data, intake photos of garments, order ratings), bump `updated`; regenerate `apps/customer/lib/features/account/legal_data.g.dart` with `dart run tool/gen_legal.dart`; the website reads the same file via `apps/web/src/lib/legal`.
- **Play Data safety changes.** Add *App info and performance → Crash logs* and *Diagnostics* (collected, not shared, purpose analytics, required). Confirm *App activity → App interactions* and *Device or other IDs* (Analytics, from 2.1.0) are declared. *Photos* unchanged (customer report/care photos already declared; intake photos are taken by staff). Apple App Privacy: add Crash Data, Performance Data (not linked).

### E. Support contact
- Admin → Business settings: `supportPhone` `+917993434932`, `supportEmail` irondost5@gmail.com (owner decision). Both fields already exist.
- App `lib/features/support/support.dart`: `fallbackPhone = '+917993434932'`, add `fallbackEmail`; nothing else hardcodes a number.
- Web `apps/web/src/lib/site.ts`: phone already correct; replace the personal `email` with the support address. Same email in `packages/legal/legal.json` contact.

### F. Turnaround per category
- **Rule.** Order turnaround = max(`turnaroundHours ?? settings.minTurnaroundHours`) over the basket's categories. Delivery earliest = pickup slot start + that.
- **API.** `scheduling/schedule-rules.ts`: `checkDelivery` / `deliveryOptions` take `turnaroundHours` instead of reading `s.minTurnaroundHours`; new `orderTurnaround(categories, settings)`. `GET /v1/schedule/delivery-slots` adds optional `categoryIds` (comma list; unknown ids ignored). New `GET /v1/orders/:id/delivery-slots?pickupDate&pickupSlot&days` (customer, uses the order snapshot) for reschedule; `orders/reschedule.ts` and `orders.service.ts` place/reschedule validate with it. `updateItems` recomputes the snapshot; if the booked delivery becomes too soon, admin sees a warning (no auto-move). Catalog DTO (`GET /v1/catalog`, admin catalog) exposes `turnaroundHours` (effective). Admin catalog DTO accepts it.
- **Admin.** `catalog/_components/category-dialog.tsx` "Turnaround (hours)"; `orders/new/page.tsx` passes `categoryIds`; order page shows "Turnaround 48 h".
- **App.** `features/schedule/schedule.dart` passes basket category ids (provider key includes them); reschedule uses the order endpoint. Copy on the schedule screen built from the categories: "Ironing takes about 20 hours, laundry 48 hours, dry cleaning 72 hours. Delivery times start after the slowest service in your basket." Catalogue category header shows "Back in about 48 h".
- **Edge.** Old orders (`turnaroundHours` null) keep the global rule. Admin phone orders follow the same rule.
- **Tests.** `schedule-rules.spec.ts` (mixed basket → 72 h), reschedule spec, `schedule_test.dart`.

### G. Intake receipt (pickup count + photos)
- **API.** `POST /v1/admin/uploads/intake-photos` (ADMIN, SUPER_ADMIN; multipart, existing image processing) → `{ key, url }`. `PUT /v1/admin/orders/:id/intake` `{ count: int ≥1, note?: ≤300, photoKeys: string[] ≤5 }` allowed in PICKUP_ASSIGNED → PROCESSING; sets `intakeAt/By`, links photos, writes an OrderEvent, emits `OrderUpdated('details_changed')`. `OrderDto.intake: { count, note, photoUrls, recordedAt } | null` (customer + admin). Partners sign in to admin with staff accounts (DRIVER role cannot open the admin app; unchanged).
- **Admin (phone-first).** `orders/[id]/_components/intake-card.tsx`: count stepper, `<input type="file" accept="image/*" capture="environment" multiple>`, thumbnails, Save; "Save and mark picked up" chains the existing status call. Test at 375 px.
- **App.** `lib/features/orders/intake_receipt.dart` on order detail: "Counted at pickup · 14 pieces · 7:42 PM", photo strip with full-screen view.
- **Push.** Inbox + push "We counted 14 pieces at pickup" (listener, only the first save).
- **Edge.** Count differs from booked items → that is the existing price-change flow, not this. Re-save replaces photos. Photos are public-bucket unguessable URLs like care photos (see Risks).
- **Tests.** API intake spec (status gates, photo ownership, max 5); app `intake_receipt_test.dart`.

### H. Insights (admin)
- **Data source: existing tables only, no event counters.** Firebase Analytics stays for app-side funnels; the admin
  funnel is defined server-side from accounts, addresses and orders.
- **API.** New `apps/api/src/insights/` (`$queryRaw`, IST date range, excludes `users.is_test` and CANCELLED). `GET /v1/admin/insights?from&to` →
  - `customers`: new, repeat (≥2 non-cancelled orders), repeat rate, median days between orders, lapsed counts (last order 30/60/90 days ago);
  - `onTime`: pickup on time = `picked_up_at ≤ slotEnd(pickup_date, pickup_slot)`, delivery on time = `delivered_at ≤ slotEnd(delivery_date, delivery_slot)`; overall and per partner (`pickup_driver_id`, `delivery_driver_id`);
  - `localities`: by `pickup_address->>'pincode'` and `->>'area'`: orders, revenue, average basket;
  - `funnel` (cohort = customers created in range): signed up → saved address → placed order → delivered → second order;
  - `ratings`: average, count, per partner, last 20 ≤3★.
  `GET /v1/admin/insights/lapsed?days=30|60|90&page` → customers with phone and last order.
- **Admin.** `src/app/(app)/insights/page.tsx` (+ `_components/`), date-range picker, stat tiles, tables; sidebar "Insights" after Dashboard. Customer page gets an "is test" toggle (`PATCH /v1/admin/customers/:id` `isTest`).
- **Tests.** `insights.service.spec.ts` against seeded fixtures (on-time boundaries, test-user exclusion).

### I. Share / download receipt
- `pdf` + `share_plus`. `lib/features/orders/receipt_pdf.dart` builds an A5 PDF (logo, order number, items, discounts, travel charge, paid, due, GST line if any). "Share receipt" on `order_bill_screen.dart` and `payment_receipt_screen.dart`; the share sheet covers save to Files/Drive. English-only PDF in 2.2 (no Telugu font bundling).
- Test: `receipt_pdf_test.dart` (bytes non-empty, totals match `OrderDto`).

### J. Notification settings
- **API.** `GET /v1/me/notification-settings` → `{ offers: boolean, orderUpdates: true }`; `PUT` same path `{ offers }`. `UserDto.offersPush` too.
- **Campaign contract (parallel session).** The campaign sender must select only `users.offers_push = true` and send FCM `data = { type: 'campaign', campaignId, link, imageUrl }`. Order, payment, issue and referral-reward pushes ignore the flag. If that branch lands first, WP1 adds the filter there; if later, its author adds it.
- **App.** `lib/features/notifications/notification_settings_screen.dart`, route `/account/notifications`, entry in Account; toggle "Offers and news", locked row "Order updates (always on)".
- **Tests.** API: campaign audience query excludes opted-out users; app toggle test.

### K. Telugu
- Setup: `apps/customer/l10n.yaml` (`arb-dir: lib/l10n`, `template-arb-file: app_en.arb`, `output-class: AppLocalizations`, `nullable-getter: false`), `generate: true` in `pubspec.yaml`, `app.dart` `supportedLocales: [en_IN, te_IN]` + `AppLocalizations.delegates`, `localeProvider` (shared prefs; default device) and Account → Language.
- Surface: ~900 user-facing literals across ~100 files (23k lines). Extract per feature folder in one sweep, with plural/`{amount}` placeholders and `intl` money/date formats per locale. Server text (push copy, API error messages, status labels from the API, legal text) stays English in 2.2.
- Telugu ARB machine-drafted, then reviewed by a native speaker (owner). Check layout at 1.3× text scale; Telugu glyphs fall back to the system font.
- Tests: golden/widget run of key screens in `te`; a test that every `app_en.arb` key exists in `app_te.arb`.

### L. iOS Notification Service Extension
After the owner creates the target and App ID (steps in `docs/deep-links.md` → Rich push): `ios/NotificationService/NotificationService.swift`, `Podfile` target, release signing in CI. Without it iOS shows text only (no blocker).

## 4. Sequencing and work packages

1. Merge the 3 audit-fix branches into this branch (they touch most app screens).
2. **WP1 contract commit**: schema + migration + DTOs/controllers + regenerated `openapi.json`, `schema.d.ts`, `lib/data/api`. Endpoints may return 501 until step 3.
3. **WP5 day-1 commit**: `pubspec.yaml` deps (`firebase_crashlytics`, `share_plus`, `pdf`), version `2.2.0+<next>`.
4. WP1 (logic), WP2, WP3, WP4, WP5 in parallel.
5. WP6 (Telugu) after WP3 + WP4 merge — it rewrites every screen's strings.
6. Release QA on a staging DB copy, then production.

| WP | Owns (exclusive) | Done when |
|---|---|---|
| **WP1 API** | `apps/api/**` (schema, migration, `referrals/`, `ratings/`, `insights/`, orders, scheduling, promotions, uploads, users, notifications listener, specs), `packages/contracts/openapi.json`, `apps/admin/src/lib/api/schema.d.ts`, `apps/customer/lib/data/api/**` | `pnpm --filter @laundry/api test typecheck lint` green; migration applies on a copy of prod; clients regenerated |
| **WP2 Admin** | `apps/admin/src/**` except `lib/api/schema.d.ts` (insights, referrals pages; intake, rating cards; category turnaround; new-order categoryIds; customer is-test; sidebar) | `typecheck` + `lint` + `build` green; intake works at 375 px on a phone |
| **WP3 App orders** | `lib/features/orders/**` (detail, rating card, intake receipt, bill, milestones, reschedule, receipt PDF), `lib/features/payment/payment_receipt_screen.dart`, `lib/features/schedule/**`, `lib/features/catalogue/**` (turnaround line), matching tests | `flutter analyze` + `flutter test` green |
| **WP4 App growth** | `lib/features/referral/**`, `checkout/**`, `basket/**`, `account/account_screen.dart`, `notifications/**`, `support/support.dart`, `issues/issue_screens.dart` (prefill), `lib/app/links.dart`, `router.dart`, `routes.dart`, matching tests | same; referral end-to-end against local API |
| **WP5 Platform & web** | `pubspec.yaml`, `main.dart`, `android/**`, `ios/**`, `packages/legal/**`, `account/legal_data.g.dart`, `apps/web/**`, `docs/**` store notes | Crashlytics test crash visible in console (debug opt-in); policy regenerated; web builds |
| **WP6 Telugu** | `l10n.yaml`, `lib/l10n/**`, `lib/app/app.dart`, string edits in every `lib/features/**` file (after WP3/4 merge) | no hard-coded user strings left (lint script), te key parity test, native review done |

WP3 needs the report-problem prefill route: WP4 adds `?category=&text=` to `Routes.reportProblem`; WP3 calls it.
The parallel notification-centre session owns its own campaign files; WP1 coordinates on `notifications.listener.ts`.

## 5. Owner checklist
- [ ] Firebase console: enable Crashlytics for both apps; force a test crash from a debug build.
- [ ] Admin: Business settings `supportPhone` +917993434932, `supportEmail`; decide the support email (replaces the personal one on the website).
- [ ] Admin: create the first-order promo (₹50 off ₹200+, once per customer); confirm the referral friend minimum (seeded ₹200).
- [ ] Admin: set category turnaround 20 / 48 / 72 h in Services & prices.
- [ ] Admin: cancel test order **ID001001** (no refund).
- [ ] Mark staff/test accounts `is test` once Insights ships.
- [ ] Approve privacy policy text; lawyer read if possible.
- [ ] Play Console: Data safety update (Crash logs, Diagnostics); App signing SHA-256 into `assetlinks.json`; release 2.2.0.
- [ ] App Store Connect: App Privacy (Crash Data, Performance Data); Associated Domains on the App ID; create `com.irondost.customer.NotificationService` target, App ID and profiles.
- [ ] Native Telugu speaker reviews `app_te.arb` in the running app.
- [ ] Production DB backup before deploy; APNs production key and live Razorpay keys (open gates).

## 6. Risks
- **Migration on production.** First schema change since `20261117120000_care_notes`; runs at container start, so a failure takes the API down. Additive only; rehearse on a Supabase branch/copy; back up first; deploy API before the apps (old apps ignore new fields).
- **Render free tier.** 512 MB, sleeps when idle, slow cold starts. Insights SQL must be bounded (date range ≤ 180 days, indexes); PDF is built on the phone, not the server; image processing for intake photos at 5 per order is fine but keep uploads sequential.
- **Store review.** New data (crash logs) must match Data safety and the privacy manifest or review rejects; referral rewards must not require installs to unlock beyond the stated terms (Apple 3.1.1/3.2.2 are fine for service discounts, keep terms in the app).
- **Referral abuse.** Phone hash and one reward per friend; discounts are small; admin can void.
- **Intake photo privacy.** Public bucket with unguessable keys (same as care photos). Signed URLs are a later hardening.
- **Telugu scope.** Biggest single change and touches every screen; schedule it last and freeze UI copy before extraction, or it slips the release (fallback: ship 2.2 with Telugu off behind the language picker).
- **Parallel sessions.** Notification centre and audit fixes edit overlapping files; merge them before WP fan-out.
