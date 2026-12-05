# G26 notes: partner collect-payment step, shop-UPI backup, cash cap warning

Branch `feat/pad-partner` (based on `feat/pad-api-g28`). Written by Claude (Gemini quota out). Only `apps/partner` and this file changed.

## What it does

- **Collect payment** (`src/components/deliver-sheet.tsx`): after photo and code, when `order.amountDuePaise > 0` the sheet shows "Collect payment" with the amount due large (`data-testid="amount-due"`).
  - Primary: **Cash received ₹X** sends `collectedCash: true` (unchanged path). "Not collected" stays as a secondary button (sends `collectedCash: false`; the API answers `PAYMENT_DUE` unless a UPI payment covers it).
  - Backup, under a "Backup if the customer cannot pay cash" label: **Paid by UPI to the shop QR**. Form with the amount (fixed to the amount due) and an optional reference (client check 4-40 of `A-Za-z0-9_-`, same as the API). Calls `POST /v1/driver/orders/:id/payments/upi-shop`, then shows "Waiting for the shop to confirm" with **Mark delivered**, which sends `collectedCash: false`.
  - A wrong code found at submit goes back to the code step; a recorded UPI payment is remembered, so after retyping the code the sheet goes straight to the waiting view.
  - Errors in plain words (en.ts and te.ts, `errors.*`): `UPI_ALREADY_PENDING` (also offers to carry on to the waiting view), `OVERPAYMENT`, `NOTHING_DUE`, `DUES_WAIVED`, `UPI_PENDING` (cash sent on top of a covering UPI payment), `UPI_NOT_ALLOWED`; `PAYMENT_DUE` text now also mentions recording a shop-QR payment.
  - **G25 extension point**: `src/components/payment-link-slot.tsx` (`PaymentLinkSlot`, renders nothing), placed in the cash step between "Cash received" and the backup. No Cashfree code.
- **Cash held and cap** (`cash-card.tsx`): "Cash with you ₹X" as before; when `overCap` and `softCapPaise > 0` a warning banner "You hold more than ₹{cap}. Hand over cash to the shop." The handover sheet has a two-button picker (Cash to shop / UPI to shop, `aria-pressed`), default Cash; `partnerApi.handOverCash(amount, method)` sends `method`.
- API client: `partnerApi.recordShopUpi`, types `ShopUpiRequest`, `ShopUpiPayment`, `CashHandoverMethod`.
- Telugu strings added for every new key, to be checked by a native speaker (the repo's existing note in `te.ts`).

## Tests

Fixtures fixed (`cash-card.test.tsx`: `method`, `softCapPaise`, `overCap`; `test-fixtures.ts`: `dueState`). New tests: collect step (amount large, cash first, backup labelled), UPI call body (with and without reference, bad reference blocked), each error message, UPI then Delivered with `collectedCash:false`, nothing-due skips the step, cap warning shown / not shown / off at 0, handover sends `method: "UPI"` and default `"CASH"`.

## Deviations and decisions

- The UPI amount is always the full amount due (no editing); part payments are possible in the API but would not unlock Delivered, so the UI does not offer them.
- "Not collected" is kept (existing behaviour), now below the cash button.
- No change to the Done page, order page labels or `dueState` display; the step is driven by `amountDuePaise`, as before.
- `PaymentLinkSlot` takes `{ orderId, amountDuePaise }` so G25 needs no change to the sheet's props.
