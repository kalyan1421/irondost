# Task G31: The admin does every pickup and delivery step (`apps/api`)

Branch `gemini/admin-delivery-api`, worktree `Code/irondost-g31`. Spec: `docs/2026-12-09-team-app-spec.md`.
The shop has no delivery partners any more: **one role, admin, does everything** from the new IronDost Admin app.
Today some steps work only on the partner (DRIVER) endpoints. Open them to ADMIN / SUPER_ADMIN.
**You cannot run commands.** Claude runs lint, tests, build, OpenAPI regeneration and the clients' `gen:api` after
you finish; write code and tests that will pass them.

## Read first
- `apps/api/src/orders/order-state.ts` (+ spec), `orders/orders.service.ts` (`transition`), `orders/admin-orders.controller.ts`
  (`changeStatus`, `ChangeStatusDto`), `drivers/drivers.service.ts` (`markPickedUp`, `startDelivery`, `markDelivered`,
  photo checks), `drivers/drivers.controller.ts`, `uploads/uploads.controller.ts` (`IntakeUploadsController`,
  `DriverUploadsController`, `DeliveryPhotoUploads`), `payments/payments.controller.ts` (cash, `upi-shop`,
  confirm/reject UPI), `payments/payments.service.ts`, `dispatch/dispatch.service.ts`, `notifications/notifications.listener.ts`,
  `orders/order.dto.ts` (`allowedNextStatuses`, delivery photos in the DTO), and the e2e tests under `apps/api/test`.

## Build
1. **Steps without assigning.** In `TRANSITIONS` add `PENDING → PICKED_UP: ['ADMIN']` and
   `READY_FOR_DELIVERY → OUT_FOR_DELIVERY: ['ADMIN']`. The admin is the actor; no partner is set. Then check every place
   that assumes a partner on PICKED_UP or OUT_FOR_DELIVERY (dispatch listeners and timers, capacity counts, customer
   notification copy such as "partner on the way", order timeline, partner stats, cash summaries) and make each one
   correct when `pickupDriverId` / `deliveryDriverId` is null. Customer copy for these steps without a partner:
   "IronDost picked up your clothes" / "IronDost is on the way with your clothes" (English; follow the existing copy files).
   `allowedNextStatuses` for ADMIN must include the new steps.
2. **Admin delivery proof photos.** Add `POST /v1/admin/uploads/delivery-photos` (same limits and processing as the
   driver one, stored under the admin's own prefix). Add optional `photoKeys` (0–3) to `ChangeStatusDto`, only allowed
   with `status: DELIVERED` (400 `PHOTOS_ONLY_WITH_DELIVERY` otherwise). Validate them like the driver path (the
   uploader's own fresh, unused uploads; 400 `INVALID_PHOTO`) and attach them in the same transaction, so the order DTO
   and customer app show them exactly like a partner's photos. Photos stay optional for admin in the API.
3. **UPI at the door by the admin.** Add optional `collectedUpi: { reference?: string }` to `ChangeStatusDto`, only with
   `status: DELIVERED`, not together with `collectedCash` (400 `ONE_PAYMENT_ONLY`). In the delivery transaction it
   records a payment for the full amount still due as **captured** (the admin is the one who would confirm it), sets
   `paidPaise` / `paymentStatus`, emits `PaymentCaptured`, and writes the audit entry like the cash path. Reuse the
   `UPI_SHOP` provider unless you find a clear reason not to; say what you chose in the notes. Also a standalone
   `POST /v1/admin/orders/:id/payments/upi` `{ reference? }` for UPI received outside a delivery (same rules, 409 when
   nothing is due).
4. **Pickup photos** already work for admin (`POST /v1/admin/uploads/intake-photos` + `PUT /v1/admin/orders/:id/intake`):
   change nothing, but add an e2e test that an admin can upload a photo, attach it, and mark PENDING → PICKED_UP.
5. Do **not** delete partner code in this task (that is a later task).

## Tests
- `order-state.spec.ts`: the two new admin steps; DRIVER and CUSTOMER still cannot make them.
- Unit/e2e: admin full flow with no partner: create → PICKED_UP → PROCESSING → READY_FOR_DELIVERY →
  OUT_FOR_DELIVERY → DELIVERED with code, proof photo and UPI; with cash; delivered without code (reason).
- Photo key rules (another user's key, used key, old key, too many, with a non-delivered status).
- UPI: captured once, no double payment on retry (use the order revision / idempotency the cash path uses),
  409 when nothing due, `ONE_PAYMENT_ONLY`.
- Notifications: customer copy for the no-partner steps; no "partner" wording.
- Existing tests must still pass. A second-admin test where an endpoint touches uploads.

## Rules
- Work only in this worktree. No new packages. No Prisma migration unless truly needed (if you add one, name it
  `20261209…_admin_delivery`, after `20261206120000`, and explain why in the notes).
- Never log phone numbers. Roles and rate limits like the neighbouring endpoints.
- Notes in `docs/gemini-tasks/G31-admin-delivery-api-notes.md`: final endpoint list and DTO fields, anything changed from
  this brief and why, places you changed for null partners, `Skills used:` line.
