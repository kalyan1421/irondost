# G33 — IronDost Admin App: Today Board, Order Detail, Simple Next Steps (+ Audit Fixes)

## What Was Built

### Part A — Design Audit Fixes
1. **Bottom navigation bar height (`lib/app/shell.dart`)**:
   - **Root cause**: `AdminShell.build` passed its outer `BuildContext` (above `Scaffold`) to `MediaQuery.of(context).copyWith(textScaler: clampedScaler)` inside `Scaffold.bottomNavigationBar`. That overwrote `Scaffold`'s internal `MediaQuery.removePadding(removeTop: true)` and re-introduced the ~62–64 pt top status-bar / Dynamic Island padding into `NavigationBar`'s internal `SafeArea(top: true, bottom: true)` (`64 top + 64 bar + 34 bottom = 162 pt`).
   - **Fix**: Wrapped the `MediaQuery` override in a `Builder` using the `Scaffold`-scoped `navContext` with `.removePadding(removeTop: true).copyWith(textScaler: clampedScaler)` inside the `DecoratedBox` (retaining the hairline top border). Total height is now `IdSize.bottomNav` (`64`) + bottom safe-area inset (`34`).
2. **Offline vs. server-down classification (`lib/data/api_failure.dart`)**:
   - Added connection-error inspection so `SocketException`s with `ECONNREFUSED` (Darwin `61`, Linux/Android `111`, Windows `10061`), `ECONNRESET` (`54` / `104` / `10054`), `EPIPE` (`32`), or matching message text (`Connection refused`, `Connection reset`, `Broken pipe`, `Connection closed before full header`), as well as `HttpException`, `TlsException`, and `DioExceptionType.badCertificate`, map to `ApiFailureKind.server` (`signInErrorServer` / `apiErrorServer`).
   - Genuine network-absence errors (`Network is unreachable`, `Failed host lookup`, no-detail `connectionError`) continue mapping to `ApiFailureKind.offline` (`signInErrorOffline` / `apiErrorOffline`).
3. **Unified placeholder copy (`lib/l10n/app_en.arb`, `lib/app/screens/admin_screens.dart`)**:
   - Replaced developer-facing strings mentioning `"admin API"` and `"follow-up task"` across `MoreSectionScreen`, `OrdersScreen`, and `NewOrderScreen` with `"This screen is on its way. Use the web admin for now."`
4. **Sub-page title spacing & `MeScreen` polish (`lib/app/screens/admin_screens.dart`, `lib/features/realtime/realtime.dart`, `lib/design/widgets/surfaces.dart`)**:
   - Set `titleSpacing: 0` on `AppBar`s with a leading back button (`MoreSectionScreen` and `OrderDetailScreen`).
   - Added `RealtimeStatus { connected, connecting, off }` and `realtimeStatusProvider` (preserving `realtimeConnectedProvider`), plus optional `Widget? trailing` on `IdListRow`.
   - On `MeScreen`: removed the duplicate `IronDost Admin · <version>` footer, added a status dot (`c.success` green when connected, `c.warning` amber when connecting, `c.textMuted` grey when off) on the `"Live updates"` row, and hid the `"Environment"` flavor chip (and `(prod)` suffix) when flavor is `prod` (`AppEnv.isProd`).

### Part B — Today Board (`/today`)
- **IST business date**: `istToday` (`lib/core/format.dart`) computes `YYYY-MM-DD` in `Asia/Kolkata` (`UTC+05:30`) via injectable `istClockProvider`, independent of the device's local timezone.
- **Parallel data fetch (`TodayRepository`)**:
  - `GET /v1/admin/dashboard`
  - `GET /v1/admin/orders` for *Pickups today* (`pickupFrom = today`, `pickupTo = today`, `status = [PENDING, PICKUP_ASSIGNED]`, `excludeCancelled = true`)
  - `GET /v1/admin/orders` for *At the workshop* (`status = [PICKED_UP, PROCESSING, READY_FOR_DELIVERY]`, `excludeCancelled = true`)
  - `GET /v1/admin/orders` for *Deliveries today* (`deliveryFrom = today`, `deliveryTo = today`, `status = [READY_FOR_DELIVERY, DELIVERY_ASSIGNED, OUT_FOR_DELIVERY]`, `excludeCancelled = true`)
