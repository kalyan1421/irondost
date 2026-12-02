# G8 notes: new-order emails through Resend

Branch `gemini/order-emails`. Built by Claude in the worktree (the migration, the contract and the clients were generated with the normal tools, not by hand). Ships with the API and admin deploy; no app release.

## What it does

When a customer (or staff) places an order, the API queues an `order-email` job. The job loads the order with its customer and items, renders a plain one-column email (HTML with inline styles, plus a text version) and sends it to every recipient set in admin with one `POST https://api.resend.com/emails` (plain `fetch`, no SDK). A non-2xx answer or no answer throws, so pg-boss retries the job (3 runs at most). The job id is the order id, and the request carries an `Idempotency-Key` of `order-email/<orderId>`, so one order never sends twice.

Nothing is sent when `RESEND_API_KEY` or `ORDER_EMAIL_FROM` is empty, when the setting is off, or when there are no recipients. The API logs once at startup when the key or sender is missing. Logs carry the order number and the HTTP status only, never the key or the body.

The email has: order number, placed at (IST), payment (Online or Cash), total, Express when set; customer name and phone; pickup address (house, building, street, landmark, area, pincode), pickup slot and delivery slot; items (service, name, quantity, line total); the pickup note and care note when given; an "Open in admin" button when `ADMIN_APP_URL` is set. Everything a customer typed is HTML-escaped.

## Files

API (`apps/api`)
- `prisma/schema.prisma`: three `BusinessSettings` fields.
- `prisma/migrations/20261204090000_order_emails/migration.sql`: the columns plus CHECKs (at most 10 recipients, subject 1–120 characters). Named after `20261203090000_partner_app` so it sorts last.
- `src/order-emails/order-email.render.ts`: subject placeholders, HTML and text.
- `src/order-emails/order-emails.service.ts`: `OrderCreated` listener, the `order-email` job and the Resend call.
- `src/order-emails/order-emails.module.ts`, registered in `src/app.module.ts`.
- `src/order-emails/order-emails.spec.ts`: unit tests with a stubbed `fetch`.
- `src/admin/admin.dto.ts`, `src/admin/admin.controller.ts`: the settings fields, their validation and the read-only `orderEmailConfigured`.
- `src/config/env.ts` (+ `env.spec.ts`), `.env.example`: the env vars.
- `src/jobs/job-scheduler.ts`, `src/jobs/pg-boss.scheduler.ts`: optional `retryLimit` per job (default stays 3).
- `test/app.e2e-spec.ts`: settings validation and "no job without a key".

Admin (`apps/admin`)
- `src/app/(app)/settings/_components/order-emails-card.tsx` (+ `.test.tsx`), shown on the Settings page under the business settings form.
- `src/test/fixtures.ts`: the new settings fields.

Contract: `packages/contracts/openapi.json`, `apps/admin/src/lib/api/schema.d.ts`, `apps/partner/src/lib/api/schema.d.ts`. The customer app's client did not change (admin-only schemas).

Deploy: `render.yaml` (the three env vars on the API service).

## Settings (BusinessSettings, row id 1)

| Field | Column | Default | Rules |
| --- | --- | --- | --- |
| `orderEmailEnabled` | `order_email_enabled` | `false` | boolean |
| `orderEmailRecipients` | `order_email_recipients` | `[]` | up to 10 valid emails; saved trimmed, lower-cased, no duplicates |
| `orderEmailSubject` | `order_email_subject` | `New order {orderNumber} · {total}` | 1–120 characters; `{orderNumber}` `{total}` `{customerName}` `{area}` `{pickupSlot}`; unknown placeholders stay as typed |

`GET/PATCH /v1/admin/settings` also return `orderEmailConfigured` (read-only): true when the server has both the key and the sender. A bad address or more than 10 gives a 400 with a clear message.

## Env vars (API)

| Name | Required | Notes |
| --- | --- | --- |
| `RESEND_API_KEY` | for emails | Resend API key (sending access). Secret: Render `sync: false`. |
| `ORDER_EMAIL_FROM` | for emails | e.g. `IronDost Orders <orders@your-verified-domain>`. Render `sync: false`. |
| `ADMIN_APP_URL` | no | Admin console address for the "Open in admin" link. Set in `render.yaml`. |

## What the owner must set up

1. Resend: add and verify the sending domain (Resend → Domains: add the DNS records it shows, wait for Verified).
2. Resend → API Keys: create a key with sending access.
3. Render → irondost-api → Environment: set `RESEND_API_KEY` and `ORDER_EMAIL_FROM` (a sender on the verified domain), then redeploy. Check `ADMIN_APP_URL` is the admin address you use.
4. Admin → Settings → Order emails: add the recipients (one per line), adjust the subject if wanted, switch it on, Save. The yellow note disappears once the server has the key and sender.
5. Place a test order and check every recipient got one email.

## Checks run

API typecheck, lint, unit tests (418 → 436), e2e (225 → 226), OpenAPI regenerated; admin typecheck, lint, tests (61 → 69), build; partner typecheck and build. Customer client regenerated: no change.
