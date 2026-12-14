# G36 — IronDost Admin App: Payments, Payment Mix, UPI Confirm/Reject, Dues, Issues, Customers

## What Was Built

### 1. More Tab Routing (`/more/<slug>/...`, `lib/app/router.dart`, `lib/app/screens/admin_screens.dart`)
- Replaced the 4 placeholder `MoreSection` screens (`customers`, `payments`, `dues`, `issues`) with real screens while preserving all 16 direct `MoreSection` slugs under `/more` and excluding partner/dispatch/cash-handover routes:
  - `/more/customers` → `CustomersScreen`
  - `/more/customers/:id` → `CustomerDetailScreen` (root navigator, full-screen above bottom nav)
  - `/more/payments` → `PaymentsScreen`
  - `/more/payments/mix` → `PaymentMixScreen` (root navigator, full-screen above bottom nav)
  - `/more/dues` → `DuesScreen`
  - `/more/issues` → `IssuesScreen`
  - `/more/issues/:id` → `IssueDetailScreen` (root navigator, full-screen above bottom nav)
- Added named helpers on `AdminRoutes`: `AdminRoutes.paymentsMix`, `AdminRoutes.customerDetail(id)`, and `AdminRoutes.issueDetail(id)`.

### 2. Payments Ledger & Payment Mix (`lib/features/payments/`)
- **Payments ledger (`/more/payments`, `payments_screen.dart`)**:
  - Calls `GET /v1/admin/ledger` via `ledgerControllerList` (`pageSize = 25`).
  - Debounced (`300 ms`) search input (`payments-search-input`) for order number or customer phone, with one-tap clear.
  - Filter pills + bottom sheets (`payments_filter_sheets.dart`):
    - **Needs attention** quick toggle (`status = problem` for `PENDING` and `FAILED` entries).
    - **Type** (`All types`, `Payments`, `Refunds`).
    - **Status** (`All statuses`, `Needs attention`, `Pending refunds`, `Failed`, `Paid`, `Refunded`, `Checkout started`).
    - **Method** (`All methods`, `Razorpay`, `Cash`, `UPI to the shop QR`, `Bank transfer / UPI`).
    - **Dates** (`From` / `To` IST `YYYY-MM-DD` date pickers + `Last 7/30/90 days` presets).
    - **Clear filters** reset action.
  - 4 totals tiles (`Collected`, `Refunded`, `Refund pending`, `Failed`) for the entire filtered set (`LedgerPageDto.totals`), entry rows showing payment/refund kind, order number, status chip, customer name/phone, struck-through amount when no money moved (`CREATED` / `FAILED`), IST timestamp, method, reference, failure reason, and refund note. Tapping any row opens `OrderDetailScreen`.
  - Infinite scroll + explicit `Load more entries` / `Retry` footer, pull-to-refresh, empty states, and `ErrorState` with retry.
- **Payment mix (`/more/payments/mix`, `payment_mix_screen.dart`)**:
  - Calls `GET /v1/admin/payments/mix` via `adminDuesControllerMix(from, to)` over IST calendar days (default `Last 30 days` relative to `istClockProvider`).
  - Preset pills (`Last 7 / 30 / 90 / 180 days`) and custom `From` / `To` date pickers enforcing `from <= to` and `<= 180` days.
  - Displays **Money received** (excluding `WAIVED`), **Average days to collect**, and proportional bars + order counts + descriptions for all 5 buckets (`ONLINE_BEFORE_ARRIVAL`, `UPI_AT_DOOR`, `UPI_SHOP`, `CASH`, `WAIVED`).

### 3. UPI Confirm / Reject on Order Detail (`OrderPaymentsCard`, `upi_decision_dialogs.dart`)
- `OrderPaymentsCard` (`lib/features/order_detail/order_detail_cards.dart`) watches `orderPaymentsProvider(order.id)` (`GET /v1/admin/orders/{id}/payments`), falling back cleanly to `order.payments` while loading or when unavailable in legacy tests.
- Displays `CAPTURED`, `REFUNDED`, and all `UPI_SHOP` payment rows with provider, IST timestamp, Razorpay ID / UPI reference, and rupee amount:
  - **Pending `UPI_SHOP` (`status == CREATED`)**: shows `"Waiting for you to confirm"` chip, check-account reminder, **Confirm UPI** (`POST /v1/admin/payments/{id}/confirm-upi`, with confirmation dialog), and **Reject UPI** (`POST /v1/admin/payments/{id}/reject-upi`, requiring a `3–300` char trimmed `RejectUpiDto.reason`).
  - **Rejected `UPI_SHOP` (`status == FAILED`)**: shows `"Rejected"` chip, struck-through muted amount, and `"Rejected: {reason}"`, with no action buttons.
  - **All other payments**: show zero confirm/reject buttons.
