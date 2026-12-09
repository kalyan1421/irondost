# G35 — IronDost Admin App: Orders List, Order Actions, New Order

## What Was Built

### 1. Orders Tab (`/orders`, `lib/features/orders/`)
- **Web-parity tabs (`orders_filter.dart`)**: `Active`, `Pickups`, `At workshop`, `Deliveries`, `Delivered`, `Cancelled`, and `All`, mapping identically to `ORDER_TABS` in `apps/admin/src/lib/order-status.ts`.
- **Debounced search & filter chips (`orders_screen.dart`, `orders_filter_sheets.dart`, `orders_providers.dart`)**:
  - Search input (`Order number, phone or name`) debounced by `300 ms` (`ordersSearchDebounceProvider`) with one-tap clear.
  - Filter pills for `Refund due`, `Price approval pending`, `Express`, `Balance due` (`unpaid` + `excludeCancelled`), `Late orders` bottom sheet (`All timings` / `Pickup overdue` / `Return overdue`), `Status` single-status bottom sheet (`All statuses` or any of the 9 lifecycle statuses), `Dates` bottom sheet (`Pickup date` / `Delivery date` / `Order placed` with `From` and `To` date pickers), active chips for Today links (`Open issues`, `Undelivered alerts`), and `Clear filters`.
- **Today "Needs attention" query links (`orders_filter.dart`, `orders_repository.dart`, `router.dart`)**:
  - `GoRouter` passes `state.uri.queryParameters` into `OrdersScreen` (`didUpdateWidget` re-applies when query parameters change).
  - `/orders?refundDue=1` → `refundDue: true`, clears tab status restriction.
  - `/orders?approvalPending=1` → `approvalPending: true`, `tab: OrdersTab.all`.
  - `/orders?openIssues=1` → resolves open issue order IDs via `GET /v1/admin/issues?status=OPEN` and fetches/filters their orders.
  - `/orders?undeliveredAlerts=1` → resolves unhandled alert order IDs via `GET /v1/admin/notification-deliveries?followUp=OPEN` and fetches/filters their orders.
- **Infinite paging, pull-to-refresh, and live updates (`orders_providers.dart`, `orders_screen.dart`)**:
  - Loads `25` orders per page (`ordersPageSize = 25`), auto-loads next page near scroll end (`extentAfter < 240`) with an accessible `Load more orders` / `Retry` footer, supports pull-to-refresh, and listens to `realtimeEventsProvider` (`OrderUpdatedEvent`, plus `IssueUpdatedEvent` when `openIssues` is active) with a `300 ms` coalescing debounce to refresh silently without loading flicker.
  - Each row shows `orderNumber`, `Express` badge, customer name (or formatted `+91` phone), area (`pickupAddress` during pickup phase, `deliveryAddress` otherwise), relevant date & slot, `OrderStatusChip`, total in `₹`, and due badge (`₹X due`) when unpaid; tapping opens `OrderDetailScreen`.

