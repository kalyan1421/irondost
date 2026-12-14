# Task G9: delivery features for partners (`apps/api`, `apps/partner`, `apps/admin`, `apps/customer`)

Branch `feat/delivery-g9`, worktree `Code/irondost-g9`. Coder: Claude (Gemini quota). Reviewer: Claude. Ships in 2.4 (API, partner and admin deploy from `main`; the customer-app part ships with the next store build).

Owner decision, 2 Dec 2026: delivery partners get (1) a proof photo at handover, (2) an end-of-day cash handover that admin marks received, and (3) a day route with one-tap directions. Not chosen: a "customer not home" button.

## What exists (read first)
- Delivery: `POST /v1/driver/orders/:id/delivered` with `{ code, collectedCash?, note? }` → `DriversService.markDelivered` (`apps/api/src/drivers/drivers.service.ts` ~164): 4-digit code check, `PAYMENT_DUE` unless `collectedCash`, cash recorded by `PaymentsService.recordCashInTx`. Partner UI: `apps/partner/src/components/deliver-sheet.tsx`.
- Pickup photos (just merged, #21) and private photos (#32): reuse the same upload service, private-bucket storage and signed links (`GET /v1/photos/<key>`) for delivery photos. Look at how intake/pickup photos are modelled (`OrderIntakePhoto`), uploaded (`/v1/driver/uploads/pickup-photos`) and shown (`toIntakeDto`, customer `intake_receipt.dart`, admin `intake-card.tsx`).
- Partner day summary: `GET /v1/driver/summary` (`DriverSummaryDto`). Partner screens: Today (`src/app/(app)/page.tsx`), Order, Done, Me. Directions button exists (i18n key `directions`).
- Addresses and orders carry latitude/longitude (`pickupLatitude/Longitude` on orders).

## Rules
- Work only in this worktree. No new npm or pub packages. Money is integer paise. IST for "today".
- One Prisma migration, created against a throwaway local database, named to sort after `20261205090000` (e.g. `20261206090000_delivery_features`). Never touch `laundry_v2_dev` or any remote database.
- Regenerate `packages/contracts/openapi.json`, admin/partner `gen:api` and the customer Dart client (`dart run swagger_parser && dart run build_runner build -d`) after API changes.
- Customer-app strings in both `app_en.arb` and `app_te.arb` (Telugu marked for review), partner strings in `en.ts` and `te.ts`.
- The repo is public: test data only (example.com, +91 90000 0000x).

## 1. Proof photo at delivery
- API: `POST /v1/driver/uploads/delivery-photos` (same handling and limits as pickup photos; private bucket when set). `delivered` accepts `photoKeys: string[]` (1–3) and **requires at least one** (400 `DELIVERY_PHOTO_REQUIRED`, "Take a photo of the handover"). Photos must be the partner's own fresh uploads. New model `OrderDeliveryPhoto` (order, key, uploadedBy, createdAt).
- Order DTOs: `delivery.photos` (signed URLs) for the customer who owns the order, the assigned partner and staff.
- Partner: the deliver sheet gets a photo step (camera/gallery, shrunk on the phone like pickup photos) before the code; Delivered stays disabled until a photo is uploaded.
- Admin: order page shows the delivery photo(s) with time and partner.
- Customer app: order detail shows "Delivery photo" for delivered orders (tap to view full size). Add to the account-deletion scrub (#32) so delivery photos are deleted too.

## 2. End-of-day cash handover
- API model `CashHandover`: driver, `businessDate` (IST date), `amountPaise` (sum of the cash payments it covers), status `PENDING` | `RECEIVED` | `DISPUTED`, `receivedAmountPaise`, `receivedById`, `receivedAt`, `note`; and a link from each covered cash payment (`payments.cash_handover_id`, nullable) so a payment is handed over once.
- Partner: `GET /v1/driver/cash` → cash collected but not yet handed over (per order: number, amount, time) and the open handover if any. `POST /v1/driver/cash/handovers` → creates a PENDING handover of all not-yet-handed-over cash (409 if nothing to hand over). Partner UI: on Today and Done, a "Cash with you: ₹X" card; "Hand over ₹X" with a confirm; then "Waiting for the shop to confirm ₹X".
- Admin: new page **Cash handovers** (nav under Partners): pending first, each with partner, date, amount and its orders. "Mark received" asks for the amount received (prefilled) and a note; a different amount marks it `DISPUTED` and shows both figures. Received/disputed history is filterable by partner and date. Only ADMIN and SUPER_ADMIN.
- Audit-log entries for create, receive and dispute. Notify the partner (push + inbox, like other partner messages) when the shop marks it received or disputed.
- Tests: amounts sum correctly; a payment can't be in two handovers; one partner can't see or hand over another's cash; dispute path.

## 3. Day route
- API: `GET /v1/driver/route?date=YYYY-MM-DD` (default today IST): the partner's pickups and deliveries for that day with order number, kind, slot window, area, lat/lng (or null), status; ordered by slot window, then within a window by nearest-neighbour from the partner's last known location (`PUT /v1/driver/location` exists) or the service hub from settings. Pure function for the ordering with unit tests (no external routing API).
- Partner: a "Route" tab or a section on Today listing the stops in that order with numbers, slot, area, a one-tap "Directions" (Google Maps directions URL to that stop) and "Open the whole route in Google Maps" (multi-stop URL, up to 9 waypoints; split into parts if more). Stops without coordinates show the address text and are put last with a note.

## Done when
API typecheck, lint, unit and e2e pass; migration drift check (`pnpm --filter @laundry/api db:drift` with `SHADOW_DATABASE_URL` pointing at a throwaway DB) shows no difference; partner and admin typecheck, lint, tests and build pass; customer `flutter analyze`, tests, coverage floor, string scanner and token lint pass. Write `docs/gemini-tasks/G9-delivery-features-notes.md` (files, endpoints, migration, what to test on a phone, what the owner must know about handovers).