- Confirming or rejecting refreshes `OrderDetailNotifier` and invalidates `orderPaymentsProvider`, `todayBoardProvider`, `ordersListProvider`, `paymentsLedgerProvider`, `duesSummaryProvider`, and `duesListProvider`.

### 4. Dues (`/more/dues`, `lib/features/dues/`)
- Loads `GET /v1/admin/dues/summary` (`Total due`, `Orders in dues`, `Oldest` days since delivery) and `GET /v1/admin/dues` (`pageSize = 20`).
- Debounced (`300 ms`) customer name/phone search (`dues-search-input`), **Overdue** minimum-days sheet (`Any`, `1+`, `3+`, `7+`, `14+` days → `minDaysOverdue`), **Include waived** toggle (`includeWaived=true`), **Clear filters**, and header link to **Payment mix**.
- Each row shows customer name, formatted `+91` phone, due amount (struck through when waived), `"UPI waiting for you"` / `"Waived"` chips, delivered date & days overdue, and 24 h / 72 h reminder statuses:
  - Tapping the row card (`dues-row-{orderId}`) opens the customer (`CustomerDetailScreen` at `/more/customers/{customerId}`).
  - Tapping the explicit `"Open order {orderNumber}"` footer link (`dues-open-order-{orderId}`) opens `OrderDetailScreen` (`/orders/{orderId}`).

### 5. Issues (`/more/issues` & `/more/issues/:id`, `lib/features/issues/`)
- **Issues list (`issues_screen.dart`)**:
  - Calls `GET /v1/admin/issues` (`pageSize = 25`), defaulting to `status = OPEN` (`"New"`).
  - Status pills (`New`, `In progress`, `Resolved`, `Closed with an explanation`, `All`), debounced (`300 ms`) order-number search, `Response overdue` toggle (`overdue=true`), `Assigned to me` toggle (`handledById = currentUser.id`), paging, pull-to-refresh, and silent live refresh on `IssueUpdatedEvent` from `realtimeEventsProvider`.
- **Issue detail (`issue_detail_screen.dart`)**:
  - Non-lazy `ListView` with `AppBar` action `"Open order"` (`issue-open-order-button` → `OrderDetailScreen`).
  - **Report card**: category, status & overdue chips, received & SLA/seen timestamps, customer description, photo thumbnails, and `"Assign to me"` (`PATCH /v1/admin/issues/{id}` with `UpdateIssueDto(handledById: currentUser.id)`).
  - **Conversation card**: chronological customer/staff message bubbles and reply composer (`POST /v1/admin/issues/{id}/messages`). Empty or whitespace-only replies keep `"Send reply"` disabled; sending posts trimmed `IssueMessageBodyDto`, updates the thread, and invalidates `issuesListProvider` & `todayBoardProvider`. Subscribes to `IssueUpdatedEvent` (`event.issueId == issueId`) for live thread updates.
  - **Status & resolution card**: status selector (`OPEN`, `ACKNOWLEDGED`, `RESOLVED`, `REJECTED`), customer-visible `resolutionNote` (required `3–1000` chars when closing to `RESOLVED` or `REJECTED`), optional agreed remedy in rupees (`0` to `1,00,000` → `compensationPaise`) when `RESOLVED`, and optional order refund link (`refundId`, validating `compensationPaise >= refund.amountPaise`).

### 6. Customers (`/more/customers` & `/more/customers/:id`, `lib/features/customers/`)
- **Shared dialogs (`lib/features/customers/customer_dialogs.dart`)**:
  - Moved G35's `showAddCustomerDialog` and `showAddAddressDialog` into `lib/features/customers/customer_dialogs.dart` and re-exported them from `lib/features/new_order/new_order_dialogs.dart` so `NewOrderScreen`, `CustomersScreen`, and `CustomerDetailScreen` share one single implementation with `+91` mobile normalization (`IndianPhone.normalize`) and 6-digit Indian PIN validation (`^[1-9]\d{5}$`).