- **UI & interactions (`TodayScreen`)**:
  - **Next up** card at the top for the earliest pickup or delivery stop sorted by slot window, showing leg (`Pickup` / `Delivery`), Express badge, order number, customer name, area, slot time, `Call` (`tel:`), `Directions` (Google Maps), and the next-step action button.
  - **Needs attention** strip (responsive 2×2 grid collapsing to 1 column on narrow viewports or large text scale) for *Open issues*, *Waiting for price approval*, *Refunds due*, and *Undelivered alerts*; tapping any tile routes to `/orders?<filter>=1` (`openIssues=1`, `approvalPending=1`, `refundDue=1`, `undeliveredAlerts=1`) ready for G35.
  - **Three time-ordered sections** (*Pickups today*, *At the workshop*, *Deliveries today*) with item counts, order number, Express badge, customer name, area, slot, and status chip. Tapping any row pushes `/orders/:id`.
  - Pull-to-refresh + debounced (`300 ms`, overridable via `todayRealtimeDebounceProvider`) silent refresh on `order.updated` and `issue.updated` without flashing the full-screen loading skeleton.
  - Loading skeleton, empty state (`"Nothing scheduled today"`), error state with `Retry`, and populated data state.

### Part C — Order Detail (`/orders/:id`) & Simple Next Steps
- **Full-screen detail routing (`lib/app/router.dart`)**: Attached a per-router `rootNavigatorKey` to `GoRouter` and `parentNavigatorKey: rootNavigatorKey` on the `:id` child route of `/orders` so `OrderDetailScreen` pushes cleanly over the bottom tab bar (preventing stacked bottom bars while preserving deep links and `/orders/:id` push notification routing).
- **Read cards in web parity order (`lib/features/order_detail/order_detail_cards.dart`)**:
  1. **Header**: order number, status chip, Express badge, placed timestamp & source (`in the app` vs `by phone`), `Total` / `Paid` / `Due` summary in ₹, and cancelled-refund / post-delivery-dues / waived-dues callouts.
  2. **Customer**: name, formatted Indian phone (`+91 98765 43210` or `"No number yet"`), and **Call** button (`tel:`).
  3. **Address**: label chip, full formatted address, landmark, and **Directions** button launching `https://www.google.com/maps/search/?api=1&query=<lat>,<lng>` when coordinates exist or `?api=1&query=<encoded formatted address>` otherwise (renders separate pickup/delivery blocks when addresses differ).
  4. **Schedule**: pickup & delivery dates/slots, turnaround hours, delivery-too-soon warning, pickup instructions, service-area/capacity override notes, and cancellation reason.
  5. **Items**: unit summary (`items` / `pairs` / `sets` / `kg`), latest price-approval banner if present, line items (`qty × unitPrice` and line total), and bill breakdown (`Subtotal`, `Discount`, `Travel charge` / `Free`, `Express charge`, `Total`).
  6. **Care note** (when text or photos exist): customer workshop note and photo thumbnails.
  7. **Intake** (when recorded): counted pieces, timestamp & staff name, note, and intake photo thumbnails (plus **Delivery photos** card when delivery proof photos exist).
  8. **Payments**: payment method, `Paid` / `Due` (and `Refunded` when applicable), payment-status & due-state chips, captured payment rows, and refund rows.
  9. **Delivery code** (when present and not cancelled): monospaced code, 5-wrong-attempts `Locked` warning, and no-code delivery reason.
  10. **Timeline**: chronological events with status chip (or `"Order edited"`), IST timestamp, actor role, and note.
- **Pinned Next-step bar (`lib/features/order_detail/order_detail_screen.dart`, `next_step_action.dart`)**:
  - `PENDING` / `PICKUP_ASSIGNED` → `"Mark picked up"` → opens bottom sheet (`"Pickup with photos comes in the next update"`), sends **no** API request.
  - `PICKED_UP` → `"Mark at workshop"` (`PROCESSING`)
  - `PROCESSING` → `"Mark ready"` (`READY_FOR_DELIVERY`)
  - `READY_FOR_DELIVERY` / `DELIVERY_ASSIGNED` → `"Mark out for delivery"` (`OUT_FOR_DELIVERY`)
  - `OUT_FOR_DELIVERY` → `"Mark delivered"` → opens `"next update"` bottom sheet, sends **no** API request.
  - `DELIVERED` / `CANCELLED` → hidden.
  - Simple steps prompt `"Mark order #123 at workshop?"` / `"Mark order #123 ready?"` / `"Mark order #123 out for delivery?"`, show an in-button progress indicator while `POST /v1/admin/orders/{id}/status` is in flight, refresh the order (and invalidate Today) on success, and surface the API error message (inline banner + `SnackBar`) on failure (e.g., `409`).
- **Live updates & states**: Silent refetch on `order.updated` when `event.orderId == orderId`; loading skeleton, `404` *Order not found* state, and error state with `Retry`.

