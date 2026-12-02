# G7 notes: pickup photos and item changes in the partner app

Done by Claude in place of Gemini, 2 Dec 2026. Branch `gemini/pickup-photos-items`. No new packages, no migration.

## Endpoints

| Method and path | Who | What |
| --- | --- | --- |
| `POST /v1/driver/uploads/pickup-photos` | DRIVER | Multipart `file`. The same handling and limits as `POST /v1/admin/uploads/intake-photos` (8 MB, WebP, `intake/` prefix, 200 a day per uploader); both now call one `IntakePhotoUploads` service. Returns `{ key, url }`. |
| `PUT /v1/driver/orders/:id/pickup-photos` | DRIVER | `{ photoKeys: 1–5, note?: ≤300 }`. Only the order's pickup partner (another partner gets 404, as for every driver order route), only while `PICKUP_ASSIGNED`, else 409 `PHOTOS_LOCKED`. Saved through `OrdersService.recordIntake` with count = the booked quantities added up and the partner as the actor, so the customer app (`intake_receipt.dart`) and admin (`intake-card.tsx`) show them unchanged. Saving again replaces the photos and the note. Returns the driver's order view. |
| `POST /v1/driver/orders/:id/items/quote` | DRIVER | Same body as `PUT .../items`; returns the admin's `ItemEditPreviewDto` (old and new total, `requiresApproval`). Not in the brief: added so the partner's "new total" is the API's number (discount, travel charge, Express) rather than a guess. Same guard as items (409 `ITEMS_LOCKED`). |
| `POST /v1/driver/orders/:id/picked-up` (changed) | DRIVER | Needs at least one intake photo on the order: 409 `PICKUP_PHOTOS_REQUIRED`, "Add at least one photo of the clothes before marking picked up". The check runs inside the status change after the transition, partner and `APPROVAL_PENDING` checks, so a wrong partner still gets 403. Staff status changes in admin are not affected. |

The driver order view already carried `intake` (photo URLs, note, count) and `adjustments` (old and new total, expiry). It now also carries `intake.photoKeys` for the partner (needed to add or remove a photo); the customer view still has neither keys nor `recordedBy`.

## Files changed

API
- `apps/api/src/uploads/uploads.controller.ts`: `IntakePhotoUploads` service, admin controller uses it, new `DriverUploadsController`.
- `apps/api/src/drivers/drivers.controller.ts`: `pickup-photos`, `items/quote`, shared `ITEMS_LOCKED` guard.
- `apps/api/src/drivers/drivers.service.ts`: photo check in `markPickedUp`.
- `apps/api/src/orders/intake.ts`: `pickupPieceCount`, `canAddPickupPhotos`.
- `apps/api/src/orders/order.dto.ts`: `PickupPhotosDto`; partner sees `intake.photoKeys`.
- Tests: `intake.spec.ts` (new), `order.dto.spec.ts`, `test/app.e2e-spec.ts` (new "pickup photos and item changes at the door" block; existing partner pickups now add a photo first).

Contract and clients: `packages/contracts/openapi.json`, `apps/partner/src/lib/api/schema.d.ts`, `apps/admin/src/lib/api/schema.d.ts`, `apps/customer/lib/data/api/models/order_intake_dto.dart` (a doc comment only).

Partner app
- `src/components/pickup-step.tsx` (new): photos and items at the door.
- `src/app/(app)/order/page.tsx`: shows the pickup step instead of the items list while the job is a pickup; "Picked up" waits with a reason.
- `src/lib/jobs.ts`: new rule in the comment, `pendingRequest`, `pickupBlock`.
- `src/lib/api/client.ts` (multipart body), `partner-api.ts`, `types.ts`, `src/lib/errors.ts`, `src/i18n/en.ts`, `src/i18n/te.ts`.
- Tests: `order-page.test.tsx`, `jobs.test.ts`.

## What the partner sees

On a pickup job in `PICKUP_ASSIGNED`, between the address and the payment:

1. **Photos of the clothes.** "Add photo" opens the camera (`capture="environment"`, several allowed, up to 5). Each photo is scaled down on the phone (2000 px JPEG), uploads with a spinner on its tile, then is **saved on the order at once** (no "Save photos" button: the simpler choice). A failed upload shows "Couldn't upload, try again" on its tile with try-again and remove buttons. A saved photo has a remove button while there are at least two (the API needs at least one).
2. **Items.** The booked items with − / + and remove, and "Add item" (a sheet with the price list by service, active items only). As soon as the items differ, the box shows "New total ₹X (was ₹Y)" from the API, with "The customer must OK this…" when it is higher. "Save items" sends the order's revision.
   - Lower or equal: "Items updated".
   - Higher: "Waiting for the customer's OK: new total ₹X (was ₹Y)"; the steppers lock and show the proposed items. When the customer decides, the realtime order event refreshes the order: approved shows "The customer approved the new total" and the new items; declined or expired shows "The customer kept the original items" and the original items.
3. **Picked up.** Looks disabled with a reason above it until a photo is saved ("Add a photo of the clothes first"), no request is waiting ("Waiting for the customer's OK on the new total") and no item change is left unsaved ("Save or undo your item changes first": not in the brief, added so the partner cannot pick up with edits they forgot to save). It still answers a press: the confirm sheet opens, the API refuses and its message shows.

All new words are in English and Telugu.

## Decisions to check (owner)

- **The customer gets a push when the partner saves the first photo**: "We counted N pieces at pickup" (the existing intake notification, sent once). N is the booked quantity at that moment. If the partner then changes the items, the intake count is not updated; staff can correct it in admin. If this push is unwanted at the door, the listener needs a change.
- **Count for kg items**: the count adds up quantities, so a 3 kg wash counts as 3 "pieces". Same rule the brief gives; worth a look if kg orders are common.
- The APPROVAL_PENDING message in the partner app changed from "…Call the shop" to "The customer has to OK the new total in their app first", since the partner now asks for the change themselves.

## Test on a phone

1. Assign a pickup to a test partner; open it in the partner app (Android Chrome and iPhone Safari).
2. Press "Picked up" with no photo: reason shows, the API message shows after confirming.
3. Add a photo with the camera; check the tile spinner, then the thumbnail. Add 4 more; the button greys out at 5. Remove one.
4. Turn on flight mode, add a photo: "Couldn't upload, try again"; turn it off, tap try again.
5. Big photos (a 50+ MP camera, a HEIC photo on iPhone) upload and look right way up in admin and the customer app.
6. Customer app: the intake receipt shows the photos; the "We counted…" push arrives once.
7. Lower an item: "Items updated", the job card count changes.
8. Raise an item: the waiting banner; customer approves in the customer app: the partner screen updates without reload and "Picked up" works. Repeat with decline, and with the request left to expire.
9. Add an item from the price list; inactive items are not listed.
10. Telugu: switch language and check the new texts fit the buttons.
