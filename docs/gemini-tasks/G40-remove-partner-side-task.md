# G40 — Remove the partner side (keep the data)

Read `$HOME/.gemini/skills/INDEX.md` first and follow the "always", NestJS and Next.js skills. Name the skills you used in the notes file.

You cannot run shell commands. Claude runs typecheck, lint, tests and the contract/client regeneration after you finish.
Work only inside this worktree. No AI features. Do not change `apps/api/prisma/schema.prisma` and add no migration:
the drivers, offers, cash handovers and dispatch settings stay in the database as history.

## Why

IronDost now runs on one role, admin. The IronDost Admin phone app (`apps/admin_app`) does every pickup and delivery
step itself. Delivery partners, job offers, dispatch and cash handovers are no longer used, so their code goes.

## Already done by Claude (deleted, do not recreate)

- `apps/partner/` (the partner web app, Firebase site irondost-partner / partner.irondost.in)
- Web admin: `apps/admin/src/app/(app)/drivers/`, `apps/admin/src/app/(app)/cash-handovers/`,
  `settings/_components/dispatch-card.tsx` (+ test), `orders/[id]/_components/partners-card.tsx` (+ test)
- API: `apps/api/src/drivers/`, `apps/api/src/dispatch/`, `apps/api/src/cash/`

## What you do

### API (`apps/api`)

1. `src/app.module.ts`: drop the removed modules / controllers / providers.
2. `src/notifications/notifications.listener.ts`: remove the handlers that only served partners —
   `CashHandoverDecided`, `OffersCreated`, `DispatchFailed` — and the `handoverDecidedCopy` import. Keep every
   customer and admin notification. If a helper or template becomes unused, remove it (and its spec cases).
3. `src/events.ts`: remove events nobody emits or listens to any more (`OffersCreated`, `DispatchFailed`,
   `CashHandoverDecided`, and any other partner-only ones you find). Search the whole `src` before removing each.
4. `src/auth/auth.service.ts`: the `PARTNER` client app allows no role any more, so every partner sign-in gets
   `WRONG_APP`. Keep the `ClientApp.PARTNER` enum value (old installs may still send it). Update
   `auth.service.spec.ts`: a DRIVER user signing in to `PARTNER` gets `WRONG_APP`.
5. `src/config/env.ts`: remove `PARTNER_APP_ORIGINS`, `PARTNER_APP_DEV_ORIGIN` and the code that adds them to CORS;
   CORS is `CORS_ORIGINS` only. Update `env.spec.ts`.
6. Admin settings (`src/admin/*`): stop accepting the dispatch fields on update (`dispatchMode`, `singlePartnerId`,
   `dispatchLeadMinutes`, `dispatchBatchSize`, `offerTimeoutSeconds`, `dispatchRetryMinutes`, `driverMaxActiveLegs`
   and any other partner/driver-only field) and stop returning them, and remove the SINGLE_PARTNER checks in
   `admin.controller.ts`. Keep the database columns. In `admin.service.ts` remove what only served partners
   (active-partner lookup, `dispatchFailedAt` counts) — read each use first; keep anything the admin app still shows.
7. Orders: remove the `driverId` filter from the admin order list if it only served the web admin's partner
   filter. Do not remove `DispatchLeg` or assignment columns from responses the admin app reads — check
   `apps/admin_app/lib` for every field before removing it from a DTO. When unsure, keep it and say so in the notes.
8. Any other API code that only served partners (driver devices for push, driver rooms in `src/realtime`,
   cash caps, route ordering): remove it. Keep `src/jobs/` — orders, dues, campaigns, issues and emails use it.
9. `test/app.e2e-spec.ts`: remove partner/driver/cash/dispatch flows. Add, **first** (they must fail before your
   change and pass after):
   - `GET /v1/driver/tasks` → 404
   - `GET /v1/admin/drivers` → 404
   - `GET /v1/admin/cash-handovers` → 404
   - `PATCH /v1/admin/settings` with `{ "dispatchMode": "AUTO" }` → 400 (unknown property; the API uses
     `forbidNonWhitelisted` — check `app.setup.ts`; if it does not, test that the field is ignored instead)
   - A DRIVER user starting a `PARTNER` session → `WRONG_APP`

### Web admin (`apps/admin`)

1. `components/app-sidebar.tsx`: remove Delivery partners, Cash handovers (and Dispatch if listed).
2. `app/(app)/page.tsx` (dashboard) and `components/dues-dialogs.tsx`: remove links/cards for cash handovers,
   partners, offers or dispatch failures.
3. `app/(app)/settings/page.tsx`: remove the dispatch card.
4. `app/(app)/orders/[id]/page.tsx`: remove `PartnersCard`.
5. `app/(app)/orders/page.tsx`: remove the Partner filter, the drivers query and the "Needs a partner" chip.
6. `orders/[id]/_components/intake-card.tsx`: copy says "the partner counted" → "counted at the door".
7. Any other "partner" / "driver" wording in admin screens that describes the retired flow: reword for staff
   ("staff", "the team"), or remove. `lib/api/schema.d.ts` is generated — Claude regenerates it.
8. `lib/api/client.test.ts`: drop driver/cash cases.

### Repo

1. `.github/workflows/ci.yml`: remove the `partner` path filter, the `partner` job and `deploy-partner`, and the
   comment lines about them. Keep every other job.
2. `.github/workflows/uptime.yml`: remove the partner site check.
3. `render.yaml`: remove `https://partner.irondost.in,https://irondost-partner.web.app` from `CORS_ORIGINS` and the
   comment about the partner app.
4. `apps/api/.env.example`: remove partner lines.
5. `README.md`, `docs/ci-cd.md`, `docs/api-deploy-render.md`: remove the partner app; say pickups and deliveries are
   done in the IronDost Admin app. Leave dated history docs (plans, task notes, archive) as they are.

## Notes file

Write `docs/gemini-tasks/G40-remove-partner-side-notes.md`: what you removed, what you kept and why (each field
kept because the admin app reads it), skills used, anything unsure.
