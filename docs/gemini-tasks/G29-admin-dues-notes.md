# G29 notes: admin app, dues, UPI confirmation, cash held, payment mix

Branch `feat/pad-g29` (worktree `irondost-g29`), based on `feat/pad-api-g28`. Written by Claude (Gemini's quota was out on 6 Dec 2026). Only `apps/admin` and this file changed. Uses the G28 endpoints only.

## What was built

- **Dues** (`/dues`, nav item "Dues", ADMIN and SUPER_ADMIN like the other operations pages). Summary tiles from `/v1/admin/dues/summary`; filters in the address bar (customer search, overdue at least N days, include waived); table with order link, customer name and phone, due, delivered date, days overdue, reminders 24 h / 72 h, badges for pending UPI and waived. Row actions: Record cash, Waive (reason 3 to 300), Confirm UPI, Reject UPI (reason).
- **Order page**: `DuesBanner` (due after delivery with Record cash and Waive dues, or the waiver date and reason); payments card shows the due-state badge, the waiver, and UPI_SHOP rows (reference, waiting / rejected badge, rejected reason, Confirm UPI and Reject UPI on CREATED ones); `Deliver with dues` button for OUT_FOR_DELIVERY orders with money due (reason, delivery code or no-code reason).
- **Partners**: `Cash held` column (table) and line (phone cards) with an Over cap badge. **Cash handovers**: Cash / UPI transfer badge on each handover; a disputed one now says "₹X short / over" with "Partner claimed ₹A, counted ₹B"; the receive dialog says to check the shop account for a UPI handover. **Settings**: new card "Cash held by partners" with `cashSoftCapPaise` (₹, 0 = off), super admin only like the rest of the form.
- **Payment mix** (`/payments/mix`, linked from the Payments and Dues headers): date range, five buckets with counts and ₹, bars to scale, money received total, average days to collect.
- Ledger: `UPI_SHOP` label ("UPI to the shop QR"), also in the Payments method filter.

## Shared pieces

- `src/components/dues-dialogs.tsx`: `WaiveDialog`, `RejectUpiDialog`, `useConfirmUpi`, `DUES_INVALIDATE(orderId)` (order, orders, dashboard, ledger, dues, cash-handovers, drivers).
- `src/components/record-cash-dialog.tsx`: the cash dialog moved out of the payments card so the Dues page and order page share it (same texts, now takes `orderId`, `orderNumber`, `duePaise`).
- `src/test/api.ts`: `SentRequest` gained `query` (additive) so tests can check filters.
- Fixtures fixed (`dueState`, `cashHeldPaise`, `overCap`, `cashSoftCapPaise`, handover `method`); `makeDue` added.

## Deviations and things to check

1. The payment mix page reuses the Insights `DateRange`, so it allows at most 180 days (the API allows 366).
2. The Dues table is a scrolling table on every screen size (no separate phone cards).
3. "Record cash" is hidden on a waived order (the API would likely refuse); the ordinary Mark delivered with money due is unchanged, as G28 note 2 says.
4. Confirm UPI has no confirmation dialog: it is one click, because the money is already in the shop account; Reject asks for a reason.
5. Not run against a live API; tests use the fetch stub.

## Results

`pnpm typecheck`, `pnpm lint`, `pnpm test` (141 tests, 23 files) and `pnpm build` all pass.
