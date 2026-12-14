# G34 — IronDost Admin App: Pickup and Delivery Steps (Photos, Items, Code, Payment, Dues)

## What Was Built

### 1. Shared Photo Picker + Immediate Multipart Uploader (`lib/features/photos/`)
- **Injectable picker (`photo_picker.dart`)**: `PhotoPicker` interface + `photoPickerProvider` backed in production by `DevicePhotoPicker` (`image_picker`, `maxWidth: 2000`, `maxHeight: 2000`, `imageQuality: 85`, `requestFullMetadata: false` so EXIF GPS metadata is not requested). Widget tests override `photoPickerProvider` so tests never touch platform camera/gallery channels.
- **Why `dioProvider` + `FormData` instead of the generated Retrofit client (`photo_upload_controller.dart`)**:
  - Generated Retrofit methods (`intakeUploadsControllerUploadIntakePhoto` / `intakeUploadsControllerUploadDeliveryPhoto` in `lib/data/api/clients/openapi_client.g.dart`) take a `dart:io` `File` via `MultipartFile.fromFileSync` and do **not** expose `onSendProgress`.
  - `PhotoUploadController` posts directly through `dioProvider` (preserving bearer auth, 401 refresh retry, and crash breadcrumbs) to `/v1/admin/uploads/intake-photos` and `/v1/admin/uploads/delivery-photos` using `FormData.fromMap({'file': MultipartFile.fromBytes(...)})` (matching `@UseInterceptors(FileInterceptor('file', ...))` in `apps/api/src/uploads/uploads.controller.ts`) with `onSendProgress` driving per-tile `LinearProgressIndicator` progress.
  - Because Dio finalizes each `FormData` stream once, every retry constructs a fresh `FormData` from the in-memory bytes.
  - Enforces the `8 MB` single-photo cap (`maxPhotoUploadBytes`), max photo counts (`5` for pickup, `3` for delivery), cancellation of in-flight uploads on remove/dispose, and immediate deletion of local temp files (`deleteTempPhotoFile`, `followLinks: false`) after upload succeeds, on removal, on excess-selection trim, or on disposal.
- **Accessible UI (`photo_strip.dart`)**: `PhotoStrip` displays count (`{count} of {max}`), responsive 2/3-column thumbnails, live upload progress bar, failed tile overlay with `Retry` and `Remove` icon buttons (all hit targets `>= 48 × 48` pt), max-count notice, and `Take photo` / `Choose from library` buttons.

