# Task G31 Notes — Admin Pickup & Delivery API (`apps/api`)

## Final Endpoint List & DTO Fields

### New Endpoints
1. `POST /v1/admin/uploads/delivery-photos`
   - **Roles**: `ADMIN`, `SUPER_ADMIN`
   - **Request**: `multipart/form-data` with single `file` field (max 8 MB, 1 file, 0 extra fields; cleaned/resized to WebP via `processImage(buf, 'promotion')`; capped at `DELIVERY_PHOTOS_PER_DAY` = 200/day per uploader).
   - **Storage key**: `delivery/<adminUserId>/<photoUuid>.webp` (under the uploading admin's own prefix; treated as a private photo key by `photo-links.ts` and `GET /v1/photos/*key`).
   - **Response** (`201`, `IntakePhotoUploadDto`): `{ key: string, url: string }`.

2. `POST /v1/admin/orders/:id/payments/upi`
   - **Roles**: `ADMIN`, `SUPER_ADMIN`
   - **Request** (`RecordAdminUpiDto`):
     - `reference?: string` — optional UPI transaction reference (`4–40` chars matching `/^[A-Za-z0-9_-]{4,40}$/`, trimmed; blank strings normalize to `undefined`).
   - **Behaviour**: Locks the order row (`SELECT ... FOR UPDATE`), checks the order is not `CANCELLED` (`409 ORDER_CANCELLED`), not waived (`409 DUES_WAIVED`), has no open price-increase adjustment (`409 APPROVAL_PENDING`), owes a positive balance (`409 NOTHING_DUE` when `totalPaise - paidPaise <= 0`), and has no unconfirmed `CREATED` `UPI_SHOP` payment waiting (`409 UPI_ALREADY_PENDING`). Creates a `CAPTURED` `Payment` row (`provider: UPI_SHOP`, `amountPaise: due`, `collectedById: actor.id`, `capturedAt: now`, `raw: { reference }` when provided), updates `paidPaise` and `paymentStatus`, emits `Events.PaymentCaptured`, and writes audit entry `payment.upi_recorded`.
   - **Response** (`201`, `PaymentDto`): `{ id, provider: 'UPI_SHOP', status: 'CAPTURED', amountPaise, razorpayPaymentId: null, reference, rejectedReason: null, createdAt }`.

### Updated Endpoints & DTOs
3. `POST /v1/admin/orders/:id/status` (`ChangeStatusDto`)
   - **Roles**: `ADMIN`, `SUPER_ADMIN`
   - **New direct transitions allowed for `ADMIN`** (included in `OrderDto.allowedNextStatuses`):
     - `PENDING → PICKED_UP` (`pickupDriverId` stays `null`)
     - `READY_FOR_DELIVERY → OUT_FOR_DELIVERY` (`deliveryDriverId` stays `null`)
   - **`ChangeStatusDto` fields** (complete):
     - `status: OrderStatus`
     - `note?: string` (max 300)
     - `collectedCash?: boolean` (`DELIVERED` only; `400 CASH_ONLY_WITH_DELIVERY` otherwise)
     - `collectedUpi?: CollectedUpiDto` (`{ reference?: string }`; `DELIVERED` only — `400 UPI_ONLY_WITH_DELIVERY` otherwise; mutually exclusive with `collectedCash` — `400 ONE_PAYMENT_ONLY`; records full remaining balance due as `CAPTURED` `UPI_SHOP` in the delivery transaction, or `409 NOTHING_DUE` if already paid)
     - `keepTravelCharge?: boolean` (`CANCELLED` only; `400 KEEP_ONLY_WITH_CANCEL` otherwise)
     - `code?: string` (`DELIVERED` only, 4 digits; `400 CODE_ONLY_WITH_DELIVERY` otherwise)
     - `reason?: string` (`DELIVERED` without `code`, 3–300 chars; `400 CODE_ONLY_WITH_DELIVERY` otherwise)
     - `photoKeys?: string[]` (`DELIVERED` only — `400 PHOTOS_ONLY_WITH_DELIVERY` otherwise; `0–3` keys, max length 200 each; optional for admin; validates uploader ownership, unused `orderId === null`, and age ≤ 12 hours inside the delivery transaction, or `400 INVALID_PHOTO`)
   - **`OrderPaymentDto.reference`** (on `OrderDto.payments`): Now also surfaces `raw.reference` for captured `UPI_SHOP` payments (previously only `razorpayPaymentId`).

4. **Admin pickup photos (existing endpoints verified in E2E, unchanged)**:
   - `POST /v1/admin/uploads/intake-photos`
   - `PUT /v1/admin/orders/:id/intake`

## Choices & Clarifications from the Brief
- **Reused `PaymentProvider.UPI_SHOP` (no Prisma migration needed)**: `UPI_SHOP` already integrates cleanly across `dues-rules.ts` (`mixBucket` → `'UPI_SHOP'`), `ledger.dto.ts` (`LEDGER_METHODS`), `receipt-email.render.ts` (`'UPI to the shop'`), `payments.controller.ts` (`PaymentDto.reference`), `dues.service.ts` (`pendingUpi` only counts `status: CREATED`, whereas admin UPI is `status: CAPTURED`), and `cash.service.ts` / `drivers.service.ts` (which ignore non-`CASH` payments). No schema change or migration was required.
- **Delivery code push line without `"partner"` wording**: `NotificationsListener` appends `deliveryCodeLine(code)` to `OUT_FOR_DELIVERY` customer notifications. Previously `deliveryCodeLine` hardcoded `"Share it with the partner at the door."`. Added `hasPartner = true` parameter so partner-assigned deliveries keep the existing copy while no-partner (`deliveryDriverId === null`) deliveries append `"Your delivery code is <code>. Share it at the door."` — keeping zero `"partner"` wording across the entire notification.
- **Admin pickup photo sequence**: `PUT /v1/admin/orders/:id/intake` restricts `INTAKE_STATUSES` to `[PICKUP_ASSIGNED, PICKED_UP, PROCESSING]` (asserted by existing E2E tests that expect `409 INTAKE_NOT_ALLOWED` on `PENDING`). Per item 4 ("change nothing"), `INTAKE_STATUSES` was left untouched; in the direct admin flow (and E2E test), the admin uploads via `POST /v1/admin/uploads/intake-photos`, marks `PENDING → PICKED_UP`, and attaches the photo via `PUT /v1/admin/orders/:id/intake`.
- **Private photo key validation**: Updated `PRIVATE_KEY` in `apps/api/src/uploads/photo-links.ts` and `DELIVERY_PHOTO_KEY` in `apps/api/src/orders/delivery-photos.ts` to accept `delivery/<adminUuid>/<photoUuid>.webp` alongside `delivery/<photoUuid>.webp`, so signed private bucket links (`GET /v1/photos/delivery/<adminUuid>/<photoUuid>.webp`) work identically to partner handover photos.

## Places Changed or Verified for Null Partners (`pickupDriverId` / `deliveryDriverId` is `null`)
- **Changed**:
  - `apps/api/src/orders/order-state.ts`: Added `PENDING → PICKED_UP: ['ADMIN']` and `READY_FOR_DELIVERY → OUT_FOR_DELIVERY: ['ADMIN']` (automatically reflected in `OrderDto.allowedNextStatuses`).
  - `apps/api/src/orders/orders.service.ts` (`transition`): Cleared `dispatchFailedAt = null` on `PICKED_UP` and `OUT_FOR_DELIVERY` (previously only cleared on `PICKUP_ASSIGNED` / `DELIVERY_ASSIGNED`), and cancelled open `OfferStatus.PENDING` `DispatchOffer` rows + emitted `Events.OffersClosed` when moving directly to `PICKED_UP` or `OUT_FOR_DELIVERY`.
  - `apps/api/src/orders/order.dto.ts` (`driverJobActive`): Fixed `mine(id)` when `id === null` and `driverId === undefined` so null-driver orders in `PICKED_UP` or `OUT_FOR_DELIVERY` are never treated as active partner jobs.
  - `apps/api/src/notifications/order-status-copy.ts`, `apps/api/src/notifications/notifications.listener.ts`, `apps/api/src/orders/delivery-code.ts`: Added no-partner customer copy for `PICKED_UP` (`"IronDost picked up your clothes for order <N>."`) and `OUT_FOR_DELIVERY` (`"IronDost is on the way with your clothes for order <N>. Your delivery code is <code>. Share it at the door."`) with no `"partner"` wording when `pickupDriverId` / `deliveryDriverId` is `null`.
- **Verified safe without changes**:
  - `apps/api/src/dispatch/dispatch.service.ts`: `runRound` and `sweep` exit cleanly whenever `order.status !== AWAITING_DRIVER[leg]` (`PENDING` / `READY_FOR_DELIVERY`).
  - `apps/api/src/scheduling/pickup-capacity.ts`: `CAPACITY_STATUSES` is `[PENDING, PICKUP_ASSIGNED]`, so `PENDING → PICKED_UP` frees slot capacity regardless of `pickupDriverId`.
  - `apps/api/src/orders/order.dto.ts`: `pickupDriver` / `deliveryDriver` serialize as `null`, timeline `events` record `actorRole: 'ADMIN'`, and `toDeliveryDto` hides door photos from unassigned `DRIVER` viewers while showing them to `CUSTOMER` and `ADMIN` (with `takenBy` for `ADMIN`).
  - `apps/api/src/drivers/drivers.service.ts` & `apps/api/src/cash/cash.service.ts`: Partner task lists, day summaries, routes, and cash handovers filter by non-null driver IDs / `Role.DRIVER` and ignore admin-handled legs and admin-collected cash/UPI.
  - `apps/api/src/insights/insights.service.ts` & `apps/api/src/ratings/ratings.service.ts`: Overall turnaround/on-time metrics use `pickedUpAt` / `deliveredAt`; per-partner breakdowns filter `IS NOT NULL` and ratings snapshot nullable `pickupDriverId` / `deliveryDriverId`.

## Skills Used
Skills used: incremental-implementation, test-driven-development, code-review-and-quality, code-simplification, debugging-and-error-recovery, security-and-hardening, doubt-driven-development, nestjs-best-practices, api-and-interface-design, database-migration, prisma-client-api, supabase-postgres-best-practices, observability-and-instrumentation

## Claude review (9 Dec 2026)

- Checks: `pnpm lint` clean, `typecheck` clean, unit tests 586/586, e2e 261/261, `nest build` ok.
- Contract regenerated (`packages/contracts/openapi.json`) and admin + partner TS clients; customer Dart client unchanged.
- Claude fixes: (1) e2e helpers inferred `{ Authorization }` from a default argument, so passing other auth headers failed typecheck — typed as `Record<string, string>`; (2) the full-flow test read `events` from the status-change response, which does not include history — now reads it from the admin order view.
- Review: transitions are ADMIN-only; direct pickup / out-for-delivery close open offers and clear `dispatchFailedAt`; photo claiming moved into one shared `claimDeliveryPhotosInTx` used by partner and admin; UPI at the door is captured in the delivery transaction and refused with cash (`ONE_PAYMENT_ONLY`); customer copy says "IronDost" when no partner. Partner code untouched in behaviour.
- Rating: brief 5, correct 4, tests 5, review rounds 1.