---

## File List

### Created (`apps/admin_app/`)
- `lib/core/external_launcher.dart`
- `lib/core/format.dart`
- `lib/core/order_status_ui.dart`
- `lib/features/today/today_repository.dart`
- `lib/features/today/today_providers.dart`
- `lib/features/today/today_screen.dart`
- `lib/features/order_detail/next_step_action.dart`
- `lib/features/order_detail/order_detail_repository.dart`
- `lib/features/order_detail/order_detail_providers.dart`
- `lib/features/order_detail/order_detail_cards.dart`
- `lib/features/order_detail/order_detail_screen.dart`
- `test/part_a_audit_fixes_test.dart`
- `test/me_screen_test.dart`
- `test/today_screen_test.dart`
- `test/order_detail_screen_test.dart`
- `test/today_order_flow_test.dart`

### Modified (`apps/admin_app/`)
- `lib/app/router.dart`
- `lib/app/shell.dart`
- `lib/app/screens/admin_screens.dart`
- `lib/data/api_failure.dart`
- `lib/design/widgets/surfaces.dart`
- `lib/features/realtime/realtime.dart`
- `lib/l10n/app_en.arb`
- `lib/l10n/app_localizations.dart`
- `lib/l10n/app_localizations_en.dart`
- `test/test_helpers.dart`
- `test/widget_test.dart`
- `test/realtime_and_push_test.dart`

### Documentation
- `docs/gemini-tasks/G33-admin-today-order-notes.md` (`apps/admin_app/README.md` needed no run-step changes)

---

## Tests Expected to Fail on the Old Code (TDD RED Verification)

1. **`test/part_a_audit_fixes_test.dart`** (written using **only pre-G33 symbols** so it compiles and runs unchanged on the pre-G33 tree):
   - **Test 1 (`1. bottom navigation area height equals IdSize.bottomNav + 34 without top safe-area band`)** — **FAILS on old code**: when `view.padding` has `top: 64, bottom: 34`, `NavigationBar` height was `162.0` (`64 + 64 + 34`) instead of `98.0` (`IdSize.bottomNav + 34`).
   - **Test 2 (`2. Connection refused and 5xx map to server failure, while unreachable and DNS lookup failure map to offline`)** — **FAILS on old code**: `ApiFailure.from` mapped every `DioExceptionType.connectionError` unconditionally to `ApiFailureKind.offline` (`"You are offline..."`), even for `SocketException('Connection refused', osError: OSError(..., 61))`.
   - **Test 3 (`3. More sub-pages show unified coming-soon copy and never display "API" or "task"`)** — **FAILS on old code**: `MoreSectionScreen` rendered `"Settings management connects to the IronDost admin API in a follow-up task."`, failing both the exact copy check and the no-`"API"` / no-`"task"` assertions.
   - **Test 4a (`4a. More sub-page AppBar places title next to back arrow (titleSpacing: 0)`)** — **FAILS on old code**: `MoreSectionScreen`'s `AppBar` left `titleSpacing` as `null` (default Material spacing `16`), not `0`.
   - **Test 4b (`4b. Me screen removes duplicate version footer, shows live-updates status dot, and respects AppEnv.isProd`)** — **FAILS on old code**: old `MeScreen` rendered the duplicate footer `'IronDost Admin · 1.0.0'`, had no `'me-live-updates-dot'` status indicator, and (when run with `--dart-define=FLAVOR=prod`) unconditionally rendered `StatusChip(label: 'prod')`.
2. **`test/me_screen_test.dart`** — **FAILS to compile/pass on old code**: old `MeScreen` had no `flavor` parameter or `RealtimeStatus` dot, always showed the `StatusChip` even in `prod`, and rendered the duplicate version footer.
3. **`test/today_screen_test.dart`** — **FAILS on old code**: old `TodayScreen` was a static placeholder (`EmptyState` saying `"Nothing scheduled yet"`, not `"Nothing scheduled today"`), made zero `/v1/admin/dashboard` or `/v1/admin/orders` calls, had no IST clock handling, no *Next up* card, no *Needs attention* strip, no sections/counts, and ignored `order.updated` events.
4. **`test/order_detail_screen_test.dart`** — **FAILS on old code**: old app only had `OrderDetailPlaceholderScreen` showing `"Full order details for {orderId} arrive in the next update."` with no API fetch, no cards, no `Call`/`Directions` launchers, no 404/error handling, and no next-step status actions or G34 sheets.
5. **`test/today_order_flow_test.dart`** — **FAILS on old code**: after dev sign-in, `/today` showed only the static placeholder instead of fetching pickups from `/v1/admin/orders` and navigating to `OrderDetailScreen`.

