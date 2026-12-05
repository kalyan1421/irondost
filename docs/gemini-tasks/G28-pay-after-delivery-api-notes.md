# G28 notes: pay-after-delivery rules in the API

Branch `feat/pad-api-g28`. Written by Claude (Gemini's quota was out on 5 Dec 2026). This is the final contract that G26 (partner), G27 (customer) and G29 (admin) build on. The source of truth is `packages/contracts/openapi.json`, regenerated on this branch; field names below match it.

Money is integer paise. Dates are ISO instants unless said. Errors use the usual shape `{ statusCode, code, message, details? }`.

## Rules in one place

- **Due** on an order = `max(0, totalPaise - paidPaise)`. A refund does not add to it (refunds are tracked in `refundedPaise`, apart from `paidPaise`).
- **In dues** = `status = DELIVERED` and due > 0 and not waived (`duesWaivedAt` null). Cancelled and not-yet-delivered orders are never in dues.
- `dueState` on every order DTO (all viewers): `DUE_AFTER_DELIVERY` when in dues; `PAY_AT_DELIVERY` when the order is `paymentMethod = COD`, not delivered or cancelled, and money is due; else `NONE`.
- **Settling**: any confirmed payment that brings `paidPaise` up to `totalPaise` takes the order out of dues. `POST /v1/admin/orders/:id/payments/cash` does this (covered by an e2e test).

## Endpoints

### Customer (role CUSTOMER)

| Method and path | What |
|---|---|
| `GET /v1/me/dues` | `CustomerDuesDto` `{ items: CustomerDueDto[], totalDuePaise }`. Item: `{ orderId, orderNumber, duePaise, deliveredAt, waived }`. Oldest first. Waived orders are not listed (`waived` is always false). |
| `POST /v1/orders/quote` | Now 409 `DUES_OUTSTANDING` while any order is in dues. |
| `POST /v1/orders` | Same 409. An idempotent replay of an order already placed still returns that order. |

`DUES_OUTSTANDING` body: `details: { orderId, orderNumber, duePaise }` of the **oldest** order in dues. Message example: "Please pay ₹248 for order ID001042 before booking a new pickup."

Order DTOs (customer, partner, admin) gain `dueState: 'NONE' | 'PAY_AT_DELIVERY' | 'DUE_AFTER_DELIVERY'` (enum `DueState`, required). Admin view also gets optional `duesWaivedAt`, `duesWaivedReason`.

Notifications to the customer (inbox + push, English, `data: { orderId, orderNumber }`):
- `type: 'dues_reminder'` at 24 h and at 72 h after `deliveredAt` while still in dues. Titles "Payment due" / "Payment still due". Once per stage (`duesReminded24At`, `duesReminded72At`).
- `type: 'payment_received'` "Payment received ₹X for order N." once per confirmed payment (Razorpay verify or webhook, cash entries, confirmed shop UPI). A webhook retry of a captured payment sends nothing again.
- Receipt email through Resend when the customer has an email and `RESEND_API_KEY` + `ORDER_EMAIL_FROM` are set (not tied to the team's `orderEmailEnabled`). One job per payment, Resend idempotency key `receipt-email/<paymentId>`.

### Partner (role DRIVER)

| Method and path | What |
|---|---|
| `GET /v1/driver/cash` | `DriverCashDto` now also has `softCapPaise` (0 = off) and `overCap` (true when `cashWithYouPaise > softCapPaise`; exactly at the cap is not over). A warning only; nothing is blocked. |
| `POST /v1/driver/cash/handovers` | Body `{ amountPaise, method?: 'CASH' \| 'UPI' }` (default CASH). `CashHandoverDto` gains `method`. |
| `POST /v1/driver/orders/:id/payments/upi-shop` | Body `{ amountPaise (1..10,000,000), reference? (4-40 of A-Z a-z 0-9 - _) }` -> 201 `PaymentDto` `{ id, provider: 'UPI_SHOP', status: 'CREATED', amountPaise, razorpayPaymentId: null, reference, createdAt }`. Only the order's **delivery** partner, order `OUT_FOR_DELIVERY` or `DELIVERED`. Errors: 404 (not your order), 409 `UPI_NOT_ALLOWED`, 409 `DUES_WAIVED`, 409 `NOTHING_DUE`, 400 `OVERPAYMENT` (more than due), 409 `UPI_ALREADY_PENDING` (pending ones plus this pass the amount due), 409 `APPROVAL_PENDING`. `paidPaise` does not change. |
| `POST /v1/driver/orders/:id/delivered` | `PAYMENT_DUE` guard now treats pending `UPI_SHOP` payments adding up to at least the amount due as collected: send `collectedCash: false` and it goes through. Sending `collectedCash: true` on top of a covering UPI payment is 409 `UPI_PENDING` (no double collection). A part-covering UPI payment does not count (still 400 `PAYMENT_DUE`). |

### Admin (ADMIN and SUPER_ADMIN)

| Method and path | What |
|---|---|
| `GET /v1/admin/dues?minDaysOverdue=&customer=&page=&pageSize=&includeWaived=` | `AdminDuesPageDto` `{ items, page, pageSize, total, totalDuePaise }`. Item `AdminDueDto`: `{ orderId, orderNumber, customer: { id, name, phone }, duePaise, deliveredAt, daysOverdue, remindedAt24, remindedAt72, waived, pendingUpi, pendingUpiPaymentId }`. Oldest delivery first. `customer` matches part of name or phone. `minDaysOverdue` = delivered at least N days ago. Waived orders only with `includeWaived=true` (then `waived: true`, and never counted in `totalDuePaise`). `pendingUpi` is true when a `UPI_SHOP` payment is `CREATED`; `pendingUpiPaymentId` is the one to confirm or reject. |
| `GET /v1/admin/dues/summary` | `{ totalDuePaise, count, oldestDays }` (waived excluded). |
| `POST /v1/admin/orders/:id/dues/waive` | Body `{ reason }` (3-300 chars, trimmed, required) -> `OrderDto` (admin view). 409 `NOT_IN_DUES` if not delivered, nothing due, or already waived. Writes `OrderEvent` (same status, note `Dues of ₹X waived: <reason>`) and AuditLog `order.dues_waived`. |
| `POST /v1/admin/orders/:id/deliver-with-dues` | Body `{ reason, code?, withoutCodeReason? }` -> `OrderDto`. `reason` (3-300) is why money is still due. Delivery code rules as for staff in the ordinary status change: the customer's `code`, or `withoutCodeReason` (3-300; else 400 `REASON_REQUIRED`); a wrong code is 422 `DELIVERY_CODE_WRONG` (not counted). 409 `NOTHING_DUE` when nothing is due (use the usual status change), 409 `INVALID_TRANSITION` unless the order is `OUT_FOR_DELIVERY`. `OrderEvent` note `Delivered with ₹X still due: <reason>` (+ `Delivered without code: ...`); AuditLog `order.delivered_with_dues`. |
| `POST /v1/admin/orders` (phone order) | Body gains `ignoreDues?: boolean`. See "Deviations". |
| `POST /v1/admin/payments/:id/confirm-upi` | -> `PaymentDto` (`CAPTURED`). Adds to `paidPaise`, updates `paymentStatus`, emits the receipt. 409 `ALREADY_DECIDED` the second time, 400 `NOT_UPI_SHOP` for other providers. AuditLog `payment.upi_shop_confirmed`, `OrderEvent` note. |
| `POST /v1/admin/payments/:id/reject-upi` | Body `{ reason }` (3-300) -> `PaymentDto` (`FAILED`, `rejectedReason`). `paidPaise` untouched, order stays in dues, `pendingUpi` goes false. 409 `ALREADY_DECIDED`. AuditLog `payment.upi_shop_rejected`. |
| `GET /v1/admin/orders/:id/payments` | `PaymentDto` list; `UPI_SHOP` rows also carry `reference` and `rejectedReason`. |
| `GET /v1/admin/payments/mix?from=&to=` | `PaymentMixDto` `{ from, to, buckets: [{ bucket, count, amountPaise }], avgDaysToCollect }`. IST dates inclusive, default last 30 days ending today, max 366 days. Buckets always in this order: `ONLINE_BEFORE_ARRIVAL`, `UPI_AT_DOOR`, `UPI_SHOP`, `CASH`, `WAIVED`. Payments are counted by when confirmed (`capturedAt`); `WAIVED` by `duesWaivedAt` at the amount still due then. `UPI_AT_DOOR` = Razorpay payment confirmed after `pickedUpAt`. `avgDaysToCollect` = mean days from delivery to the payment that completed the order, for orders paid after delivery in the period (null when none). |
| `GET /v1/admin/drivers` | `DriverListItemDto` gains `cashHeldPaise` (cash collected, not handed over) and `overCap`. |
| `GET/PATCH /v1/admin/settings` | `cashSoftCapPaise` (int 0..100,000,000; default 500000; 0 = off). PATCH is SUPER_ADMIN as before. |
| `POST /v1/admin/cash-handovers/:id/receive` | Response `CashHandoverDto` shows `method`. |

`PaymentProvider` now includes `UPI_SHOP`; the ledger `LedgerMethod` enum too. `CashHandoverMethod` is a new enum (`CASH`, `UPI`).

## Data

Migration `20261206120000_pay_after_delivery` (additive; created and checked against a throwaway local database, `db:drift` clean):
- enum `CashHandoverMethod`; `PaymentProvider` += `UPI_SHOP`.
- `orders`: `dues_reminded_24_at`, `dues_reminded_72_at`, `dues_waived_at`, `dues_waived_by_id` (FK users, RESTRICT), `dues_waived_reason`. CHECK `orders_dues_waived_check`: the three waiver columns are all null or all set. Partial index `orders_dues_idx` (delivered, unpaid, not waived).
- `cash_handovers.method` (default CASH).
- `business_settings.cash_soft_cap_paise` (default 500000), CHECK >= 0.

Background job: queue `dues-reminders`, cron `0 * * * *` (UTC, hourly), up to 500 orders per run. Each stage is claimed with a conditional update before the notification event is emitted, so two runs or two instances never send it twice. A late run sends only the 72 h reminder (and marks 24 h too). Orders with a pending shop-QR payment are not reminded.

## Deviations from the brief and decisions to check

1. **Staff phone orders and `ignoreDues`.** The brief says staff "are not blocked (staff may pass `ignoreDues: true`...)". Built as: the admin endpoint refuses with 409 `DUES_OUTSTANDING` unless `ignoreDues: true` is sent; with it the order is placed and the order's `order.placed_for_customer` audit row carries `ignoreDues: true`, `oldestDueOrderNumber`, `oldestDuePaise`. Admin quote (`/admin/orders/quote/:customerId`) is never blocked. If staff should never be asked, drop the 409 for `source = ADMIN` in `OrdersService.place`.
2. **`deliver-with-dues` needs the delivery code or a reason for going without it** (`code` / `withoutCodeReason`), as the brief says to keep the code rules. The ordinary `POST /v1/admin/orders/:id/status` to `DELIVERED` with money due is **unchanged and still allowed** (it never had a payment guard), so deliver-with-dues is the audited route with a reason, not the only route. Tightening the old one would change the admin app, so it was left.
3. **Handover method `UPI`** only records how the money was given. `cashHeldPaise` and the cap count cash not yet in a handover, whatever method the handover later uses.
4. **`overCap`** is strictly greater than the cap.
5. **Reminders skip** orders with a pending (unconfirmed) shop-QR payment, and 24 h / 72 h are counted from `deliveredAt`.
6. **`UPI_SHOP` payments** keep the reference and rejection reason in `payments.raw` (no new columns): `{ reference }`, `{ rejectedReason, rejectedById }`.
7. **Receipts** are sent for every confirmed payment (including part payments), not only the one that completes the order; the email says what is still to pay.
8. Existing e2e tests that delivered an order unpaid and then placed another order for the same customer now settle the cash first (`test/app.e2e-spec.ts`); they would otherwise hit the new block.

## Before deploying

- **Existing data.** Any customer who already has a `DELIVERED` order with `paid_paise < total_paise` (and no waiver) is blocked from booking the moment this ships. Count them first:
  `SELECT customer_id, count(*), sum(total_paise - paid_paise) FROM orders WHERE status='DELIVERED' AND paid_paise < total_paise GROUP BY 1;`
  and settle or waive the real ones (waiving needs the admin endpoint, which needs a staff user, so do it after deploy for the ones that are really settled).
- The migration is additive and safe on live data; `ALTER TYPE ... ADD VALUE` runs in its own migration transaction without using the value in it.

## Generated clients and what they now break

Regenerated: `packages/contracts/openapi.json`, `apps/admin/src/lib/api/schema.d.ts`, `apps/partner/src/lib/api/schema.d.ts`, `apps/customer/lib/data/api` (swagger_parser + build_runner). No other app source was edited. Because new response fields are required in the contract, hand-written fixtures and one label map in the apps no longer type-check; each app's task (G26 partner, G27 customer, G29 admin) should start by fixing them:

- Customer: `test/helpers.dart` (`OrderDto(` needs `dueState`) and `test/features/order_detail_test.dart` (`withCancelReason`).
- Admin: `src/app/(app)/payments/_components/ledger-entries.tsx` (method label map needs `UPI_SHOP`), `src/test/fixtures.ts` (driver `cashHeldPaise`, `overCap`; settings `cashSoftCapPaise`), `src/app/(app)/cash-handovers/_components/cash-handovers.test.tsx` (handover `method`).
- Partner: `src/components/cash-card.test.tsx` (handover `method`; cash `softCapPaise`, `overCap`).