- **Customers list (`customers_screen.dart`)**:
  - Calls `GET /v1/admin/customers` (`pageSize = 25`) with `300 ms` debounced search (`customers-search-input`), paging, and `"Add customer"` (`customers-add-button`) which navigates to `/more/customers/{created.id}` on creation.
- **Customer detail (`customer_detail_screen.dart`)**:
  - **Profile card**: displays name, formatted mobile + Call button (`tel:`), email, joined date, active/inactive status, referrer link, **Edit profile** dialog (`showEditCustomerDialog`, diffing initial vs edited values so `PATCH /v1/admin/customers/{id}` sends **only changed fields**, including suspending/unsuspending via `isActive`), **Test account** toggle (`PATCH` with `UpdateCustomerDto(isTest: nextValue)`), and **Delete account** (`DELETE /v1/admin/customers/{id}`) guarded by a destructive confirmation dialog explaining data erasure.
  - **Dues card**: lists unpaid, non-waived delivered orders (`GET /v1/admin/orders?customerId={id}&status=DELIVERED&unpaid=true`), linking each to `OrderDetailScreen`.
  - **Addresses card**: lists saved addresses (`GET /v1/admin/customers/{id}/addresses`), enforces the 10-address cap, and supports **Add** (`POST`), **Edit** (`PATCH`), and **Delete** (`DELETE` with confirmation dialog).
  - **Orders card**: paginated order history (`GET /v1/admin/orders?customerId={id}`, `pageSize = 10`) with status chip, total, due indicator, and tap through to `OrderDetailScreen`.

---

## File List

### Created (`apps/admin_app/`)
- `lib/features/payments/payments_models.dart`
- `lib/features/payments/payments_repository.dart`
- `lib/features/payments/payments_providers.dart`
- `lib/features/payments/payments_filter_sheets.dart`
- `lib/features/payments/payments_screen.dart`
- `lib/features/payments/payment_mix_screen.dart`
- `lib/features/payments/upi_decision_dialogs.dart`
- `lib/features/dues/dues_models.dart`
- `lib/features/dues/dues_repository.dart`
- `lib/features/dues/dues_providers.dart`
- `lib/features/dues/dues_screen.dart`
- `lib/features/issues/issues_models.dart`
- `lib/features/issues/issues_repository.dart`
- `lib/features/issues/issues_providers.dart`
- `lib/features/issues/issues_screen.dart`
- `lib/features/issues/issue_detail_screen.dart`
- `lib/features/customers/customers_repository.dart`
- `lib/features/customers/customer_dialogs.dart`
- `lib/features/customers/customers_providers.dart`
- `lib/features/customers/customers_screen.dart`
- `lib/features/customers/customer_detail_screen.dart`
- `test/payments_screen_test.dart`
- `test/upi_payments_card_test.dart`
- `test/dues_screen_test.dart`
- `test/issues_screen_test.dart`
- `test/customers_screen_test.dart`
- `test/issues_real_provider_flow_test.dart`

### Modified (`apps/admin_app/`)
- `lib/app/router.dart` (wire `CustomersScreen`, `CustomerDetailScreen`, `PaymentsScreen`, `PaymentMixScreen`, `DuesScreen`, `IssuesScreen`, `IssueDetailScreen`, and `AdminRoutes` helpers)
- `lib/app/screens/admin_screens.dart` (export the 7 new screens)
- `lib/features/new_order/new_order_dialogs.dart` (replace duplicated dialog implementations with re-export from `../customers/customer_dialogs.dart`)
- `lib/features/order_detail/order_detail_cards.dart` (upgrade `OrderPaymentsCard` to `ConsumerWidget` watching `orderPaymentsProvider` with `UPI_SHOP` confirm/reject UI and fallback to `order.payments`)
- `lib/features/order_detail/order_detail_providers.dart` (invalidate `orderPaymentsProvider`, `paymentsLedgerProvider`, `duesSummaryProvider`, and `duesListProvider` on order refreshes/mutations)
- `lib/l10n/app_en.arb` (add English strings for Payments, Payment mix, UPI confirm/reject, Dues, Issues, and Customers)
- `lib/l10n/app_localizations.dart` (updated in lockstep with `app_en.arb`)
- `lib/l10n/app_localizations_en.dart` (updated in lockstep with `app_en.arb`)
- `test/router_test.dart` (expect real screens on `customers`, `payments`, `dues`, `issues` and `MoreSectionScreen` on the remaining 12 sections)
- `test/part_a_audit_fixes_test.dart` (verify `AppBar.titleSpacing == 0` on both `CustomersScreen` and `MoreSectionScreen`)

