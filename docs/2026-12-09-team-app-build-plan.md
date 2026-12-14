# IronDost Admin app — build plan v2 (Gemini codes; Claude plans, reviews, tests, rates)

Date: 9 Dec 2026 · Spec: `docs/2026-12-09-team-app-spec.md` · One role (admin), no partner routes, no job offers.

## How every task runs

| Step | Who | What |
|---|---|---|
| 1. Plan | Claude | Brief `docs/gemini-tasks/G<n>-<name>-task.md`: goal, files, parity checklist from the web screen, tests to write, done-when |
| 2. Code | Gemini (`agy`, gemini-4-carbon-high, your Gemini login on this Mac) | `scripts/gemini-task.sh ../irondost-g<n> docs/gemini-tasks/G<n>-…-task.md` — own worktree + `gemini/<name>` branch; uses Claude's skills (INDEX.md) |
| 3. Test | Claude | `flutter analyze`, `flutter test` (unit, widget, golden); API: lint, unit, e2e; integration test on iOS Simulator + Android emulator |
| 4. Review | Claude | Full diff: correctness, security (staff-only), parity with web, real tests. Fix notes `G<n>-…-notes.md` → Gemini fixes → repeat |
| 5. Feature check | Claude | Runs the app, taps every screen and step in the task, screenshots in the PR |
| 6. Rate | Claude | `gemini-dashboard/ratings.json`: brief / correct / tests (1–5), review rounds — shows at localhost:8777 |
| 7. Merge | Claude opens the PR; owner approves the merge |

No Gemini key in the repo, CI or Render. If Gemini's quota runs out, tasks wait in order (or the owner says "Claude builds").

## Tasks

| Task | Week | What | Size | Needs |
|---|---|---|---|---|
| G30 | 1 | Scaffold `apps/admin_app`: flavours, bundle IDs, Firebase iOS + Android apps, shared design tokens, English only, CI job | M | — |
| G31 | 1 | **API:** admin does every delivery step without assigning; admin pickup + proof photos; admin UPI at the door; admin push tokens; `ClientApp.ADMIN_APP` + version check; contract + e2e tests | M | — (parallel with G30) |
| G32 | 1 | Sign-in (OTP, staff only), shell (Today · Orders · New · More · Me), API client, Socket.IO, push, Crashlytics, update prompt | M | G30, G31 |
| G33 | 2 | **Today board** + **Order detail** with Call, Directions, next-step button | M | G32 |
| G34 | 2 | **Delivery steps**: pickup (photos, items edit), at workshop, out for delivery, delivered (code/reason, proof photo, cash/UPI, dues rules) | L | G33 |
| G35 | 3 | Orders list, filters, search; order actions (status, cancel, refund, waive dues, deliver with dues); **New order** | L | G33 |
| G36 | 3 | Payments (+ mix, UPI confirm/reject), dues, issues (list, detail, reply, resolve), customers (+ detail, addresses) | M | G32 |
| G37 | 4 | Catalogue (categories, items, prices, images), promotions, banners, campaigns, referrals | L | G32 |
| G38 | 4 | Insights, outside-area, notification log, settings, staff, app versions, audit log | M | G32 |
| G39 | 5 | Full-flow integration tests on both platforms, golden tests, store assets, public App Store + Play release (TestFlight + internal track first) | M | all |
| G40 | 5 | **Remove partner side**: delete `apps/partner` and its Firebase hosting site (partner.irondost.in), remove Delivery partners / Cash handovers / Dispatch screens from the web admin, retire DRIVER-only API endpoints and offers (keep data), CI and docs cleanup | M | G34 live |

Order with one Gemini account: G30 + G31 → G32 → G33 → G34 → G35 → G36 → G37 → G38 → G39 → G40.

## Parity checklists

Each brief lists every button and field of the matching web screen in `apps/admin/src/app/(app)/<screen>`. G34 also
lists every step of the partner flow in `apps/partner/src/app/(app)/order` (the rules move to the admin, the partner
UI does not). Review ticks each one; a missing item is a review fix, not "later".
