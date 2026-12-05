# Task G28: Pay-after-delivery rules in the API (`apps/api`)

Branch `feat/pad-api-g28`, worktree `Code/irondost-g28`. Part of G16–G29 (see `G16-G29-plan.md`). No outside account needed. G26 (partner), G27 (customer) and G29 (admin) build on this, so the API contract below is the source of truth: keep names exactly.

## What exists (read first)
- `Order.paymentMethod` (COD | ONLINE), `paymentStatus`, `totalPaise`, `paidPaise`, `refundedPaise`; `Payment` rows (provider RAZORPAY | CASH), `CashHandover`.
- `PaymentsService.recordCashInTx`, `DriversService.markDelivered` (4-digit code, `PAYMENT_DUE` unless `collectedCash`), admin "delivered without code" path in `orders/orders.service.ts`, `cash/*` (driver cash and handovers), `POST /v1/orders/:id/pay-on-delivery`.
- Jobs: `PgBossScheduler` (`reorder-nudge` is the model for a timed job), notifications (`notifications/*`, push + inbox), Resend order emails (`order-emails/*`), `AuditLog`.
- `BusinessSettings` (add new settings there; admin edits via `PATCH /v1/admin/settings`).

## Contract to build
**Money still due** on an order = `totalPaise - paidPaise` (never below 0, refunds already reduce paid). An order is **in dues** when `status = DELIVERED`, due > 0, and not waived.

1. **Dues block.** `POST /v1/orders` and `POST /v1/orders/quote` for a customer who has any order in dues: 409 `DUES_OUTSTANDING` with `{ orderId, orderNumber, duePaise }` (the oldest). Staff placing a phone order for the customer are not blocked (staff may pass `ignoreDues: true` on the admin order endpoint, written to the order's audit event).
2. **Dues in the customer API.** `GET /v1/me/dues` → `{ items: [{ orderId, orderNumber, duePaise, deliveredAt, waived }], totalDuePaise }` (waived ones omitted). Order DTOs gain `dueState`: `NONE | PAY_AT_DELIVERY | DUE_AFTER_DELIVERY`.
3. **Reminders.** A pg-boss job (hourly) finds in-dues orders 24 h and 72 h after `deliveredAt` and sends a push + inbox notification ("₹X is due for order …, pay now"), once per stage (new columns `duesReminded24At`, `duesReminded72At` on `Order`). Copy in the existing notification-copy style, English.
4. **Receipts.** When money is confirmed (Razorpay verify/webhook or a cash/UPI entry that completes payment) send an inbox + push notification "Payment received ₹X for order …" once (reuse the idempotency used for payment notifications; no double send on webhook retries). Email receipt through the Resend service when the customer has an email and the service is on.
5. **Admin overrides** (ADMIN and SUPER_ADMIN, each needs a non-empty `reason`, each writes an `AuditLog` row and an `OrderEvent`):
   - `POST /v1/admin/orders/:id/dues/waive` — new nullable columns `duesWaivedAt`, `duesWaivedById`, `duesWaivedReason`; a waived order is not in dues and does not block.
   - `POST /v1/admin/orders/:id/deliver-with-dues` — mark an order delivered while money is still due (allowed past `PAYMENT_DUE`), reason required; the order becomes in dues. Reuse the status-change path; keep the delivery code rules as they are.
   - Settling is already possible with `POST /v1/admin/orders/:id/payments/cash`; confirm it clears dues.
6. **Admin dues list.** `GET /v1/admin/dues?minDaysOverdue=&customer=&page=` → items `{ orderId, orderNumber, customer {id,name,phone}, duePaise, deliveredAt, daysOverdue, remindedAt24, remindedAt72, waived }` plus `totalDuePaise`; `GET /v1/admin/dues/summary` → `{ totalDuePaise, count, oldestDays }`.
7. **Rider cash held and soft cap.** New setting `cashSoftCapPaise` (default 500000 = ₹5,000, 0 = off) in `BusinessSettings` and the admin settings DTO. `GET /v1/driver/cash` gains `softCapPaise` and `overCap: boolean`. `GET /v1/admin/drivers` (or the cash summary) gains `cashHeldPaise` per partner. Handovers get `method: CASH | UPI` (partner says how they gave the money to the shop; default CASH); admin "receive" shows it.
8. **UPI to the shop QR (backup).** `POST /v1/driver/orders/:id/payments/upi-shop` `{ amountPaise, reference? }` records a `Payment` with a new provider `UPI_SHOP`, status `CREATED` (pending), `collectedById` = partner. It lets the partner finish delivery (the `PAYMENT_DUE` guard treats a pending UPI_SHOP payment for the full due amount as collected) but the order's `paidPaise` does not change until admin confirms: `POST /v1/admin/payments/:id/confirm-upi` (marks captured, updates `paidPaise` and `paymentStatus`, sends the receipt notification) or `…/reject-upi` (reason; order goes back in dues). `GET /v1/admin/dues` includes orders whose only payment is a pending UPI_SHOP one, flagged `pendingUpi: true`.
9. **Payment mix report.** `GET /v1/admin/payments/mix?from=&to=` (IST dates) → counts and paise by `ONLINE_BEFORE_ARRIVAL`, `UPI_AT_DOOR` (Razorpay/Cashfree paid after pickup), `UPI_SHOP`, `CASH`, `WAIVED`, plus `avgDaysToCollect` for orders that were once in dues.

## Rules
- Work only in this worktree. No new npm packages. One Prisma migration (`20261206…_pay_after_delivery`, sorts after `20261205090000`) created against a throwaway local database; enums extended with `UPI_SHOP` and `CashHandoverMethod`. Check constraints: waived columns all null or all set; `cashSoftCapPaise >= 0`.
- Regenerate `packages/contracts/openapi.json`, then admin/partner `gen:api` and the customer Dart client (`dart run swagger_parser && dart run build_runner build -d` in `apps/customer`; check which generator the repo currently uses on this branch).
- Roles and rate limits like the neighbouring endpoints. Never log phone numbers.
- Tests: unit tests for due maths and the block (including waived, refunded, cancelled, not-delivered), reminder stage selection (once only), receipt idempotency, UPI_SHOP confirm/reject paths, cap flag, mix report. `pnpm --filter @laundry/api test`, lint and build must pass.
- Notes in `docs/gemini-tasks/G28-pay-after-delivery-api-notes.md`: the final endpoint list, anything you changed from this brief and why.
