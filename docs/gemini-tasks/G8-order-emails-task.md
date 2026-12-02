# Task G8: email the team for every new order, with Resend (`apps/api`, `apps/admin`)

Branch `gemini/order-emails`, worktree `Code/irondost-g8`. Coder: Gemini. Reviewer: Claude. Ships in 2.4 (API and admin deploy from `main`; no app release needed).

Why: the owner wants an email to the team as soon as a customer places an order, sent with Resend (https://resend.com). Admin sets who gets it, the subject, and whether it is on. The repository is **public**: never put an email address, API key or sender address in code, tests (use `example.com` addresses), seeds or migrations.

**Work directly:** read the files yourself and make every edit in this run. Do not hand the work to a sub-agent and do not stop after planning; the task is only done when the files below are changed.

## What already exists (read these first)
- Events: `apps/api/src/events.ts` (`Events.OrderCreated = 'order.created'`, payload `OrderRef`). Listeners use `@OnEvent(..., { async: true, suppressErrors: true })`; see `apps/api/src/notifications/notifications.listener.ts`.
- Background jobs: `apps/api/src/jobs/` (`JobScheduler` port, pg-boss in production). Use a job so a slow or failing email never delays placing the order, and so failures retry.
- Settings: Prisma model `BusinessSettings` (`apps/api/prisma/schema.prisma` ~line 700, single row `id = 1`), served to admin through the settings endpoints; admin form in `apps/admin/src/app/(app)/settings/_components/settings-form.tsx` (look at how another settings card such as `dispatch-card.tsx` reads and saves).
- Config: `apps/api/src/config/env.ts` (zod-validated env) and `apps/api/.env.example`.
- Admin order page URL shape: look for how the admin app links to an order (`/orders/<id>`); the admin base URL may already be in env (`ADMIN_URL` or the CORS list). If not, add `ADMIN_APP_URL` (optional).

## Rules (read carefully)
- Edit files ONLY inside this worktree: `apps/api/`, `apps/admin/`, and your notes file in `docs/gemini-tasks/`. You cannot run shell commands. Claude runs `prisma migrate dev`, regenerates `packages/contracts/openapi.json` and the typed clients, and runs the tests.
- **No new packages.** Call Resend's HTTP API with `fetch`: `POST https://api.resend.com/emails`, header `Authorization: Bearer <RESEND_API_KEY>`, JSON `{ from, to: string[], subject, html, text }`. Treat any non-2xx as a failure (throw so the job retries; at most 3 attempts).
- Write one Prisma migration by hand under `apps/api/prisma/migrations/<timestamp>_order_emails/migration.sql` following the existing migrations' style, and update `schema.prisma` to match.
- Never log the API key or the full email body. Log the order number and the HTTP status only.
- Brand name is "IronDost" only.

## Changes required

### 1. Settings (API)
Add to `BusinessSettings`:
- `orderEmailEnabled Boolean @default(false) @map("order_email_enabled")`
- `orderEmailRecipients String[] @default([]) @map("order_email_recipients")`: up to 10, each a valid email, lower-cased, no duplicates.
- `orderEmailSubject String @default("New order {orderNumber} · {total}") @map("order_email_subject")`: up to 120 characters. Placeholders `{orderNumber}`, `{total}`, `{customerName}`, `{area}`, `{pickupSlot}`. Unknown placeholders stay as typed.
Expose them in the admin settings read and update endpoints with validation (400 with a clear message on a bad address or too many).

### 2. Env (API)
`RESEND_API_KEY` (optional) and `ORDER_EMAIL_FROM` (optional, e.g. `IronDost Orders <orders@your-domain>`). Add both to `env.ts` and `.env.example` with empty values and a comment: the sender domain must be verified in Resend. If either is missing, or the setting is off, or there are no recipients, the listener does nothing (log once at startup if the key is missing).

### 3. Sending (API, new `apps/api/src/order-emails/` module)
- Listener on `Events.OrderCreated` → schedules job `order-email` with `{ orderId }`.
- The job loads the order with customer, address, items and slot, renders the email and sends it. Skip without error if the order no longer exists.
- Email content, plain and simple (inline styles only, one column):
  - Order number, placed at (IST), payment method (online or cash), total, and Express if set.
  - Customer name and phone.
  - Pickup address (house, street, area, pincode) and pickup slot; delivery slot.
  - Items: service, name, quantity, line total.
  - Customer's pickup note / care note if any.
  - A button "Open in admin" linking to the order in admin (when the admin URL is known).
  - A plain-text version with the same facts.
- Unit tests with a stubbed `fetch`: sends to all recipients with the rendered subject; skipped when off, when no recipients or when no key; non-2xx throws (so the job retries); the HTML escapes customer-entered text (name, notes, address) so `<script>` in a name shows as text.

### 4. Admin
A new settings card "Order emails" on the Settings page: on/off switch, recipients (one per line, or chips with add/remove), subject with the placeholder list shown under it, Save. Show the API's validation message on error. If the API reports the Resend key or sender is not configured (add a read-only `orderEmailConfigured: boolean` to the settings response), show a note: "Emails won't send until the Resend key and sender are set on the server." Component test in the style of `dispatch-card.test.tsx`.

### 5. Notes
`docs/gemini-tasks/G8-order-emails-notes.md`: files changed, the migration, the env vars, and what Claude must set up (Resend domain, key on Render, recipients in admin).

## Done when
API typecheck, lint, unit and e2e tests pass; admin typecheck, lint, tests and build pass; and with a key, a sender and recipients set, placing an order sends one email to every recipient.