---

## Web Parity Checklist

### Today (`/today` vs `apps/admin/src/app/(app)/page.tsx`)

| Web element / action | Status | Notes / reason |
|---|---|---|
| IST (`Asia/Kolkata`) business day calculation | **Done** | `istToday` (`UTC+05:30`) via `istClockProvider`, independent of device timezone |
| **Next up** top card (earliest pickup/delivery by slot, customer, area, slot, Call, Directions, next-step button) | **Done** | Added at top per mobile admin brief so the single operator sees their immediate next stop first |
| **Needs attention** strip: Open issues (`openIssues=1`), Waiting for price approval (`approvalPending=1`), Refunds due (`refundDue=1`), Undelivered alerts (`undeliveredAlerts=1`) | **Done** | Counts from `GET /v1/admin/dashboard`; tapping navigates to `/orders?<filter>=1` (G35 implements the filtered list) |
| **Pickups today** section (`pickupFrom/To = today`, `PENDING`, `PICKUP_ASSIGNED`, count, time-ordered rows, tap → detail) | **Done** | Matches web query and sorting by slot window |
| **At the workshop** section (`PICKED_UP`, `PROCESSING`, `READY_FOR_DELIVERY`, count, time-ordered rows, tap → detail) | **Done** | Matches web workshop statuses (`excludeCancelled: true`) |
| **Deliveries today** section (`deliveryFrom/To = today`, `READY_FOR_DELIVERY`, `DELIVERY_ASSIGNED`, `OUT_FOR_DELIVERY`, count, time-ordered rows, tap → detail) | **Done** | Matches web delivery query and sorting |
| Pull-to-refresh & live `order.updated` / `issue.updated` silent refresh (debounced, no flicker) | **Done** | `RefreshIndicator` + 300 ms debounced `refreshSilently()` |
| Loading skeleton, empty (`"Nothing scheduled today"`), error + Retry | **Done** | Covered by widget tests |
| Web *New phone / walk-in order* button | **Left out** | Dedicated bottom-nav **New order** tab (`/new`) already exists in the mobile shell |
| Web *Partners online* tile & *Assign partner* / partner names on rows | **Left out** | Single-role admin app; brief & spec exclude all partner/dispatch features |
| Web *Orders across stages* pipeline bar & *Last 14 days* chart | **Left out** | Desktop dashboard analytics; mobile Today focuses on actionable stops + Needs attention (`Insights` lives under `More` in a later task) |

### Order Detail (`/orders/:id` vs `apps/admin/src/app/(app)/orders/[id]/page.tsx` & `_components/*`)

| Web card / button | Status | Notes / reason |
|---|---|---|
| **1. Header**: order number, status chip, Express badge, placed time & source (`in the app` / `by phone`), `Total` / `Paid` / `Due`, cancelled-refund / post-delivery-dues / waived-dues callouts | **Done** | `OrderHeaderCard` |
| **2. Customer**: customer name, formatted phone (`+91 98765 43210` / `"No number yet"`), deleted-customer fallback, **Call** button (`tel:`) | **Done** | `OrderCustomerCard` |
| Web Customer `"View profile →"` link | **Left out** | Customers screen under `More` is not built yet (later task) |
| **3. Address**: address label, formatted address, landmark, **Directions** button (Google Maps URL from `lat,lng` or formatted address text fallback), separate pickup/delivery blocks when different | **Done** | `OrderAddressCard` |
| **4. Schedule**: pickup & delivery dates/slots, turnaround (`Express` vs standard), `deliveryTooSoon` warning, pickup instructions, outside-area & capacity override reasons, cancellation reason | **Done** | `OrderScheduleCard` |
| **5. Items**: unit quantity summary, latest price-approval status callout, item rows with unit & line prices, bill summary (`Subtotal`, `Discount`/promo, `Travel charge`/`Free`, `Express charge`, `Total`) | **Done** | `OrderItemsCard` |
| **6. Care note**: customer workshop note + photo thumbnails | **Done** | `OrderCareNoteCard` (shown when note or photos exist) |
| **7. Intake**: piece count, recorded timestamp & staff name, note, intake photo thumbnails (+ **Delivery photos** card when delivery proof photos exist) | **Done** | `OrderIntakeCard` & `OrderDeliveryPhotosCard` |
| **8. Payments**: method, `Paid` / `Due` / `Refunded`, payment-status & due-state chips, captured payments list, refunds list | **Done** | `OrderPaymentsCard` |
| **9. Delivery code**: 4-digit code, 5-wrong-attempts `Locked` badge & warning, no-code delivery reason | **Done** | `OrderDeliveryCodeCard` (shown when present and not cancelled) |
| **10. Timeline**: chronological status changes & edits, IST timestamps, actor labels, notes | **Done** | `OrderTimelineCard` |
| **Web Partners card** (pickup/delivery partner assignment, job-offer history, dispatch failure) | **Left out** | Explicitly excluded by brief & team-app spec (no partners/dispatch in this app) |
| **Pinned Next-step button**: `Mark at workshop` (`PROCESSING`), `Mark ready` (`READY_FOR_DELIVERY`), `Mark out for delivery` (`OUT_FOR_DELIVERY`) with confirm dialog, progress spinner, refresh, and API error display | **Done** | `_PinnedNextStepBar` |
| **Pinned Next-step button (G34 placeholders)**: `Mark picked up` (`PENDING` / `PICKUP_ASSIGNED`) and `Mark delivered` (`OUT_FOR_DELIVERY`) opening `"next update"` bottom sheet with **no** API call | **Done** | Deferred to **G34** (pickup photos/items & delivery code/proof photo/cash/UPI) per brief |
| Web *Edit items / Send price request*, *Cancel order*, *Record cash*, *Confirm shop UPI*, *Record refund*, *Waive dues*, *Step back* | **Left out** | G33 specifies a **read view + simple forward next steps**; mutations and payment/refund recording belong to G34+ tasks |
| Web *Print tag / receipt* buttons | **Left out** | Browser `window.print()` desktop thermal-printer feature, not applicable on mobile |
| Live refresh on `order.updated` for matching `orderId`, `404` Not found, error + `Retry`, loading skeleton | **Done** | Covered by widget tests |