### 2. Part A — Full-Screen Pickup Flow (`lib/features/pickup/`)
- **Entry**: Opened from `"Mark picked up"` on `PENDING` and `PICKUP_ASSIGNED` orders (both from `OrderDetailScreen` and `TodayScreen`'s `Next up` card), pushed on the root `Navigator` (`fullscreenDialog: true`) above the bottom navigation shell.
- **Photos (`1–5`)**: Uploads immediately to `/v1/admin/uploads/intake-photos`; seeds any previously recorded intake photos from `order.intake` so re-opening or retrying keeps existing keys. Requires at least **1 uploaded photo** (`pickupBlock` parity).
- **Pieces counted + note**: Stepper initialized from `order.intake?.count` or booked non-`KG` item count (`bookedPiecesCount`), required `>= 1`, plus optional pickup note (`<= 300` chars).
- **Items editing, quoting, and price approval (`pickup_items_card.dart`, `pickup_rules.dart`, `pickup_repository.dart`)**:
  - Quantity steppers (`+/-`, `1..500`), `Remove` button (disabled when only 1 line remains so basket stays `>= 1`), `Add item` bottom sheet loading active items from `GET /v1/admin/catalog`, and `Undo changes`.
  - Every basket edit calls `POST /v1/admin/orders/{id}/items/quote` (`UpdateItemsDto` with `expectedRevision`) using a generation counter to discard stale responses, showing `"New total: ₹Y (was ₹X)"`.
  - When `quote.requiresApproval` is true (`newTotalPaise > oldTotalPaise`), displays `"The total goes up from ₹X to ₹Y. The customer must approve it in the app before pickup."` and `"Send for customer's OK"` (`PUT /v1/admin/orders/{id}/items`), blocking `"Picked up"` until the customer approves.
  - When an `OrderAdjustmentDto` has `status == PENDING_CUSTOMER`, displays `"Waiting for the customer's OK"`, locks item edits, blocks `"Picked up"`, and listens to `realtimeEventsProvider` (`OrderUpdatedEvent` for matching `orderId`) to refresh silently and unblock as soon as the customer approves (or revert to original items if declined/expired).
- **Confirm sequence**: Pinned `"Picked up"` button stays above the keyboard (`Scaffold.body` `Column` + `SafeArea`, not `bottomNavigationBar`) and executes:
  1. `PUT /v1/admin/orders/{id}/items` (**only** when items were changed; stops and enters waiting state if the server creates a `PENDING_CUSTOMER` approval)
  2. `PUT /v1/admin/orders/{id}/intake` (`count`, trimmed optional `note`, `photoKeys`)
  3. `POST /v1/admin/orders/{id}/status` (`ChangeStatusDto(status: OrderStatus.pickedUp)`)
  - If any step fails, shows which step failed (`Could not save items: ...` / `Could not save pickup count and photos: ...` / `Pickup count and photos saved, but could not mark picked up: ...`) without losing uploaded photos, returns the updated `OrderDto` to `OrderDetailScreen` on success, shows a confirmation `SnackBar`, and invalidates/refreshes `Today`.

### 3. Part B — Full-Screen Delivery Flow (`lib/features/delivery/`)
- **Entry**: Opened from `"Mark delivered"` on `OUT_FOR_DELIVERY` orders (from `OrderDetailScreen` and `TodayScreen`'s `Next up` card).
- **Delivery code, wrong-code tries, no-code reason, and Locked state (`delivery_cards.dart`, `delivery_rules.dart`)**:
  - 4-digit numeric delivery code input (`FilteringTextInputFormatter.digitsOnly`, max 4 digits, monospaced) **or** `"Customer has no code"` switch revealing a required `3–300` character reason field (`"3 to 300 characters. It stays on the order and in the audit log."`).
  - Handles `DELIVERY_CODE_WRONG` (`details.attemptsLeft`): clears the wrong code and displays `"Wrong code. N tries left."` / `"Wrong code. 1 try left."`, transitioning immediately into the **Locked** state when `attemptsLeft <= 0` or on `423` / `DELIVERY_CODE_LOCKED` or `order.deliveryCodeLocked == true`.
  - When **Locked** (after 5 wrong tries), hides the 4-digit code input and no-code toggle, shows the `Locked` danger badge and warning banner, and requires the `3–300` character confirmation reason.
- **Proof photos (`0–3`, optional, encouraged)**: Uploads immediately to `/v1/admin/uploads/delivery-photos` and sends `photoKeys` on `POST /v1/admin/orders/{id}/status` (`DELIVERED`).
- **Payment & post-delivery dues**:
  - When `amountDuePaise <= 0`: shows `"Paid in full — nothing to collect at the door."` and sends `POST /v1/admin/orders/{id}/status` with `status: DELIVERED` + `code` (or `reason`) + optional `photoKeys`.
  - When `amountDuePaise > 0`: requires selecting one of three mutually exclusive options:
    1. **Collected in cash** → `POST /v1/admin/orders/{id}/status` with `collectedCash: true` (`collectedUpi` omitted).
    2. **Paid by UPI** → optional UPI reference validated client-side against `^[A-Za-z0-9_-]{4,40}$` **before** sending any request; sends `POST /v1/admin/orders/{id}/status` with `collectedUpi: CollectedUpiDto(reference: ...)` (`collectedCash` omitted; repository asserts cash and UPI are never both set).
    3. **Not paid yet** → shows the web admin `deliver-with-dues.tsx` warning (`"Deliver with ₹X due?"` + `"The order is marked delivered and the money stays owed. The customer is reminded to pay and cannot book again until it is paid or waived."`) and required `3–300` character `"Why is money still due?"` field, calling `POST /v1/admin/orders/{id}/deliver-with-dues` (`DeliverWithDuesDto(reason, code?, withoutCodeReason?)`).
- **Completion**: Shows confirmation `SnackBar`, pops updated `OrderDto` back to `OrderDetailScreen` (now `Delivered` with no next-step button), and refreshes `Today`.

### 4. Part C — Today & Order Detail Wiring + G33 Placeholder Removal
- Replaced `DeferredNextStepKind` / `showDeferredNextStepSheet` (`lib/core/order_status_ui.dart`, `lib/features/order_detail/next_step_action.dart`) with `OrderStepFlowKind` / `openOrderStepFlow`.
- Wired `OrderDetailScreen` (`_PinnedNextStepBar`) and `TodayScreen` (`_NextUpCard`) to open `PickupScreen` and `DeliveryScreen` and apply/refresh order state on completion.
- Removed G33 placeholder strings `orderNextUpdateSheetTitle`, `orderPickupNextUpdateBody`, and `orderDeliveryNextUpdateBody` from `lib/l10n/app_en.arb`, `app_localizations.dart`, and `app_localizations_en.dart`.
- Updated the two G33 tests in `test/order_detail_screen_test.dart` and `test/today_screen_test.dart` that previously asserted the `"next update"` sheet.
- `apps/admin_app/README.md`: checked; no run-step changes were needed (`image_picker` and iOS `Info.plist` camera/library strings were already configured).

---

## File List

### Created (`apps/admin_app/`)
- `lib/features/photos/photo_picker.dart`
- `lib/features/photos/photo_upload_controller.dart`
- `lib/features/photos/photo_strip.dart`
- `lib/features/pickup/pickup_rules.dart`
- `lib/features/pickup/pickup_repository.dart`
- `lib/features/pickup/pickup_items_card.dart`
- `lib/features/pickup/pickup_screen.dart`
- `lib/features/delivery/delivery_rules.dart`
- `lib/features/delivery/delivery_repository.dart`
- `lib/features/delivery/delivery_cards.dart`
- `lib/features/delivery/delivery_screen.dart`
- `test/photo_uploader_test.dart`
- `test/pickup_flow_test.dart`
- `test/delivery_flow_test.dart`
- `test/delivery_real_provider_flow_test.dart`

### Modified (`apps/admin_app/`)
- `lib/app/screens/admin_screens.dart`
- `lib/core/order_status_ui.dart`
- `lib/features/order_detail/next_step_action.dart`
- `lib/features/order_detail/order_detail_providers.dart`
- `lib/features/order_detail/order_detail_screen.dart`
- `lib/features/today/today_screen.dart`
- `lib/l10n/app_en.arb`
- `lib/l10n/app_localizations.dart`
- `lib/l10n/app_localizations_en.dart`
- `test/test_helpers.dart`
- `test/order_detail_screen_test.dart`
- `test/today_screen_test.dart`

### Documentation
- `docs/gemini-tasks/G34-admin-delivery-steps-notes.md`

---

## Tests Expected to Fail on the Old Code (TDD RED Verification)

### A. Pure Pre-G34 Symbol Tests (compile and fail at runtime on the pre-G34 tree)
1. **`test/delivery_real_provider_flow_test.dart`** (1 test):
   - `dev sign-in -> order detail (OUT_FOR_DELIVERY, nothing due) -> deliver with code -> detail shows Delivered` — **FAILS on old code**: tapping `"Mark delivered"` on `OrderDetailScreen` opened the G33 `"Coming in the next update"` bottom sheet (`expect(find.text('Coming in the next update'), findsNothing)` fails, no `delivery-code-input` exists, and no `POST /v1/admin/orders/{id}/status` is sent).
2. **`test/delivery_flow_test.dart`** (7 tests, all written with pre-G34 imports only):
   - `1. delivery code is sent as code on status DELIVERED` — **FAILS on old code**: `"Mark delivered"` opened `"Coming in the next update"` instead of rendering `delivery-code-input` / `delivery-confirm-button` or posting `{'status': 'DELIVERED', 'code': '7392'}`.
   - `2. "Customer has no code" requires a 3-300 char reason and sends reason without code` — **FAILS on old code**: old G33 sheet had no `delivery-no-code-toggle` or `delivery-no-code-reason-input` and never posted `reason`.
   - `3. Locked hides code entry and wrong-code response shows remaining tries before locking` — **FAILS on old code**: old G33 sheet had no `delivery-code-locked-banner` or `DELIVERY_CODE_WRONG` (`attemptsLeft`) handling.
   - `4. cash and UPI bodies are correct and mutually exclusive when money is due` — **FAILS on old code**: old G33 sheet had no `delivery-pay-cash` / `delivery-pay-upi` options and sent neither `collectedCash` nor `collectedUpi`.
   - `5. invalid UPI reference is rejected before sending any API request` — **FAILS on old code**: old G33 sheet had no `delivery-upi-reference-input` or `^[A-Za-z0-9_-]{4,40}$` client-side validation.
   - `6. due money with nothing collected calls POST /deliver-with-dues with required reason` — **FAILS on old code**: old G33 sheet had no `delivery-pay-unpaid` / `delivery-dues-reason-input` and never called `POST /v1/admin/orders/{id}/deliver-with-dues`.
   - `7. 409 conflict surfaces the API error message cleanly` — **FAILS on old code**: old G33 sheet made no delivery `POST` request and had no error banner.

### B. New Feature & Updated G33 Tests (reference new G34 classes/providers or removed sheet behavior)
3. **`test/photo_uploader_test.dart`** (4 tests):
   - Fails to compile on old code (`lib/features/photos/*` did not exist); verifies live `onSendProgress` + post-upload temp file deletion, `503` failure + fresh-`FormData` retry, remove + max-count (`3`) enforcement, and delivery `photoKeys` submission.
4. **`test/pickup_flow_test.dart`** (8 tests):
   - Fails to compile on old code (`photoPickerProvider` / `PickupScreen` did not exist); verifies `"Picked up"` blocked with no photo, blocked with pieces `0`, blocked while `PENDING_CUSTOMER` price approval is open + live `order.updated` unblock, `POST /items/quote` new total + higher-total approval copy + `PUT /items` approval request, happy path with changed items (`upload -> PUT /items -> PUT /intake -> POST /status`), happy path without item edits (`upload -> PUT /intake -> POST /status`, skipping `PUT /items`), failed `PUT /intake` preserving uploaded photos & stopping before `POST /status`, and `Add item` from active `/v1/admin/catalog` + `Remove` keeping `>= 1` item.
5. **Updated G33 tests (`test/order_detail_screen_test.dart` & `test/today_screen_test.dart`)**:
   - Fail on old code because they now assert `"Coming in the next update"` does **not** appear and that tapping `"Mark picked up"` / `"Mark delivered"` opens the real `PickupScreen` / `DeliveryScreen`.

---

## Parity Checklist

### Partner App Rules & Steps (`apps/partner/src/`)

| Partner source & rule | Status | Notes / reason |
|---|---|---|
| `lib/jobs.ts` (`nextStep`): `PENDING` / `PICKUP_ASSIGNED` → Pickup flow; `PICKED_UP` → `PROCESSING`; `PROCESSING` → `READY_FOR_DELIVERY`; `READY_FOR_DELIVERY` / `DELIVERY_ASSIGNED` → `OUT_FOR_DELIVERY`; `OUT_FOR_DELIVERY` → Delivery flow | **Done** | `nextStepForOrderStatus` (`lib/core/order_status_ui.dart`); admin also handles `PENDING` and `READY_FOR_DELIVERY` directly per single-role spec |
| `lib/jobs.ts` (`pickupBlock`): `'photo'` block when `< 1` uploaded intake photo | **Done** | `evaluatePickupBlock` → `PickupBlockReason.photo` (`"Add a photo of the clothes first"`) |
| `lib/jobs.ts` (`pickupBlock`): `'approval'` block while `PENDING_CUSTOMER` price adjustment is open, auto-refreshing on `order.updated` | **Done** | `evaluatePickupBlock` → `PickupBlockReason.approval` (`"Waiting for the customer's OK"`) + `realtimeEventsProvider` listener in `PickupScreen` |
| `lib/jobs.ts` (`pickupBlock`): `'draft'` block when item edits are unquoted or require customer approval | **Done** | `PickupBlockReason.checkingQuote` / `quoteError` / `sendApprovalFirst`; non-approval item reductions save automatically in Step 1 (`PUT /items`) when `"Picked up"` is tapped |
| `components/pickup-step.tsx`: `1–5` intake photos uploaded immediately with progress, thumbnail, remove, and retry | **Done** | `PhotoUploadController` + `PhotoStrip` (`maxPickupPhotos = 5`, `/v1/admin/uploads/intake-photos`) |
| `components/pickup-step.tsx`: pieces counted stepper (`>= 1` required) + optional pickup note (`<= 300` chars) | **Done** | `_PiecesAndNoteCard` + `PickupBlockReason.pieces` when `piecesCount < 1` |
| `components/pickup-step.tsx`: edit line quantities (`+/-`), add from active catalogue, remove line (keeping `>= 1`), undo changes, live `POST /items/quote`, higher-total warning | **Done** | `PickupItemsCard` (`GET /v1/admin/catalog`, `POST /v1/admin/orders/{id}/items/quote`) |
| `components/pickup-step.tsx`: save items (if changed) → record intake → mark `PICKED_UP`, preserving photos and showing step failure | **Done** | `PickupScreen._confirmPickedUp` |
| `components/deliver-sheet.tsx`: 4-digit delivery code OR `"Customer has no code"` with required `3–300` char reason | **Done** | `DeliveryCodeSectionCard` + `evaluateDeliveryBlock` |
| `app/(app)/order/page.tsx`: `DELIVERY_CODE_WRONG` (`details.attemptsLeft`) remaining tries count + 5-wrong-tries **Locked** state hiding code entry | **Done** | `interpretDeliveryFailure` + `DeliveryScreen` (`_isCodeLocked`) |
| `components/deliver-sheet.tsx`: handover proof photos (`0–3`), optional for admin (required for partner), encouraged in UI, sent as `photoKeys` | **Done** | `PhotoStrip` (`maxDeliveryPhotos = 3`, `/v1/admin/uploads/delivery-photos`) |
| `components/deliver-sheet.tsx`: `"Collected in cash"` (`collectedCash: true`) vs `"Paid by UPI"` (`collectedUpi: {reference?}`, `^[A-Za-z0-9_-]{4,40}$`), mutually exclusive | **Done** | `DeliveryPaymentSectionCard` + client-side `isValidUpiReference` check before sending |
| `components/payment-link-slot.tsx`: static shop UPI QR image (`NEXT_PUBLIC_SHOP_UPI_ID`) | **Left out** | Mobile admin build has no configured shop UPI VPA env define (`lib/app/env.dart`); staff collect via their shop QR / terminal and record `"Paid by UPI"` + optional UTR reference |
| `app/(app)/order/page.tsx`: partner job-offer accept/decline, cash-in-hand ledger, handover to office | **Left out** | Explicitly excluded by brief & `docs/2026-12-09-team-app-spec.md` (single admin role; no partners, job offers, dispatch, or cash-handover) |

### Web Admin Order Detail Actions (`apps/admin/src/app/(app)/orders/[id]/_components/`)

| Web admin component & action | Status | Notes / reason |
|---|---|---|
| `items-card.tsx`: edit item quantities, add from active catalogue, remove keeping `>= 1`, live `POST /items/quote`, higher-total customer approval notice, `PUT /items` with `expectedRevision` | **Done** | Integrated into `PickupScreen` (`PickupItemsCard`) |
| `intake-card.tsx`: pieces counted (defaulting to booked non-`KG` pieces), optional note, `1–5` uploaded intake `photoKeys` via `PUT /intake` | **Done** | Integrated into `PickupScreen` |
| `delivery-photos-card.tsx`: view saved delivery proof photos on Order detail; upload `0–3` proof photos during delivery | **Done** | Read view in `OrderDeliveryPhotosCard` (G33); upload + `photoKeys` in `DeliveryScreen` (G34) |
| `deliver-with-dues.tsx`: deliver when `amountDuePaise > 0` and nothing collected via `POST /v1/admin/orders/{id}/deliver-with-dues` with warning copy and required `3–300` char reason (+ `code` or `withoutCodeReason`) | **Done** | `"Not paid yet"` option in `DeliveryPaymentSectionCard` + `DeliveryRepository.deliverWithDues` |
| `payments-card.tsx`: collect cash (`collectedCash: true`) or shop UPI (`collectedUpi: {reference?}`) at delivery | **Done** | `DeliveryPaymentSectionCard` + `DeliveryRepository.markDelivered` |
| `payments-card.tsx` / `dues-dialogs.tsx`: standalone post-delivery `"Record cash"`, `"Confirm shop UPI"`, `"Waive dues"`, `"Record refund"` dialogs on Order detail | **Left out** | Out of G34 scope (G34 covers pickup and delivery step flows; standalone payment/dues/refund management belongs to later Orders/Payments/Dues tasks) |
| `items-card.tsx` / `intake-card.tsx`: standalone mid-workshop (`PROCESSING`) item/intake editing from Order detail | **Left out** | Out of G34 scope (G34 brief scopes items & intake to the Pickup flow from `"Mark picked up"`) |

---

## Anything Unsure / API Notes for Simulator & Commands for Claude

1. **API status guard on `PUT /v1/admin/orders/{id}/intake` for unassigned `PENDING` orders (`apps/api/src/orders/intake.ts`)**:
   - Per G34 brief Part A.4 & Tests (`upload -> PUT /items -> PUT /intake -> POST /status` in that order so a failed `PUT /intake` never transitions the order to `PICKED_UP` without photos/count), `PickupScreen` calls `PUT /intake` before `POST /status (PICKED_UP)`.
   - In `apps/api/src/orders/intake.ts` line 5, `INTAKE_STATUSES` is currently `[OrderStatus.PICKUP_ASSIGNED, OrderStatus.PICKED_UP, OrderStatus.PROCESSING]` (omitting `OrderStatus.PENDING`, noted as untouched in `G31-admin-delivery-api-notes.md` line 43).
   - `apps/api` was intentionally **not** modified here to keep the diff strictly inside `apps/admin_app`. When testing pickup on an unassigned `PENDING` order against the live local API in the simulator, `PUT /intake` will return `409 INTAKE_NOT_ALLOWED` unless `OrderStatus.PENDING` is included in `INTAKE_STATUSES` in `apps/api/src/orders/intake.ts` (orders in `PICKUP_ASSIGNED` succeed immediately).
2. **`POST /v1/admin/orders/{id}/deliver-with-dues` and `photoKeys`**:
   - `DeliverWithDuesDto` (`apps/api/src/dues/dues.dto.ts`) accepts `{ reason, code?, withoutCodeReason? }` and does not accept `photoKeys` (unlike `ChangeStatusDto`). When `"Not paid yet"` is selected and proof photos were added, `DeliveryScreen` displays a clear hint (`deliveryPhotosNotSavedWithDuesHint`) and submits `DeliverWithDuesDto` cleanly without unknown fields.
3. **Commands for Claude to run**:
   ```bash
   cd apps/admin_app
   flutter pub get
   flutter gen-l10n
   flutter analyze
   flutter test
   ```

---

## Skills used

Skills used: `incremental-implementation`, `test-driven-development`, `code-review-and-quality`, `code-simplification`, `debugging-and-error-recovery`, `security-and-hardening`, `doubt-driven-development`, `frontend-ui-engineering`, `performance-optimization`, `source-driven-development`, `ui-typography`.

---

## Claude review (10 Dec)

Checked: TDD red run (new tests fail on the G33 code), `flutter analyze` clean, 92 tests pass, and both flows on the iPhone 17 simulator against the local API.

Fixed in review:
- **Forms in lazy `ListView`s.** Fields below the fold were not built, so tests could not find `delivery-pay-upi` and similar, and field state could be lost on scroll. Delivery and Pickup forms are now `SingleChildScrollView` + `Column`.
- **Wrong-code message.** The admin status endpoint refuses a wrong code but does not count it (staff can always deliver without a code with a reason), so `attemptsLeft` never goes down. The app showed "5 tries left" after a wrong code. It now shows the API's message ("Check it with the customer, or deliver without it and give a reason"); the 0-left Locked state is kept. Removed the two unused tries-left strings.
- **Pickup on a PENDING order failed** with `INTAKE_NOT_ALLOWED`: the API only accepted the pickup count from `PICKUP_ASSIGNED`. With one admin doing every pickup there is no assignment step, and the state machine already allows ADMIN `PENDING → PICKED_UP`. API `INTAKE_STATUSES` now includes `PENDING` (unit test first, e2e updated to test a late status instead; 261 e2e pass). The web admin intake card follows the same rule.
- `dart fix` lint cleanups.

Simulator: wrong code shows the API message; right code (ID001014) delivers and Today moves to the next job; pickup of ID001031 with one library photo uploads, unlocks "Picked up", saves the count and moves the order to Picked up.

Follow-up (API): `DeliverWithDuesDto` has no `photoKeys`, so proof photos are not saved when delivering with dues. The app says so in a hint.

Fixed 11 Dec 2026: `deliver-with-dues` takes `photoKeys` (0 to 3, the same rules as the ordinary delivery, claimed in the same transaction), the app sends them, and the hint is gone.