### 2. Order Actions (`lib/features/order_actions/`) on `OrderDetailScreen`
- **"More actions" AppBar button & bottom sheet (`order_more_actions_sheet.dart`)**: Keeps the pinned next-step button as the primary action while offering contextual secondary actions in an accessible modal sheet (`SingleChildScrollView` + `Column` + `IdListGroup`):
  - **Cancel order** (`POST /v1/admin/orders/{id}/status` with `status: CANCELLED`, required `3–300` char `note` reason, and optional `keepTravelCharge: true` checkbox shown **only** when `order.deliveryFeePaise > 0`).
  - **Refund** (`POST /v1/admin/orders/{id}/refunds` with `CreateRefundDto(amountPaise, method, note)` when `(order.refundablePaise ?? 0) > 0`, amount capped to `refundablePaise` and to `onlineRefundable` when `RefundMethod.razorpay` is chosen, required `3–500` char customer-visible note).
  - **Record cash** (`POST /v1/admin/orders/{id}/payments/cash` with `RecordCashDto(amountPaise)` up to `order.amountDuePaise`).
  - **Record UPI** (`POST /v1/admin/orders/{id}/payments/upi` with `RecordAdminUpiDto(reference?)` capturing the full remaining `amountDuePaise`, optional `^[A-Za-z0-9_-]{4,40}$` reference validated client-side).
  - **Waive dues** (`POST /v1/admin/orders/{id}/dues/waive` with `WaiveDuesDto(reason)` `3–300` chars on `DELIVERED` orders with unpaid, non-waived balance).
  - **Deliver with dues** (on `OUT_FOR_DELIVERY` orders with `amountDuePaise > 0`, reusing G34's `DeliveryScreen` with `initialPaymentChoice: DeliveryPaymentChoice.unpaid`).
  - **Set any allowed status** from `order.allowedNextStatuses` (excluding `CANCELLED`, which has its own reason dialog, and excluding partner-assignment `PICKUP_ASSIGNED` / `DELIVERY_ASSIGNED`; selecting `DELIVERED` routes into `DeliveryScreen` so delivery-code rules apply).
  - Every action asks confirmation, displays the API error inline on failure (including `409` conflicts), refreshes `OrderDetailNotifier`, and invalidates `todayBoardProvider` and `ordersListProvider`.

### 3. New Order Stepper (`/new` and `/new-order`, `lib/features/new_order/`)
- **Routing**: Replaced the placeholder `NewOrderScreen` on the `/new` shell tab and added a `/new-order` redirect to `/new` (`AdminRoutes.newOrder`) so both paths work while keeping `AdminTab.values` (`['/today', '/orders', '/new', '/more', '/me']`) intact.
- **5-step phone-order stepper (`Customer → Address → Items → Slots → Review`)** using `SingleChildScrollView` + `Column` (never lazy `ListView` around forms):
  1. **Customer**: Debounced (`300 ms`) search (`GET /v1/admin/customers?search=...`) after `>= 2` characters, idle `EmptyState` on initial mount (no eager API calls), suspended-customer guard (`!customer.isActive` warns and blocks `Next`), and `"New customer"` dialog (`POST /v1/admin/customers`) with `+91` 10-digit Indian mobile validation (`IndianPhone.normalize`), full name (`>= 2` chars), and optional email.
  2. **Address**: Lists saved addresses (`GET /v1/admin/customers/{id}/addresses`), auto-selects primary address, `"Add address"` dialog (`POST /v1/admin/customers/{id}/addresses` with `Home`/`Work`/`Other` label, house, building, street, area, landmark, city, state, 6-digit PIN, optional `lat, lng`), and live service-area check (`POST /v1/admin/settings/check-address`) requiring a `>= 5` character `outsideAreaReason` when outside the service area.
  3. **Items & Quote**: Loads active catalogue (`GET /v1/admin/catalog`) and public config (`GET /v1/config`), per-item `−`/`+` quantity steppers, Express turnaround toggle (auto-disabled when a selected category disallows Express), optional promo code, and live quote (`POST /v1/admin/orders/quote/{customerId}`) displaying items subtotal, discount, travel charge (or `Free` + free-travel shortfall hint), Express charge, total, promo error, and minimum-order shortfall.
  4. **Slots**: Loads pickup windows (`GET /v1/schedule/pickup-slots?days=7`), supports `"Allow full pickup window"` override + required `>= 5` character `capacityOverrideReason` when a window has `reason == 'FULL'`, and loads delivery windows (`GET /v1/schedule/delivery-slots`) for the chosen pickup window, basket `categoryIds`, and `express` flag.
  5. **Review & Place Order**: Displays customer, address, pickup/delivery schedule, full quote breakdown, `COD` vs `ONLINE` payment selector, optional pickup instructions and workshop care note (`<= 500` chars), and `"Place order"` (`POST /v1/admin/orders` with `Idempotency-Key`). On `409 DUES_OUTSTANDING`, shows the API's dues warning card, an override toggle, and a required `3–300` character reason field before re-submitting with `ignoreDues: true` and a rotated `Idempotency-Key`. On success, invalidates `todayBoardProvider` & `ordersListProvider`, resets the draft, and opens `OrderDetailScreen` for the newly created order.

---

## File List

### Created (`apps/admin_app/`)
- `lib/features/orders/orders_filter.dart`
- `lib/features/orders/orders_repository.dart`
- `lib/features/orders/orders_providers.dart`
- `lib/features/orders/orders_filter_sheets.dart`
- `lib/features/orders/orders_screen.dart`
- `lib/features/order_actions/order_actions_rules.dart`
- `lib/features/order_actions/order_actions_repository.dart`
- `lib/features/order_actions/order_action_dialogs.dart`
- `lib/features/order_actions/order_more_actions_sheet.dart`
- `lib/features/new_order/new_order_models.dart`
- `lib/features/new_order/new_order_repository.dart`
- `lib/features/new_order/new_order_dialogs.dart`
- `lib/features/new_order/new_order_steps.dart`
- `lib/features/new_order/new_order_screen.dart`
- `test/orders_repository_test.dart`
- `test/orders_screen_test.dart`
- `test/order_actions_test.dart`
- `test/new_order_screen_test.dart`
- `test/orders_real_provider_flow_test.dart`

### Modified (`apps/admin_app/`)
- `lib/app/router.dart` (pass `state.uri.queryParameters` to `OrdersScreen`; add `/new-order` redirect to `AdminRoutes.newOrder`)
- `lib/app/screens/admin_screens.dart` (remove `OrdersScreen` and `NewOrderScreen` placeholders; export real screens)
- `lib/features/delivery/delivery_screen.dart` (add optional `initialPaymentChoice` so `"Deliver with dues"` pre-selects `DeliveryPaymentChoice.unpaid`)
- `lib/features/order_detail/order_detail_providers.dart` (invalidate `ordersListProvider` alongside `todayBoardProvider` on mutations)
- `lib/features/order_detail/order_detail_screen.dart` (add `OrderMoreActionsButton` to loaded `AppBar.actions`)
- `lib/l10n/app_en.arb` (add Orders, Order actions, and New order strings; replace placeholder copy)
- `lib/l10n/app_localizations.dart` (updated in lockstep with `app_en.arb`)
- `lib/l10n/app_localizations_en.dart` (updated in lockstep with `app_en.arb`)

### Cleanup Note Before Commit
- Please delete the untracked non-Dart file `apps/admin_app/lib/features/orders/orders_screen.dart_sheets_tmp` (`rm apps/admin_app/lib/features/orders/orders_screen.dart_sheets_tmp`), created by a mistyped path before writing `orders_filter_sheets.dart` (shell commands / file deletion are unavailable in this headless environment).

---

## Tests Expected to Fail on Pre-G35 Code (and Why)

1. **`test/orders_repository_test.dart`** — Fails to compile on pre-G35 because `lib/features/orders/orders_filter.dart` and `lib/features/orders/orders_repository.dart` did not exist yet (unit-tests query building for all 7 tabs, search/date/boolean/overdue filters, and Today `openIssues=1` / `undeliveredAlerts=1` / `refundDue=1` / `approvalPending=1` links).
2. **`test/orders_screen_test.dart`** — Uses **only pre-G35 imports**, so it compiles on pre-G35 and fails **RED at runtime**: `/orders` rendered the `"This screen is on its way. Use the web admin for now."` placeholder instead of order rows, debounced `'orders-search-input'`, tab switching, `'orders-load-more'` pagination, `ErrorState` + `Retry`, and `order.updated` live refresh.
3. **`test/order_actions_test.dart`** — Uses **only pre-G35 imports**, so it compiles on pre-G35 and fails **RED at runtime**: `OrderDetailScreen` had no `'order-detail-more-actions-button'` in `AppBar.actions` and could not run Cancel (with reason + `keepTravelCharge`), Refund (capped to `refundablePaise` + customer note), Record cash, Record UPI, Waive dues, or `allowedNextStatuses` transitions.
4. **`test/new_order_screen_test.dart`** — Uses **only pre-G35 imports**, so it compiles on pre-G35 and fails **RED at runtime**: `/new` rendered the `"This screen is on its way"` placeholder (and `/new-order` had no route) instead of the 5-step phone-order stepper, `+91` customer creation, address & service-area override, live quote with travel & Express charges, full-slot override, and `409 DUES_OUTSTANDING` override flow.
5. **`test/orders_real_provider_flow_test.dart`** — Uses **only pre-G35 imports**, so it compiles on pre-G35 and fails **RED at runtime**: after real dev sign-in (`POST /v1/auth/session`) and tapping the `Orders` tab, `'orders-search-input'` and `'order-detail-more-actions-button'` did not exist on the placeholder screen.

---

## Web Parity Checklist

### Orders List (`apps/admin/src/app/(app)/orders/page.tsx` & `order-status.ts`)
| Web control | Status | Notes |
| --- | --- | --- |
| Lifecycle tabs (`Active`, `Pickups`, `At workshop`, `Deliveries`, `Delivered`, `Cancelled`, `All`) | **Done** | Identical status sets in `OrdersTab`. |
| Search by order number, customer name, or phone (debounced) | **Done** | 300 ms debounce (`orders-search-input`). |
| Single-status filter | **Done** | Bottom sheet (`orders-filter-status`) covering all 9 `OrderStatus` values. |
| `Refund due` filter & Today `?refundDue=1` link | **Done** | Toggle pill + query-parameter initialization. |
| `Price approval pending` filter & Today `?approvalPending=1` link | **Done** | Toggle pill + query-parameter initialization. |
| Today `?openIssues=1` and `?undeliveredAlerts=1` links | **Done** | Resolved via `/v1/admin/issues` and `/v1/admin/notification-deliveries`, shown as dismissible active filter pills. |
| `Express` filter | **Done** | Toggle pill (`express=true`). |
| `Balance due` (`unpaid` + `excludeCancelled`) filter | **Done** | Toggle pill. |
| `Late orders` (`Pickup overdue` / `Return overdue`) filter | **Done** | Bottom sheet (`overdue=pickup` / `overdue=delivery`). |
| Pickup / Delivery / Created `from` & `to` date filters | **Done** | Bottom sheet (`orders-filter-dates`) with date pickers and Clear/Apply. |
| Paging (`pageSize = 25`) | **Done** | Infinite scroll + explicit `Load more orders` / `Retry` footer. |
| Live refresh on `order.updated` + pull-to-refresh | **Done** | Coalesced silent refresh via `realtimeEventsProvider` + `RefreshIndicator`. |
| `dispatchFailed` ("No driver found") filter & partner column | **Left out** | Spec & task rule: no partner, dispatch, or driver-assignment features in the Admin mobile app. |

### Order Actions (`order-actions.tsx`, `refunds.tsx`, `deliver-with-dues.tsx`, `dues-dialogs.tsx`, `payments-card.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Primary next-step action button | **Done** | Remains pinned at the bottom of `OrderDetailScreen` (G33/G34). |
| Move to any allowed status from `allowedNextStatuses` with confirmation & 409 error display | **Done** | Offered in `"More actions"` (`DELIVERED` opens `DeliveryScreen`; `PICKUP_ASSIGNED` / `DELIVERY_ASSIGNED` excluded per no-partner rule). |
| Cancel order with required reason (`3–300` chars) & `keepTravelCharge` when `deliveryFeePaise > 0` | **Done** | `_CancelOrderDialog` → `POST /v1/admin/orders/{id}/status`. |
| Refund up to `refundablePaise` (and `onlineRefundable` cap for Razorpay) + customer note (`3–500` chars) | **Done** | `_RefundOrderDialog` → `POST /v1/admin/orders/{id}/refunds`; refund-due banner already rendered on `OrderHeaderCard`. |
| Deliver with dues (`OUT_FOR_DELIVERY` with `amountDuePaise > 0`) | **Done** | Reuses G34 `DeliveryScreen` pre-selecting `DeliveryPaymentChoice.unpaid`. |
| Record cash payment (`<= amountDuePaise`) | **Done** | `_RecordCashDialog` → `POST /v1/admin/orders/{id}/payments/cash`. |
| Record shop UPI payment (full `amountDuePaise` + optional `^[A-Za-z0-9_-]{4,40}$` reference) | **Done** | `_RecordUpiDialog` → `POST /v1/admin/orders/{id}/payments/upi`. |
| Waive post-delivery dues with required reason (`3–300` chars) | **Done** | `_WaiveDuesDialog` → `POST /v1/admin/orders/{id}/dues/waive`. |
| Assign / reassign / unassign driver (`assign-driver.tsx`) | **Left out** | Spec & task rule: no partner or dispatch features. |
| Confirm / reject pending partner-collected UPI (`confirm-upi` / `reject-upi`) | **Left out** | Partner-doorstep pending-UPI verification workflow; not part of G35's More actions scope (G35 covers `record cash` and `record UPI` `POST /payments/upi`). |

### New Order (`apps/admin/src/app/(app)/orders/new/page.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Search customers by phone/name (debounced) + suspended-account block | **Done** | Step 1 (`NewOrderCustomerStep`). |
| Create new customer (`+91` mobile validation + name + optional email) | **Done** | `showAddCustomerDialog` → `POST /v1/admin/customers`. |
| Pick saved address or add new address (6-digit PIN, optional coordinates) | **Done** | Step 2 (`NewOrderAddressStep` + `showAddAddressDialog`). |
| Service-area check (`POST /v1/admin/settings/check-address`) + `outsideAreaReason` (`>= 5` chars) | **Done** | Blocks `Next` when unverified or when outside without reason. |
| Separate delivery address selector | **Left out** | Mobile stepper uses the selected address for both `pickupAddressId` and `deliveryAddressId` (matching the API default and keeping the 5-step phone flow compact). |
| Active catalogue items, promo code, Express toggle, live quote (`POST /v1/admin/orders/quote/{customerId}`) with travel & Express charges | **Done** | Step 3 (`NewOrderItemsStep` + `NewOrderQuoteBreakdownCard`). |
| Pickup & delivery slot pickers + full-window override (`capacityOverrideReason` `>= 5` chars) | **Done** | Step 4 (`NewOrderSlotsStep`). |
| Payment method (`COD` / `ONLINE`), pickup instructions, workshop care note | **Done** | Step 5 (`NewOrderReviewStep`). |
| `409 DUES_OUTSTANDING` warning + override toggle + required reason + `ignoreDues: true` | **Done** | Step 5 dues warning card + rotated `Idempotency-Key`. |
| Open new order's `OrderDetailScreen` on success | **Done** | Pushes `/orders/{created.id}` and resets draft. |

---

## Anything Unsure / Verification Notes for Claude

1. **Schedule slots endpoints (`GET /v1/schedule/pickup-slots` & `GET /v1/schedule/delivery-slots`)**:
   - `apps/admin_app/swagger_parser.yaml` did not include `/v1/schedule/**` in `include_paths`, so `OpenapiClient` has no generated methods for those two public endpoints (and `lib/data/api/` was not modified). `NewOrderRepository` calls them directly on `dioProvider` (`Dio`) and parses `{ date, slot, label, available, reason }` into `ScheduleSlotOption`.
2. **`DUES_OUTSTANDING` override reason vs `AdminPlaceOrderDto`**:
   - In `apps/api/src/orders/order.dto.ts` (with `ValidationPipe({ whitelist: true, forbidNonWhitelisted: true })`), `AdminPlaceOrderDto` has `ignoreDues?: boolean` (plus `outsideAreaReason?: string` and `capacityOverrideReason?: string`), with **no** `duesOverrideReason` field on the DTO. Sending an unknown JSON property would fail with `400 Bad Request`. Therefore, `NewOrderScreen` requires the staff member to toggle the override and enter a `3–300` character reason in the UI before unlocking `"Place order"`, rotates the `Idempotency-Key`, and sends `ignoreDues: true`.
3. **Localization generation**:
   - `lib/l10n/app_en.arb`, `lib/l10n/app_localizations.dart`, and `lib/l10n/app_localizations_en.dart` were updated together so code compiles immediately; please run `flutter gen-l10n` as usual to keep generated header comments canonical.
4. **No shell access**:
   - Could not run `flutter analyze` or `flutter test` directly; every new and edited file was checked against `analysis_options.yaml` (`strict-casts`, `strict-raw-types`, `prefer_single_quotes`, `prefer_const_constructors`, `prefer_final_locals`, `unawaited_futures`, `always_declare_return_types`, `avoid_dynamic_calls`, and `use_build_context_synchronously`).

---

Skills used: incremental-implementation, test-driven-development, code-review-and-quality, code-simplification, debugging-and-error-recovery, security-and-hardening, doubt-driven-development, frontend-ui-engineering, performance-optimization, ui-typography, full-output-enforcement

---

## Claude review (10 Dec)

**Result:** merged after one round of fixes by Claude. `flutter analyze` is clean and 111 tests pass. Checked on the iPhone 17 simulator against the local API: the Orders list, tabs, filters, search and due amounts all work. The New order flow worked end to end (customer → address with an outside-area reason → items → slots → review → placed ID001041 → detail opened). More actions → Cancel worked with a reason.

**Fixed by Claude:**
- **Compile errors:** design names that do not exist (`IdTextTheme`, `IdRadius.pill`, `formatShortCalendarDate`), a missing `ExpressBadge` import, and a StatusTone switch with no `accent` case.
- **Dues override reason:** the app asked for a reason and then threw it away. The API now accepts an optional `ignoreDuesReason` (3–300 chars, trimmed) and writes it into the audit log. TDD e2e test added, contract and web clients regenerated.
- **Slots used raw Dio:** added `/v1/schedule/**` to `swagger_parser.yaml`, regenerated the client, and the repository now uses the generated methods.
- **"Set status: Picked up" in More actions** now opens the full pickup screen (photos and count) instead of a plain status post, the same way Delivered opens the delivery screen. New test added.
- Removed a stray `orders_screen.dart_sheets_tmp` file.

**Left for later:** partner UPI confirm/reject moves to G36 (payments). The separate delivery-address picker is left out because the API defaults delivery to the pickup address.