---

## Tests Expected to Fail on Pre-G36 Code (and Why)

All 6 TDD test files were written **before** any G36 feature code and use **only pre-G36 imports**, so they compile on pre-G36 and fail **RED at runtime**:

1. **`test/payments_screen_test.dart`** — Fails RED on pre-G36 because `/more/payments` rendered `MoreSectionScreen` (`"This screen is on its way. Use the web admin for now."`) instead of calling `GET /v1/admin/ledger`, rendering the 4 totals tiles and ledger rows, applying `problem`/`kind`/`method`/`status`/`dates`/debounced `search` filters, paging, opening `OrderDetailScreen`, or navigating to `/more/payments/mix` (`GET /v1/admin/payments/mix`).
2. **`test/upi_payments_card_test.dart`** — Fails RED on pre-G36 because `OrderPaymentsCard` only read `order.payments` (`OrderPaymentDto`) and never fetched `GET /v1/admin/orders/{id}/payments` or rendered `"Waiting for you to confirm"`, `payment-confirm-upi-*` (`POST /confirm-upi`), `payment-reject-upi-*` (`POST /reject-upi` with required 3–300 char reason), or struck-through `"Rejected: {reason}"` rows.
3. **`test/dues_screen_test.dart`** — Fails RED on pre-G36 because `/more/dues` rendered `MoreSectionScreen` instead of `GET /v1/admin/dues/summary` + `GET /v1/admin/dues`, `includeWaived` filtering, row tap to `/more/customers/{customerId}`, and `"Open order"` navigation to `OrderDetailScreen`.
4. **`test/issues_screen_test.dart`** — Fails RED on pre-G36 because `/more/issues` rendered `MoreSectionScreen` (and `/more/issues/:id` had no route) instead of querying `GET /v1/admin/issues?status=OPEN`, switching status filters, blocking empty replies, posting `POST /v1/admin/issues/{id}/messages`, refreshing live on `IssueUpdatedEvent`, enforcing `resolutionNote` on `PATCH /v1/admin/issues/{id}`, and linking to `OrderDetailScreen`.
5. **`test/customers_screen_test.dart`** — Fails RED on pre-G36 because `/more/customers` rendered `MoreSectionScreen` (and `/more/customers/:id` had no route) instead of debounced customer search, shared `+91`-validated customer creation, changed-fields-only `PATCH /v1/admin/customers/{id}`, address `POST`/`PATCH`/`DELETE`, customer orders/dues cards, and confirmed `DELETE /v1/admin/customers/{id}`.
6. **`test/issues_real_provider_flow_test.dart`** — Fails RED on pre-G36 because after real dev sign-in (`POST /v1/auth/session`) → `More` → `Issues`, `/more/issues` showed the placeholder screen rather than the live issue list, detail thread, and reply submission.

---

## Web Parity Checklist

### Payments Ledger & Payment Mix (`apps/admin/src/app/(app)/payments/page.tsx` & `mix/page.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Search by order number or customer phone (debounced) | **Done** | 300 ms debounce (`payments-search-input`). |
| `Needs attention` quick filter (`status=problem`) | **Done** | Toggle pill (`payments-filter-problem`). |
| `Type`, `Status`, `Method`, and IST `From`/`To` date filters + `Clear filters` | **Done** | Bottom-sheet pickers + date presets. |
| 4 totals tiles (`Collected`, `Refunded`, `Refund pending`, `Failed`) across full filtered set | **Done** | `_LedgerTotalsGrid` from `LedgerPageDto.totals`. |
| Row tap to `OrderDetailScreen` + paging (`pageSize = 25`) | **Done** | Infinite scroll + `Load more entries` / `Retry`. |
| CSV export (`GET /v1/admin/ledger/export`) | **Left out** | Per G36 brief: desktop spreadsheet export is intentionally omitted on mobile and kept on web admin. |
| Payment mix (`GET /v1/admin/payments/mix`) with IST date presets (`7/30/90/180d`), custom range (`<= 180d`), money received, average days to collect, and all 5 buckets | **Done** | `PaymentMixScreen` (`/more/payments/mix`), linked from both Payments and Dues. |

