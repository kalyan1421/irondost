# G36 — IronDost Admin app: Payments, Dues, Issues, Customers

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude runs `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles the first time, and put anything you could not check in the notes file.

**This task is test-first (TDD).** Write each test before its code, and list in the notes the tests that fail on the current code and why.

Read first:
- `docs/2026-12-09-team-app-spec.md`, and the G33, G34 and G35 notes in `docs/gemini-tasks/`, **especially each "Claude review" section**. It lists the mistakes Claude had to fix, so don't repeat them:
  - **Use only design names that exist.** Open `lib/design/` and use the real names, e.g. `IdTextStyles` not `IdTextTheme`, `IdRadius.full` not `IdRadius.pill`, and check `core/format.dart` for the real date helpers. A name you guess breaks the build.
  - **Use only the generated client** (`ref.watch(apiProvider).openapi.<method>`), never raw `Dio`. If an endpoint you need is missing from `lib/data/api/`, write that in the notes. Don't work around it.
  - Every reason or note the UI asks for must reach the API. If the API has no field for it, don't ask for it in the UI; write it in the notes.
  - Use `ListView` with `children` (not lazy builders) for short forms, so tests can find every field.
- `apps/admin_app/lib/` as it is now: `app/router.dart` (`MoreSection`: customers, payments, dues and issues are placeholders today), `app/screens/admin_screens.dart` (`MoreSectionScreen`), `features/orders` (list, filters, paging: reuse its patterns), `features/order_detail` (payments card), `features/order_actions`, `core/`, `design/`.
- **Parity source (web admin)**. Every control on these screens is in scope:
  - `apps/admin/src/app/(app)/payments/page.tsx` + `_components/ledger-entries.tsx`: the ledger (`GET /v1/admin/ledger`) with date range, method/provider filter, search and paging, plus the totals. Leave out CSV export (`/ledger/export`) on mobile and say so in the notes.
  - `apps/admin/src/app/(app)/payments/mix/page.tsx`: payment-method mix (`GET /v1/admin/payments/mix`) for a date range.
  - **UPI to shop confirm/reject:** `apps/admin/src/components/dues-dialogs.tsx` (`useConfirmUpi`, `RejectUpiDialog`) and `orders/[id]/_components/payments-card.tsx`. Each payment row on order detail shows provider, reference and amount. A pending `UPI_SHOP` payment shows "Waiting for you to confirm" with **Confirm** (`POST /v1/admin/payments/{id}/confirm-upi`) and **Reject** with a reason (`POST /v1/admin/payments/{id}/reject-upi`). A rejected one is struck through with its reason. Use `GET /v1/admin/orders/{id}/payments`.
  - `apps/admin/src/app/(app)/dues/page.tsx` + `_components/dues-table.tsx`: summary (`GET /v1/admin/dues/summary`) and the customer list with amounts due (`GET /v1/admin/dues`). Tapping a row opens the customer. Waiving dues per order already exists (G35); link to the order.
  - `apps/admin/src/app/(app)/issues/page.tsx` and `issues/[id]/page.tsx`: list with status filter and paging; detail with the thread, reply (`POST /v1/admin/issues/{id}/messages`) and status change / resolve (`PATCH /v1/admin/issues/{id}`), with a link to the order.
  - `apps/admin/src/app/(app)/customers/page.tsx`, `customers/[id]/page.tsx`, `_components/add-customer-dialog.tsx`, `address-dialog.tsx`, `queries.ts`: search list with paging; add customer (reuse G35's add-customer dialog: move it to a shared place rather than copy it); detail with profile edit (`PATCH`), suspend/unsuspend if the web has it, delete only if the web has it (with a strong confirm), addresses (add, edit, delete), their orders (link into the Orders list or order detail), and dues.
- Generated client `lib/data/api/` (**never edit**).
- Skills index `~/.gemini/skills/INDEX.md`: Flutter/Riverpod, testing, accessibility, forms.

## Build
1. Replace the four placeholder More sections (customers, payments, dues, issues) with real screens: list → detail routes under `/more/<slug>/...`.
2. Payments: ledger list + filters + totals, and a "Payment mix" screen.
3. The UPI confirm/reject rows on order detail's payments card.
4. Dues: summary + list.
5. Issues: list + detail thread + reply + status change. Refresh live on a realtime issue event if `features/realtime` has one, otherwise pull to refresh.
6. Customers: list, add, detail, edit, addresses, orders, dues.

## Rules
- English only, every string in `lib/l10n/app_en.arb`. Design tokens and widgets only. Touch targets ≥ 48 pt.
- Money in paise from the API, shown as ₹. Phone input in +91 format with validation.
- Never log phone numbers, names, addresses or issue text. No partner, dispatch or cash-handover features. No AI features.
- Small files: `lib/features/payments/`, `lib/features/dues/`, `lib/features/issues/`, `lib/features/customers/`.
- Every action: a confirm where it changes money or deletes something, the API error message on failure, and a refresh after.

## Tests (write first)
- Payments: the ledger query for each filter; totals shown; paging; empty, error+retry and data states. Mix screen shows each method.
- UPI: a pending UPI_SHOP row shows Confirm and Reject; Confirm posts and refreshes; Reject needs a reason and sends it; a rejected row shows its reason; other payments show no buttons.
- Dues: summary and rows; tap opens the customer.
- Issues: status filter query; reply sends the text and refreshes; an empty reply is blocked; status change sends the right body.
- Customers: search is debounced; add customer validates +91 phone; edit sends only changed fields; address add/edit/delete send the right bodies; delete needs a confirm.
- One real-provider test (like `orders_real_provider_flow_test.dart`): dev sign-in → More → Issues → open → reply.
- All existing tests keep passing.

## Done means
Code and tests, plus notes in `docs/gemini-tasks/G36-admin-money-people-notes.md`: what you built, the file list, the tests expected to fail on the old code, a parity checklist (each web control: done / left out and why), anything unsure, and a "Skills used" line.
