# G35 — IronDost Admin app: Orders list, order actions, New order

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude runs `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles the first time, and put anything you could not check in the notes file.

**This task is test-first (TDD).** Write each test before its code, and list in the notes the tests that fail on the current code and why.

Read first:
- `docs/2026-12-09-team-app-spec.md`, and the G33 and G34 notes in `docs/gemini-tasks/` (what exists, and the review fixes Claude made: follow the same patterns, so you don't repeat them).
- `apps/admin_app/lib/` as it is now: `features/today`, `features/order_detail`, `features/pickup`, `features/delivery`, `core/format.dart`, `core/order_status_ui.dart`, `design/`.
- **Parity source (web admin):**
  - `apps/admin/src/app/(app)/orders/page.tsx`: tabs (`ORDER_TABS` in `apps/admin/src/lib/order-status.ts`), search, status filter, Refund due, Price approval pending, Late orders (pickup / return overdue), pickup and delivery date filters, Express, paging. The Today "Needs attention" tiles already link to `/orders?<filter>=1` (see `lib/features/today`). Make every one of those links land on the right filter.
  - `apps/admin/src/app/(app)/orders/[id]/_components/order-actions.tsx` (status changes, cancel with reason and keep travel charge), `refunds.tsx` (refund with note, refund-due banner), `deliver-with-dues.tsx` (already used by G34: reuse it), dues waive (`POST /orders/{id}/dues/waive`), `payments-card.tsx` (record cash, record UPI `POST /payments/upi`).
  - `apps/admin/src/app/(app)/orders/new/page.tsx`: phone orders. Find or create the customer, pick an address or add one, choose items, quote (`POST /orders/quote/{customerId}`), pick slots, the dues rule (409 `DUES_OUTSTANDING` unless the override is set with a reason), then place it (`POST /v1/admin/orders`).
- Generated client `lib/data/api/` (**never edit**). Request bodies leave out nulls already.
- Skills index `~/.gemini/skills/INDEX.md`: Flutter/Riverpod, testing, accessibility, forms.

## Build
1. **Orders tab** (`/orders`): tabs as on the web, a search field (order number, name, phone; debounced), filter chips, an infinite list (paging), pull to refresh, and live refresh on `order.updated`. Rows show order number, Express, customer, area, the relevant date and slot, status chip, and due amount if any. Tapping a row opens order detail. Query parameters from Today open the matching filter.
2. **Order actions** on order detail, in a "More actions" menu (the next-step button stays the main action): cancel (reason; keep travel charge when the API allows), refund (amount up to refundable, note the customer sees), record cash, record UPI, waive dues (reason), set any allowed status (from `allowedNextStatuses`), each with a confirm, the API error shown on failure, and a refresh after.
3. **New order tab** (`/new-order`): a short stepper (Customer → Address → Items → Slots → Review). Search customers by phone or name, or add a new customer (name + phone). Show the quote total with travel and express charges, the dues warning and override, and "Place order". On success open the new order's detail.
4. Replace the "on its way" placeholders for Orders and New order.

## Rules
- English only, every string in `lib/l10n/app_en.arb`. Design tokens and widgets only. Touch targets ≥ 48 pt.
- Money in paise from the API, shown as ₹. Phone input in +91 format with validation, like the customer app.
- Never log phone numbers, names or addresses. No partner, dispatch or cash-handover features (leave out the web's assign/unassign driver actions). No AI features.
- Small files: `lib/features/orders/`, `lib/features/order_actions/`, `lib/features/new_order/`.

## Tests (write first)
- Orders: the repository builds the right query for each tab and filter (including each Today link); search is debounced; paging loads the next page; empty, error+retry and data states.
- Actions: each action sends the right body and refreshes; cancel needs a reason; refund cannot exceed refundable; a 409 shows the API message; only allowed statuses are offered.
- New order: each step's validation; the quote is shown; `DUES_OUTSTANDING` shows the override with a required reason; place order sends the right body and opens detail.
- One real-provider test: dev sign-in → Orders → search → open → cancel with a reason.
- All existing tests keep passing.

## Done means
Code and tests, plus notes in `docs/gemini-tasks/G35-admin-orders-notes.md`: what you built, the file list, the tests expected to fail on the old code, a parity checklist (each web control: done / left out and why), anything unsure, and a "Skills used" line.