### UPI Confirm / Reject (`apps/admin/src/app/(app)/orders/[id]/_components/payments-card.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Load `GET /v1/admin/orders/{id}/payments` with provider, reference, timestamp, amount | **Done** | `orderPaymentsProvider` inside `OrderPaymentsCard`. |
| Pending `UPI_SHOP` (`CREATED`) badge + **Confirm UPI** (`POST /confirm-upi`) with confirm dialog | **Done** | `showConfirmUpiDialog`. |
| Pending `UPI_SHOP` (`CREATED`) **Reject UPI** (`POST /reject-upi`) with required `3–300` char reason | **Done** | `showRejectUpiDialog`. |
| Rejected `UPI_SHOP` (`FAILED`) badge, struck-through amount, and `"Rejected: {reason}"` | **Done** | Rendered with zero action buttons; non-pending rows also show zero buttons. |

### Dues (`apps/admin/src/app/(app)/dues/page.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Summary tiles (`Total due`, `Orders in dues`, `Oldest` days) | **Done** | `GET /v1/admin/dues/summary`. |
| Search customer name/phone (debounced), `minDaysOverdue` filter, `includeWaived` toggle, paging | **Done** | `GET /v1/admin/dues`. |
| Row tap opens customer (`/more/customers/{customerId}`) + explicit `"Open order"` link opens `OrderDetailScreen` | **Done** | `_DueItemCard` separates customer tap area and order button. |
| Link to Payment mix | **Done** | `AppBar` action on `DuesScreen`. |
| Inline per-row Cash / Waive / UPI buttons on Dues list | **Left out** | Per G36 brief & mobile density: tapping `"Open order"` opens `OrderDetailScreen`, where Record cash, Record UPI, Waive dues, and Confirm/Reject UPI live on the order itself. |

### Issues (`apps/admin/src/app/(app)/issues/page.tsx` & `[id]/page.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Status filter (`New`, `In progress`, `Resolved`, `Closed with an explanation`, `All`), order search, `Response overdue`, `Assigned to me`, paging | **Done** | `IssuesScreen` (`GET /v1/admin/issues`). |
| Live refresh on `issue.updated` (`IssueUpdatedEvent`) on both list and open detail | **Done** | Subscribed to `realtimeEventsProvider`. |
| Report summary, SLA/seen timestamps, photo thumbnails, link to order, `"Assign to me"` | **Done** | `IssueDetailScreen`. |
| `"Unassign"` (`handledById: null`) & assigning to arbitrary staff member | **Left out** | Generated `UpdateIssueDto.toJson()` uses `include_if_null: false` (omitting `null` fields), so explicit JSON `null` cannot be sent without editing generated `lib/data/api/` (forbidden by brief). Staff can `"Assign to me"` to claim an unassigned or colleague-assigned issue. |
| Message thread + reply (`POST /v1/admin/issues/{id}/messages`, blocking empty/whitespace) | **Done** | `_IssueConversationCard`. |
| Status change & resolution (`PATCH /v1/admin/issues/{id}`) with required `>= 3` char `resolutionNote` on close, optional `compensationPaise`, and optional order `refundId` | **Done** | `_IssueStatusCard`. |

