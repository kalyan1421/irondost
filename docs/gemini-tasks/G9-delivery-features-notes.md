# Task G9: delivery features — notes

Branch `feat/delivery-g9`. Three things for delivery partners: a proof photo at handover (required), an end-of-day
cash handover that admin marks received, and a day route with one-tap Google Maps directions.

## Endpoints

| Method and path | Who | What |
|---|---|---|
| `POST /v1/driver/uploads/delivery-photos` | partner | One handover photo (max 8 MB, cleaned to WebP, 200 a day). Returns `{ key, url }`; key is `delivery/<uuid>.webp`, private when a private bucket is set. |
| `POST /v1/driver/orders/:id/delivered` | partner | Now needs `photoKeys` (1–3). None: `400 DELIVERY_PHOTO_REQUIRED` "Take a photo of the handover". A key that is not this partner's own upload from the last 12 hours, or is already on an order: `400 INVALID_PHOTO`. Checked after the code and money-due checks, inside the delivery transaction. |
| `GET /v1/driver/cash` | partner | `cashWithYouPaise`, the payments behind it (order number, amount, time), handovers waiting for the shop, and the last one the shop decided (7 days). |
| `POST /v1/driver/cash/handovers` | partner | `{ amountPaise }` = the amount the partner confirmed. Creates one `PENDING` handover of every cash payment not handed over yet. `409 NOTHING_TO_HAND_OVER`, or `409 CASH_CHANGED` (with `details.cashWithYouPaise`) when the amount no longer matches. |
| `GET /v1/admin/cash-handovers` | ADMIN, SUPER_ADMIN | Paged; pending first, then newest. Filters `status` (`PENDING`, `RECEIVED`, `DISPUTED`, `DECIDED`), `driverId`, `from`/`to` (IST business date). Also `pendingPaise` (all pending, whatever the filters). |
| `POST /v1/admin/cash-handovers/:id/receive` | ADMIN, SUPER_ADMIN | `{ receivedAmountPaise, note? }`. Same amount → `RECEIVED`, any other → `DISPUTED` (both figures kept). `409 ALREADY_DECIDED` the second time. |
| `GET /v1/driver/route?date=YYYY-MM-DD` | partner | The partner's pickups and deliveries booked for that day (default today IST), in visiting order with `sequence`, kind, slot, area, address, lat/lng, status, `done`; `origin` is `PARTNER`, `HUB` or null. |

`OrderDto.delivery.photos[]` (`url`, `takenAt`, and `takenBy` for staff) is on single-order reads for the customer who
owns the order, staff, and the order's delivery partner (not its pickup partner). List rows leave it out. Delivery
photos are deleted (rows and files) with the customer's account, like intake photos.

## Data (migration `20261206090000_delivery_features`)

Additive only: enum `CashHandoverStatus`; tables `order_delivery_photos` and `cash_handovers` (CHECKs: amount > 0,
received ≥ 0, note ≤ 300); nullable `payments.cash_handover_id` (FK, RESTRICT) so a payment is in one handover at
most; nullable `business_settings.cash_handover_from`, set to the moment the migration runs. Drift check: no
difference.

## Rules worth knowing

- **One handover per payment.** The handover claims payments with `cash_handover_id IS NULL` in its transaction and
  rolls back if any was taken in the meantime (two phones tapping at once: one wins, the other gets `CASH_CHANGED`).
- **Only cash recorded from the migration onwards counts.** Cash partners collected before handovers existed is not
  asked for (`business_settings.cash_handover_from`). Staff cash (recorded in admin) never shows: only payments the
  partner recorded at a delivery.
- **Route order** (`apps/api/src/drivers/route-order.ts`, pure, unit tested): slot window by window (morning, noon,
  evening); within a window nearest stop next (straight-line distance), starting from the partner's location if sent in
  the last 12 hours, else the hub from settings, and carrying on from the last stop of the window before. Stops with no
  map pin come last; finished stops after that, area only. No routing service.
- **Google Maps links** (`apps/partner/src/lib/route.ts`): one stop is a `dir/?api=1&destination=` link; the whole
  route is destination + up to 9 waypoints per link, split into parts beyond that, with no origin so Maps starts from
  where the phone is.
- **Push.** The partner gets an inbox message and push (`type: cash_handover`) when staff mark a handover received or
  disputed. The partner app also re-reads its cash every minute.
- **Audit log.** `cash_handover.created` (actor: the partner), `cash_handover.received` / `cash_handover.disputed`
  (actor: staff, with both amounts and the note).

## Apps

- **Partner**: Delivered sheet starts with the photo (camera, shrunk on the phone, 1–3, retry/remove); Next stays off
  until one has uploaded; a refused photo returns to the photo step. "Cash with you: ₹X" card on Today and Done with
  "Hand over ₹X" → confirm → "Waiting for the shop to confirm ₹X", then received or the shop's different count. New
  Route tab. The Done day card now says "Cash you recorded at deliveries on this day" instead of "Hand over ₹X".
- **Admin**: Cash handovers page (nav under Delivery partners): waiting to be counted, then history with status,
  partner and date filters. Order page: Delivery photo card with time and partner.
- **Customer**: delivered order detail shows "Delivery photo · time" with tap-to-enlarge. Telugu strings marked
  `TODO te review` and listed in `docs/telugu-review.md`.

## What the owner must know about handovers

1. At the end of the day the partner taps **Hand over ₹X** in the partner app and gives you the cash.
2. Open **Cash handovers** in admin, count it and tap **Mark received**. The amount is prefilled; if you counted a
   different amount, type what you counted and add a note: it is saved as **Disputed** with both figures, and the
   partner is told. A decision cannot be changed afterwards (a new handover covers the next cash).
3. Cash handed over to you before this release is not in the system: the first handover after the deploy covers only
   cash collected after the deploy.

## Test on a real phone

1. Partner app: Delivered on an order → camera opens from **Take photo**; check a 10 MB camera photo uploads quickly on
   mobile data, Next only works after the upload, then the code, then cash. Try with location off.
2. Customer app (next store build): open that order, see **Delivery photo**, tap it full screen.
3. Admin: the order shows the photo with time and partner.
4. Partner: Today and Done show **Cash with you**; Hand over → confirm; admin marks received with a different amount →
   partner gets the push and sees the shop's count.
5. Route tab: with 3+ stops, check the numbering, **Directions** opens Google Maps navigation on Android and iPhone, and
   **Open the whole route** opens one route with all stops (try 11+ stops to see the parts).

## Tests

API unit 474 → 488, e2e 247 → 252; partner 101 → 116; admin 100 → 107; customer 935 → 938. Customer coverage 86.2%
(floor 82%), hard-coded strings 0, token lint passing.