---

## Unchecked / Commands for Claude to Run

Because shell commands could not be executed in this environment, please run:

```bash
cd apps/admin_app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter test --dart-define=FLAVOR=prod test/part_a_audit_fixes_test.dart
```

Items to spot-check in `flutter gen-l10n` / simulator:
- `lib/l10n/app_localizations.dart` and `lib/l10n/app_localizations_en.dart` were hand-updated to match `lib/l10n/app_en.arb` (every placeholder typed as `"String"`). Running `flutter gen-l10n` will overwrite them with canonical doc comments and identical signatures.
- Visual check on iOS simulator (with Dynamic Island / home indicator insets) that the bottom `NavigationBar` sits flush at `64 + bottomInset` with its top border and that `OrderDetailScreen` covers the tab bar cleanly when pushed from Today.

---

## Skills used

Skills used: `incremental-implementation`, `test-driven-development`, `code-review-and-quality`, `code-simplification`, `debugging-and-error-recovery`, `security-and-hardening`, `doubt-driven-development`, `frontend-ui-engineering`, `performance-optimization`, `ui-typography`, `source-driven-development`.

---

## Claude review (10 Dec)

**Red check:** ran `part_a_audit_fixes_test.dart` on the pre-G33 tree. All 5 failed for the stated reasons (bar 162 vs 98 pt, refused connection → offline, old copy, `titleSpacing` null, version footer).

**Fixes made in review**
- Today empty state crashed (`SliverFillRemaining(hasScrollBody: false)` around `EmptyState`, which uses `LayoutBuilder`; intrinsic height not supported). Switched to `hasScrollBody: true`. That fixed 9 of the 11 failing tests.
- Two flaky tests: status POST asserted after a single pump (the fake adapter reads the body asynchronously), and the Directions fallback re-pumped into the same `ProviderScope`. Fixed the pumps.
- **Bug (simulator):** status change sent `"code": null, "reason": null`, and the API rejects present `code`/`reason` unless the order is being delivered. Added `build.yaml` (json_serializable `include_if_null: false`) and regenerated, so no request body sends unset fields. Test: `request_body_nulls_test.dart`.
- **Bug (simulator):** a READY_FOR_DELIVERY order due today showed under both "At the workshop" and "Deliveries today". Workshop now drops orders listed in deliveries, and its count is adjusted (test added to `today_screen_test.dart`).
- Confirm title said "Mark order #ID001012 ready?". Order numbers carry their own prefix, so the `#` is dropped.

**Checked on the simulator** (iPhone 17, local API from current main): Today with real data (Next up, Needs attention, 3 sections, no band above the tab bar), order detail cards, Mark ready → status changes and the button becomes "Mark out for delivery".

**Result:** analyze clean, 72 tests pass.