### Customers (`apps/admin/src/app/(app)/customers/page.tsx` & `[id]/page.tsx`)
| Web control | Status | Notes |
| --- | --- | --- |
| Debounced search list (`GET /v1/admin/customers`) + paging | **Done** | `CustomersScreen`. |
| Add customer (`POST /v1/admin/customers`, `+91` validation) reusing G35 dialog | **Done** | Shared `showAddCustomerDialog` in `lib/features/customers/customer_dialogs.dart`. |
| Profile card + Edit profile (`PATCH /v1/admin/customers/{id}` sending **only changed fields**) + suspend/unsuspend (`isActive`) | **Done** | `showEditCustomerDialog` diffs initial vs current values. |
| Test account toggle (`isTest`) | **Done** | `customer-test-account-switch`. |
| Delete customer account (`DELETE /v1/admin/customers/{id}`) with strong destructive confirmation | **Done** | `_handleDeleteAccount`. |
| Referrer link (`referredBy`) | **Done** | Navigates to referrer's `CustomerDetailScreen`. |
| Saved addresses list + Add / Edit / Delete (`GET/POST/PATCH/DELETE /v1/admin/customers/{id}/addresses`, 10-address cap) | **Done** | Shared `_CustomerAddressDialog`; note that clearing an already-saved `latitude`/`longitude` back to `null` is limited by `UpdateAddressDto`'s `include_if_null: false` generator setting, while setting or updating coordinates works normally. |
| Unpaid dues section + paginated orders section linking to `OrderDetailScreen` | **Done** | `_CustomerDuesCard` + `_CustomerOrdersCard`. |

---

## Anything Unsure / Verification Notes for Claude

1. **Generated DTO `include_if_null: false` behavior (`lib/data/api/` untouched)**:
   - `UpdateCustomerDto` omits `null` fields in `toJson()`, which makes changed-fields-only `PATCH /v1/admin/customers/{id}` work cleanly (and clearing an existing email sends `email: ""`, which the API's `@Transform(blankToNull)` converts to `null`).
   - For `UpdateIssueDto`, `handledById: null` is omitted by `toJson()`, so `"Unassign"` was left out rather than editing generated `lib/data/api/` or dropping to raw `Dio`.
2. **Existing `OrderDetailScreen` test compatibility**:
   - `orderPaymentsProvider` catches errors and returns `null` so `OrderPaymentsCard` falls back to `order.payments` (`OrderPaymentDto`) when older `OrderDetailScreen` widget tests only stub `GET /v1/admin/orders/{id}`.
3. **Localization & verification**:
   - `lib/l10n/app_en.arb`, `lib/l10n/app_localizations.dart`, and `lib/l10n/app_localizations_en.dart` were updated in lockstep; please run `flutter gen-l10n`, `flutter analyze`, and `flutter test` (shell execution is disabled in this environment).

---

Skills used: incremental-implementation, test-driven-development, code-review-and-quality, code-simplification, debugging-and-error-recovery, security-and-hardening, doubt-driven-development, frontend-ui-engineering, performance-optimization, ui-typography, full-output-enforcement, planning-and-task-breakdown

---

## Claude review (10 Dec)

**Result:** merged after one round of fixes by Claude. Big improvement on G33 to G35: `flutter analyze` was clean on the first run with no invented design names, it uses only the generated client, and it logs no personal data. Red check: all 10 new tests compiled on the old code and failed for the right reason (e.g. no "Waiting for you to confirm" row). Now 123 tests pass.

**Simulator (iPhone 17, local API):**
- Payments: ledger with totals and rows.
- Payment mix: date presets and method breakdown.
- Dues: empty state.
- Issues: list and filters. On a test issue, Assign to me worked, the reply was sent and shown in the thread, and the status moved to In progress.
- Customers: list, detail (profile, dues, addresses, guarded delete) and the Edit profile dialog, where Save stays off until something changes.

**Fixed by Claude:**
- **5 failing tests:** all test-only. Four ran in the default 800×600 test window, so later rows were never built. Added a `useTallPhoneView` helper in `test_helpers.dart`. The customers test tapped Add address while the "customer updated" snack bar covered it, so the test now clears the snack bar first.
- **Keyboard never closed on iOS (found on the simulator):** tapping outside a field did nothing, which left buttons such as Send reply hidden under the keyboard. Added `core/dismiss_keyboard.dart` (`DismissKeyboardOnTap`) around the whole app in `app.dart`. New `test/dismiss_keyboard_test.dart` fails without it, and buttons still work while the keyboard is open. This also fixes the G35 forms.

**Not checked on the simulator:** UPI to shop confirm/reject, because the local data has no pending shop-QR payment. The widget tests cover it.

**Left out, accepted:** CSV export on mobile. Inline cash/waive buttons on the Dues list; those actions live on the order. Unassigning an issue, because the generated DTO drops nulls; with two admins, "Assign to me" is enough.
