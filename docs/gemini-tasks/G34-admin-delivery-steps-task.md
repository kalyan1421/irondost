# G34 — IronDost Admin app: pickup and delivery steps (photos, items, code, payment, dues)

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude runs `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles the first time, and put anything you could not check in the notes file.

**This task is test-first (TDD).** Write each test before its code. In the notes, list the tests that fail on the current code and why. Claude runs them on the old code to confirm they fail, then on yours.

Read first:
- `docs/2026-12-09-team-app-spec.md` (one admin role does every step) and `docs/gemini-tasks/G31-admin-delivery-api-task.md` and its notes (the API this task uses).
- `docs/gemini-tasks/G33-admin-today-order-notes.md` and the code it added: `lib/features/order_detail/` (`next_step_action.dart`, `order_detail_screen.dart`, `order_detail_repository.dart`), `lib/features/today/`. G33 shows a "comes in the next update" sheet for **Mark picked up** and **Mark delivered**: replace both with the real flows.
- **Parity source (partner app; the rules move to the admin, the partner UI does not):** `apps/partner/src/app/(app)/order/page.tsx`, `apps/partner/src/components/pickup-step.tsx`, `deliver-sheet.tsx`, `payment-link-slot.tsx` and their tests, plus `apps/partner/src/lib/` (`pickupBlock`, `nextStep`). The web admin's `apps/admin/src/app/(app)/orders/[id]/_components/` (`items-card`, `intake-card`, `deliver-with-dues`, `payments-card`, `delivery-photos-card`) for admin-only actions.
- API: `apps/api/src/orders/order.dto.ts` (`ChangeStatusDto`: `code`, `reason`, `photoKeys`, `collectedCash`, `collectedUpi`), the admin orders controller (`PUT /items`, `POST /items/quote`, `PUT /intake`, `POST /deliver-with-dues`), the uploads controller (`POST /v1/admin/uploads/intake-photos`, `/delivery-photos`, multipart field name: read it from the controller).
- Generated client `lib/data/api/` (**never edit**). Request bodies already leave out null fields (`build.yaml`). For multipart uploads, read how the generated client takes a file. If it cannot, call Dio directly through `dioProvider` with `FormData`, and say so in the notes.
- Skills index `~/.gemini/skills/INDEX.md`: Flutter/Riverpod, testing (test-driven-development), accessibility.

## Already done for you (do not redo)
- `image_picker: ^1.2.4` is in `pubspec.yaml` (fetched). iOS camera and photo-library usage strings are in `Info.plist`.

## Part A — Pickup ("Mark picked up", from PENDING / PICKUP_ASSIGNED)
A full-screen **Pickup** page opened from the next-step button:
1. **Photos** (1–5): take with the camera or choose from the library. Each photo uploads right away to `/v1/admin/uploads/intake-photos`, showing progress, a thumbnail, remove, and retry on failure. At least **one photo is required** (same rule as the partner `pickupBlock`).
2. **Pieces counted** (number stepper, required ≥ 1) and an optional **note**.
3. **Items**: the order's items with quantity steppers and add/remove, priced by `POST /items/quote`. If the new total is higher than the customer approved, say so plainly: "The total goes up from ₹X to ₹Y. The customer must approve it in the app before pickup." Follow the API: if it creates a price approval, show "Waiting for the customer's OK" and block the step until it is approved (live refresh on `order.updated`). Read the partner `pickupBlock` (`photo`, `approval`, `draft`) and copy its rules exactly.
4. **Confirm** button "Picked up". It saves items (if changed) with `PUT /items`, then `PUT /intake` (pieces, note, photo keys), then status `PICKED_UP`. Show which step failed, if any, and do not lose the photos. Return to order detail and refresh Today.

## Part B — Delivery ("Mark delivered", from OUT_FOR_DELIVERY)
A bottom sheet or page matching the partner `deliver-sheet.tsx`:
1. **Delivery code** (4 digits from the customer) **or** "Customer has no code" with a required reason (the API's no-code reasons and wording). Show the API's wrong-code count and the **Locked** state after 5 wrong tries, as the partner page does.
2. **Proof photo** (0–3, optional for admin in the API; encourage one) via `/v1/admin/uploads/delivery-photos`, sent as `photoKeys`.
3. **Payment** when money is due: "Collected in cash" or "Paid by UPI" (optional reference, 4–40 letters/digits/-/_) or "Not paid yet". Cash → `collectedCash: true`. UPI → `collectedUpi: {reference}`. Never both.
4. **Dues rules**: if money is still due and nothing was collected, use `POST /deliver-with-dues` with a required reason (copy the web admin `deliver-with-dues.tsx` rules and wording). Otherwise use status `DELIVERED` with the fields above.
5. On success: a short confirmation, then back to detail (now Delivered, no next-step button), and refresh Today.

## Part C — Order detail actions this needs
- The Next up card on Today opens these same flows (not the old sheet).
- Remove the G33 "comes in the next update" sheet and its strings.

## Rules
- English only, every string in `lib/l10n/app_en.arb` (update `app_localizations*.dart` to match).
- Design tokens and widgets only (`lib/design/`). Touch targets ≥ 48 pt; the confirm buttons stay pinned at the bottom above the keyboard.
- Money in paise from the API, shown as ₹ (use `lib/core/format.dart`).
- Never log photos, codes, phone numbers or addresses. Delete local temp photo files after upload.
- No partner, job offers, dispatch or cash-handover features. No AI features.
- Small files: `lib/features/pickup/`, `lib/features/delivery/`, `lib/features/photos/` (shared photo picker + uploader with an injectable picker so tests do not touch the camera).

## Tests (write first; Claude runs them)
- Pickup: the confirm button is blocked with no photo, with pieces 0, and while waiting for price approval (one test each, with the reason text shown). The happy path calls upload → items (only when changed) → intake → status in that order with the right bodies. A failed intake keeps the photos and shows the error.
- Items: a quote shows the new total; a higher total shows the approval message.
- Delivery: a code is sent as `code`; no code needs a reason; Locked hides code entry; cash and UPI bodies are correct and exclusive; an invalid UPI reference is rejected before sending; due money with nothing collected goes to `deliver-with-dues` with a reason; 409 errors show the API message.
- Photo uploader: progress, failure + retry, remove, max count.
- One real-provider test: dev sign-in → order detail (OUT_FOR_DELIVERY, nothing due) → deliver with a code → detail shows Delivered.
- All 72 existing tests keep passing. Update the G33 tests that expected the "next update" sheet.

## Done means
- Code and tests; README updated if run steps change.
- Notes in `docs/gemini-tasks/G34-admin-delivery-steps-notes.md`: what you built, the file list, **the tests expected to fail on the old code**, a parity checklist (each partner step/rule and each web admin action: done / left out and why), anything unsure, and a "Skills used" line.

## Reading package source
Package source is readable (read-only) at `~/.pub-cache/hosted/pub.dev/<package>-<version>/` (image_picker, dio, flutter_riverpod, go_router). Do not run commands; write anything that needs one in the notes for Claude.
