# Task G7: pickup photos and item changes in the partner app (`apps/api`, `apps/partner`)

Branch `gemini/pickup-photos-items`, worktree `Code/irondost-g7`. Coder: Gemini. Reviewer: Claude. Ships in 2.4.

Why: the owner decided on 2 Dec that at the customer's door the pickup partner **takes photos** of the clothes (required) and **can change the items**. A higher total needs the customer's OK in the customer app before the partner can mark "Picked up". This replaces the 30 Nov rule "partners never count items".

## What already exists (read these first)
- Partner item edits: `PUT /v1/driver/orders/:id/items` in `apps/api/src/drivers/drivers.controller.ts` (~line 87). Only the pickup partner, only while the order is `PICKUP_ASSIGNED` (else 409 `ITEMS_LOCKED`). It calls `OrdersService.updateItems` (`apps/api/src/orders/orders.service.ts`, ~line 996): a lower or equal total applies at once; a higher one creates an `OrderAdjustment` (PENDING_CUSTOMER) that the customer approves or declines in the customer app (`price_approval.dart`, already built). While it is pending, the transition to `PICKED_UP` fails with `APPROVAL_PENDING`.
- Intake photos: admin-only today. Upload `POST /v1/admin/uploads/intake-photos` (`apps/api/src/uploads/uploads.controller.ts`, `IntakeUploadsController`: multipart, 8 MB, WebP, prefix `intake/`, 200 per staff per day) and `PUT /v1/admin/orders/:id/intake` (`{count, note, photoKeys ≤5}`) → `OrdersService.recordIntake` (~line 897). Rules in `apps/api/src/orders/intake.ts`. Model `OrderIntakePhoto`; `Order.intakeCount/intakeNote/intakeAt/intakeById`. The customer app shows intake photos (`intake_receipt.dart`) and admin shows them (`intake-card.tsx`), so photos saved through intake appear there with no change.
- Partner app order screen: `apps/partner/src/app/(app)/order/page.tsx`, API calls in `apps/partner/src/lib/api/partner-api.ts`, typed client generated from `packages/contracts/openapi.json` into `apps/partner/src/lib/api/schema.d.ts`. The comment in `apps/partner/src/lib/jobs.ts` "Partners never count items" must be updated.
- Public price list: `GET /v1/catalog` (categories with items, prices, `isActive`).

## Rules (read carefully)
- Edit files ONLY inside this worktree: `apps/api/`, `apps/partner/`, and your notes file in `docs/gemini-tasks/`. You cannot run shell commands. Claude regenerates `packages/contracts/openapi.json` and the typed clients, runs the tests and sends you failures. Write the new endpoints with the same Swagger decorators as their neighbours so the contract regenerates correctly, and write the partner code against the types you expect (`paths['/v1/driver/...']`), as the neighbouring calls do.
- NestJS + Prisma in the API, Next.js (static export) + TanStack Query in the partner app. Follow the existing style. **No new packages.** No database migration is needed; if you think one is, stop and explain in your notes instead.
- Every customer-visible message through the customer app stays as it is (the price approval and intake receipt are already built).
- Brand name is "IronDost" only.

## Changes required

### 1. API: partners can add pickup photos
- `POST /v1/driver/uploads/pickup-photos`, `@Roles(DRIVER)`: the same upload handling and limits as the admin intake upload (reuse the service/helper rather than copying it). Returns the same `{ key, url }` shape.
- `PUT /v1/driver/orders/:id/pickup-photos` with `{ photoKeys: string[] (1–5), note?: string ≤300 }`, `@Roles(DRIVER)`: only the order's pickup partner (reuse how `drivers.controller.ts` finds the partner's order), only while the order is `PICKUP_ASSIGNED` (else 409 `PHOTOS_LOCKED`, "Photos can only be added at pickup"). It records the photos through `recordIntake` with `count` = the sum of the order's current item quantities and the actor as the partner, so they show in the customer app and admin as the intake. Returns the driver's order view, like the items endpoint.
- `POST /v1/driver/orders/:id/picked-up` now requires at least one intake photo on the order: otherwise 409 `PICKUP_PHOTOS_REQUIRED`, "Add at least one photo of the clothes before marking picked up". The admin status change is not affected.
- The driver order DTO includes the intake (photos with URLs, note) and any pending price request (old total, new total, expires at), so the partner app can show them. Reuse `toIntakeDto` and the adjustment DTO the customer side uses.
- Tests next to the existing ones (unit and e2e, following `apps/api/test/`): upload as DRIVER; another partner's order is refused; photos refused after pickup; picked-up refused without photos and allowed with one; item increase → picked-up refused with `APPROVAL_PENDING` until the customer approves; item decrease applies at once.

### 2. Partner app: the pickup step
On the order screen, while the job is a pickup and the order is `PICKUP_ASSIGNED`, above the "Picked up" button:
- **Photos (required):** "Photos of the clothes" with an add button (`<input type="file" accept="image/*" capture="environment">`, more than one allowed), up to 5. Each uploads at once with a spinner and shows as a thumbnail with a remove button; on upload failure, show "Couldn't upload, try again" on that tile. When the partner has at least one, they press "Save photos" (or saving happens automatically after each upload: choose the simpler, and say which in the notes) → `PUT .../pickup-photos`.
- **Items:** the booked items with − / + steppers, a remove button, and "Add item" (opens a sheet listing the price list by service from `GET /v1/catalog`, active items only). Show the new total live. "Save items" → `PUT .../items` with the order's `revision` as `expectedRevision`.
  - Total lower or equal: "Items updated".
  - Total higher: a banner "Waiting for the customer's OK: new total ₹X (was ₹Y)". It updates when the customer decides (the partner app already refreshes on realtime order events; use the same query invalidation). Declined or expired: "The customer kept the original items" and the items reset.
- **"Picked up" button:** disabled with a short reason until at least one photo is saved and no price request is pending. Still send the request if pressed by keyboard and show the API's message.
- Update the `jobs.ts` comment to the new rule.
- Component tests next to `order-page.test.tsx`, using the existing fetch stub: photos required before Picked up; a higher total shows the waiting banner and blocks Picked up; a lower total shows "Items updated".

### 3. Notes
`docs/gemini-tasks/G7-pickup-photos-items-notes.md`: endpoints added, files changed, what the partner sees step by step, and what Claude should test on a phone.

## Done when
API typecheck, lint, unit and e2e tests pass; the partner app's typecheck, lint, tests and build pass; and a partner can photograph the clothes, change items, wait for the customer's OK on a higher total, and then mark Picked up.
