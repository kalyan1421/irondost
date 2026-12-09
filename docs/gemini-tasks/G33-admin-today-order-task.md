# G33 — IronDost Admin app: Today board, order detail, simple next steps (+ audit fixes)

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude runs `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles the first time, and put anything you could not check in the notes file.

**This task is test-first (TDD).** For every item below, write the test before the code, and say in the notes which tests you expect to **fail on the current code** and why. Claude runs them on the old code to confirm they fail, then on yours to confirm they pass.

Read first:
- `docs/2026-12-09-team-app-spec.md` and `docs/2026-12-09-team-app-build-plan.md` (one role, admin; English only; the admin does every step).
- `apps/admin_app/` as it is now: G30 shell (5 tabs, router, design system) and G32 sign-in, `lib/data/api_client.dart` (`adminApiProvider`), `lib/data/api_failure.dart`, `lib/features/realtime/realtime.dart` (`order.updated` events), `test/test_helpers.dart` (`FakeHttpClientAdapter`), `test/providers_wiring_test.dart` (the real-provider test pattern).
- Generated client `lib/data/api/` (**never edit**). Methods you need include the admin dashboard GET, `GET /v1/admin/orders` (filters: `pickupFrom/pickupTo`, `deliveryFrom/deliveryTo`, `status[]`, `excludeCancelled`, `page/pageSize`), `GET /v1/admin/orders/{id}`, `POST /v1/admin/orders/{id}/status` (`ChangeStatusDto`). Find the exact Dart method names in `lib/data/api/clients/openapi_client.dart`.
- **Parity source (web admin):** `apps/admin/src/app/(app)/page.tsx` (Today) and `apps/admin/src/app/(app)/orders/[id]/page.tsx` plus its `_components/` (order detail cards). `apps/admin/src/lib/format.ts` for money, date and phone formatting rules.
- The audit this task fixes: `docs/2026-12-09-admin-app-design-audit.md`.
- Skills index `~/.gemini/skills/INDEX.md`: use the Flutter/Riverpod, testing (test-driven-development) and accessibility skills that fit.

## Already done for you (do not redo)
- `pubspec.yaml` now has `url_launcher: ^6.3.3` (already fetched). iOS `LSApplicationQueriesSchemes` (tel, comgooglemaps) and Android `<queries>` (DIAL tel, VIEW https, VIEW geo) are added.

## Part A — audit fixes (do these first, test first)
1. **Tab bar height.** In light mode about 64 pt of empty white sits above the tab icons. The bar area is about 162 pt, but it should be `IdSize.bottomNav` (64) plus the bottom safe area. Test: pump the shell with `MediaQuery(padding: EdgeInsets.only(bottom: 34))` and assert the height of the bottom navigation area is `IdSize.bottomNav + 34`. Then find and fix the cause in `lib/app/shell.dart` (look at the `DecoratedBox` → `MediaQuery` → `NavigationBar` wrapper and any nested `Scaffold`). Keep the top border.
2. **Offline vs server down.** A refused connection or a 5xx must not say "You are offline". Only a device with no network is offline. Test the `ApiFailure` / sign-in error mapping for `DioExceptionType.connectionError` with a `SocketException` of "Connection refused" → server message (`signInErrorServer`), and for "Network is unreachable" / failed host lookup → offline. Fix the mapping.
3. **Placeholder wording.** Unbuilt pages must not say "admin API" or "follow-up task". Use one string: "This screen is on its way. Use the web admin for now." Test that no visible string on a More sub-page contains "API" or "task".
4. **Sub-page title** sits next to the back arrow (`titleSpacing: 0` on pages with a back button). **Me:** remove the duplicate version footer, add a small status dot to "Live updates" (green connected, amber connecting, grey off; use existing status colours), and hide the "Environment" chip when `AppEnv.isProd` (widget test).

## Part B — Today board (`/today`)
Match the web Today page for an admin who does every job themself:
- **Top: "Next up"**, the next pickup or delivery by slot time, with customer name, area, slot, and the next-step button.
- **Three sections in time order:** *Pickups today* (`pickupFrom/To` = today, statuses before PICKED_UP), *At the workshop* (PICKED_UP, PROCESSING, READY_FOR_DELIVERY), *Deliveries today* (`deliveryFrom/To` = today, READY_FOR_DELIVERY, DELIVERY_ASSIGNED, OUT_FOR_DELIVERY). Each section shows a count. Rows show order number, customer, area, slot and a status chip, and tapping a row opens order detail.
- **Needs attention** strip (from the dashboard endpoint): open issues, waiting for price approval, refunds due, undelivered alerts, each with its count. Tapping one goes to the Orders tab with that filter (the Orders list itself is G35, so for now just pass the filter as a query parameter).
- Pull to refresh. It also refreshes live on `order.updated` (debounced, no full-screen flicker).
- Use the IST day (Asia/Kolkata) for "today", not the device's time zone.
- States: loading skeleton, empty ("Nothing scheduled today"), error with Retry, data.

## Part C — Order detail (`/orders/:id`)
A read view with the same cards as the web, in this order: header (order number, status chip, Express badge, total, paid/due), **customer** (name, phone, **Call** button → `tel:`), **address** (full address, landmark, **Directions** button → Google Maps URL from lat/lng, or from the address text if there is no lat/lng), schedule (pickup and delivery slots), items with prices, care note, intake (pieces, note, photos as thumbnails), payments, delivery code (if present), timeline. Leave out the web partners card (no partners in this app).
- **Next-step button**, pinned at the bottom, label from status:
  - PENDING / PICKUP_ASSIGNED → "Mark picked up": **G34** builds this (photos and items). For now open a bottom sheet saying "Pickup with photos comes in the next update" and send **no** API call.
  - PICKED_UP → "Mark at workshop" (status PROCESSING)
  - PROCESSING → "Mark ready" (READY_FOR_DELIVERY)
  - READY_FOR_DELIVERY / DELIVERY_ASSIGNED → "Mark out for delivery" (OUT_FOR_DELIVERY)
  - OUT_FOR_DELIVERY → "Mark delivered": **G34** (code, proof photo, cash/UPI). Same "next update" sheet for now.
  - DELIVERED / CANCELLED → no button.
- The simple steps (workshop, ready, out for delivery) ask "Mark order #123 out for delivery?" before they call `POST /v1/admin/orders/{id}/status`. They show progress on the button, refresh the order on success, and show the API message on failure (e.g. 409 wrong state).
- Live refresh on `order.updated` for this order id.
- States: loading, not found (404), error with Retry.

## Rules
- English only, all strings in `lib/l10n/app_en.arb` (update `app_localizations*.dart` to match, as in G32).
- Use the design tokens and widgets (`lib/design/`); no new colours or fonts. Money is in paise in the API, so format it as ₹ like the web `format.ts`.
- No partner, job-offer, dispatch or cash-handover features. No AI features.
- Small files: `lib/features/today/`, `lib/features/order_detail/` (repository + providers + widgets). Riverpod providers, testable with `httpClientAdapterProvider` overrides.
- Never log phone numbers, addresses or tokens.

## Tests (write first; Claude runs them)
- Part A tests above (4 or more).
- Today: a repository test (builds the right query: IST dates, statuses), plus widget tests for loading, empty, error+retry and data (sections, counts, Next up), and one that `order.updated` triggers a refetch.
- Order detail: widget tests for each next-step label by status, confirm dialog then status call with the right body, 409 shows the error, Call/Directions build the right URIs (inject a fake launcher), and 404 → not found.
- **One real-provider test** (like `providers_wiring_test.dart`): sign in with the dev token through the real providers, open Today with a fake adapter returning one pickup, tap it, see the detail.
- All existing 42 tests keep passing.

## Done means
- Code and tests, with the README updated if run steps change.
- Notes in `docs/gemini-tasks/G33-admin-today-order-notes.md`: what you built, the file list, **the tests you expect to fail on the old code**, the parity checklist (each web card or button: done / left out and why), anything you are unsure of, and a "Skills used" line.

## Reading package source
Dart package source is readable at `~/.pub-cache/hosted/pub.dev/<package>-<version>/` (read-only), for example url_launcher, dio, flutter_riverpod and go_router. Do not try to run commands; write anything that needs one in the notes for Claude.
