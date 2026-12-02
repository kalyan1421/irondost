# Task G1 review fixes, round 3a (`apps/customer`)

Same branch and rules as `G1-stability-pack-task.md`. Builds on round 2 (already committed: the marker is tied to the customer). Make the edits directly; do not stop after reading. Fix only the items below.

## 1. Keep the `due` flag through a resume
A customer paying an amount still due on an existing order opens `Routes.pay(id, due: true)` (ends at the receipt, Back returns to the order). After a resume it comes back as `Routes.pay(id, resume: true)` without `due`, so it ends on the "just placed" confirmation instead.
- `PendingPaymentStore.save(orderId, {required customerId, bool due = false, now})` also stores `"due": true/false`.
- `read(...)` returns a small record or class instead of a bare string, e.g. `({String orderId, bool due})?`; a missing `due` key means false.
- `PaymentController` needs to know `due`. Add `bool due = false` to `start()` (`start({bool due = false})`), and have `PaymentScreen` pass `widget.due` when it calls `start(...)`. Save it with the marker.
- `ResumePendingPayment` pushes `Routes.pay(orderId, due: due, resume: true)`.

## 2. Don't reopen the pay screen on every launch
Today the marker stays set after `unconfirmed`, so every launch within 30 minutes reopens the pay screen. Keep one recheck after a phone kill, but no more:
- In `PaymentController.resume()`, clear the marker when `_settle` finishes, whatever the result. `paid` already clears it; `unconfirmed` must clear it too. The unconfirmed screen already has "Check again".
- Leave the normal `start()` flow as is: a first `unconfirmed` keeps the marker, so if the phone closes the app during "confirming", the next launch rechecks once.
- Update the test "leaves the marker set while unconfirmed" if needed. Add one: after `resume()` ends `unconfirmed`, the marker is cleared.

## 3. Release doc`docs/customer-app-release.md` around line 120 says the app has no analytics or crash-reporting SDK. That is no longer true: the app uses Firebase Analytics (usage events) and Firebase Crashlytics (crash and diagnostic data, not linked to the user, no user id set). Rewrite that sentence to say so. Change nothing else in the privacy table unless a row says the opposite.

Append a "Review fixes 3a" section to `docs/gemini-tasks/G1-stability-pack-notes.md` and list the files you changed.
