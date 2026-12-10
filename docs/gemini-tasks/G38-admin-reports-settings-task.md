# G38 — IronDost Admin app: Insights, Outside area, Notification log, Settings, Staff, App versions, Audit log

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude runs `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles the first time, and put anything you could not check in the notes file.

**This task is test-first (TDD).** Write each test before its code, and list in the notes the tests that fail on the current code and why.

Read first:
- `docs/2026-12-09-team-app-spec.md`, and the G35–G37 notes in `docs/gemini-tasks/`, **especially each "Claude review" section**. G37 fixes to learn from:
  - A row of two text buttons overflowed on a 402-pt phone. Use `Wrap` (inside a full-width `SizedBox`) for button rows.
  - Keep top-bar actions to **one** short button or icon buttons with a `tooltip`, so long titles fit.
  - Filter chips in a sideways-scrolling row: in tests, `ensureVisible` before tapping.
  - Fake servers in tests must use lists that can be changed (`List.of(...)`).
  - When a router test expects a placeholder screen, update it for each section that now has a real screen.
- Rules carried from G36/G37: only design names that exist in `lib/design/` and helpers in `lib/core/`; only the generated client (`ref.watch(apiProvider).openapi.<method>`); `useTallPhoneView(tester)` for long screens; the app already closes the keyboard on a tap outside (don't add your own).
- **The generated client drops null fields** (`include_if_null: false`). Where the API needs an explicit `null` (Settings: `issueFirstResponseHours`, `freeDeliveryAbovePaise`), send a raw map body the way `features/catalogue/catalogue_repository.dart` does with `_PatchItemDto(<String, Object?>{...})`. Send only the fields that changed.
- `apps/admin_app/lib/` as it is now: `app/router.dart` (`MoreSection`: insights, outsideArea, notificationLog, settings, staff, appVersions, auditLog are placeholders), `app/screens/admin_screens.dart`, `features/customers`, `features/promotions`, `features/referrals` (list, filter and paging patterns to copy), `core/storefront_input.dart` (₹↔paise helpers, reuse them), `core/`, `design/`.
- **Parity source (web admin)**. Every control on these screens is in scope **except anything about delivery partners or dispatch** (see Rules):
  - `apps/admin/src/app/(app)/insights/page.tsx` + `_components/sections.tsx`, `lapsed.tsx`, `range.tsx`: `GET /v1/admin/insights` with date range presets; every section the web shows (orders, revenue, funnel, on-time, ratings, localities, customers); lapsed customers list (`GET /v1/admin/insights/lapsed`) with paging and tap → customer. **Leave out partner leaderboards / per-partner rows.**
  - `apps/admin/src/app/(app)/outside-area/page.tsx` + `_components/request-row.tsx`: `GET /v1/admin/area-interest` grouped as the web does; "Mark as told" (`POST /area-interest/{id}/told`) with a confirm.
  - `apps/admin/src/app/(app)/notification-deliveries/page.tsx` (More → Notification log): list with filters and paging (`GET /v1/admin/notification-deliveries`); Retry and Mark handled with a confirm.
  - `apps/admin/src/app/(app)/settings/page.tsx` + `_components/settings-form.tsx`, `order-emails-card.tsx`, `check-address-card.tsx`: business settings (minimum order, travel charge, free-travel threshold, turnaround, booking cut-off, advance days, price-approval expiry, issue first-response target, order emails), and the "check an address" tool (`POST /v1/admin/settings/check-address`). Only `SUPER_ADMIN` can edit (the web uses `canEdit={isSuperAdmin}`); `ADMIN` sees read-only values. Money in ₹ ↔ paise. Save sends **only changed fields**, with a confirm that lists what changes.
  - `apps/admin/src/app/(app)/staff/page.tsx` + `_components/staff-dialog.tsx`: list, add (phone, name, role ADMIN/SUPER_ADMIN), edit name/role/active; you cannot change your own role or switch yourself off (`isSelf` locks). Only `SUPER_ADMIN` adds or edits.
  - `apps/admin/src/app/(app)/app-versions/page.tsx`: `GET /v1/app-versions` and `PUT` (`appVersionsControllerGet` / `appVersionsControllerUpsert`): per app and platform, minimum and latest version, with a strong confirm, because a wrong minimum version forces every customer to update.
  - `apps/admin/src/app/(app)/audit/page.tsx`: audit log list with filters and paging (`GET /v1/admin/audit`); tap an entry to see its details.
- Generated client `lib/data/api/` (**never edit**).
- Skills index `~/.gemini/skills/INDEX.md`: Flutter/Riverpod, testing, accessibility, forms.

## Rules
- **No partner or dispatch features.** Do **not** build the web's `dispatch-card.tsx`. Do not show or send any dispatch/driver field from `UpdateSettingsDto` (`dispatch*`, `offerTimeoutSeconds`, `driver*`, `singlePartnerId`, `dispatchMode`). Never send `dispatchMode`. Leave out partner rows in Insights.
- English only, every string in `lib/l10n/app_en.arb`. Design tokens and widgets only. Touch targets ≥ 48 pt.
- Every change has a confirm, shows the API error on failure, and refreshes after. App versions and settings need a strong confirm.
- Never log phone numbers, names, addresses or settings values. No AI features.
- Small files: `lib/features/insights/`, `lib/features/outside_area/`, `lib/features/notification_log/`, `lib/features/settings/`, `lib/features/staff/`, `lib/features/app_versions/`, `lib/features/audit/`.

## Tests (write first)
- Insights: range preset changes the query; sections render from a sample; lapsed paging; no partner text.
- Outside area: list grouped; "Mark as told" needs a confirm and posts.
- Notification log: filter query; retry and handled post after a confirm.
- Settings: SUPER_ADMIN edits ₹ fields (₹25.50 → 2550) and the PATCH body holds **only** the changed keys; clearing the free-travel threshold sends `"freeDeliveryAbovePaise": null`; no dispatch keys ever sent; ADMIN sees read-only; check-address posts and shows the result.
- Staff: add sends phone/name/role; you cannot change your own role or switch yourself off; ADMIN cannot add.
- App versions: edit needs the strong confirm and PUTs the right body.
- Audit: filter and paging queries; detail opens.
- One real-provider test: dev sign-in → More → Settings → change minimum order → saved.
- All existing tests keep passing, and `router_test` expects the new screens.

## Done means
Code and tests, plus notes in `docs/gemini-tasks/G38-admin-reports-settings-notes.md`: what you built, the file list, the tests expected to fail on the old code, a parity checklist (each web control: done / left out and why), anything unsure, and a "Skills used" line.
