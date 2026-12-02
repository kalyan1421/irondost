# Task G1 review fixes, round 2 (`apps/customer`)

Same branch and rules as `G1-stability-pack-task.md`. A PR reviewer found a real problem; fix only this.

## Problem
The pending-payment marker (`lib/features/payment/pending_payment.dart`) is stored in device-wide `SharedPreferences` and is not tied to a customer. If customer A signs out or deletes the account with an interrupted payment pending, customer B signing in on the same phone within 30 minutes is sent to A's payment screen. The server rejects that order for B, `_settle` treats the error as "unconfirmed", and the marker stays.

## Changes
1. **Store the customer with the marker.** `PendingPaymentStore.save(String orderId, {required String customerId, DateTime? now})` writes `{"orderId", "customerId", "at"}`. `read({required String customerId, DateTime? now})` returns the order id only when the stored `customerId` matches. Otherwise it returns null and calls `clear()` (another customer's marker on this phone is never useful). A stored value without `customerId` (old format) counts as unreadable: clear it and return null. Keep the 30-minute expiry and the try/catch.
2. **Where the customer id comes from:** the signed-in session, `ref.read(sessionProvider).value` being `SignedIn(:final profile)`, and `profile.id` (`lib/features/auth/session.dart`). Add a small helper in `pending_payment.dart`:
   ```dart
   /// The signed-in customer's id, or null when nobody is signed in.
   String? _customerId(Ref ref) => switch (ref.read(sessionProvider).value) { SignedIn(:final profile) => profile.id, _ => null };
   ```
   Use whatever `Ref` type the file already uses with Riverpod 3. If you need it from a `WidgetRef` in the widget, read the session there in the same way.
   - `PaymentController` (`payment.dart`): when saving before checkout, skip the save if the id is null.
   - `ResumePendingPayment`: read with the current customer's id; if no one is signed in, do nothing (and do not set `_checked`, so it can check once someone signs in during this run).
3. **Clear on sign-out and account deletion.** In `SessionController` (`lib/features/auth/session.dart`), call `ref.read(pendingPaymentStoreProvider).clear()` in `signOut()`, and in the account-deletion sign-out path just above it (the method ending with `state = const AsyncData(SignedOut());` around line 140). Watch for an import cycle: if `pending_payment.dart` importing `session.dart` and `session.dart` importing `pending_payment.dart` causes problems, move `PendingPaymentStore` and its provider into a new `lib/features/payment/pending_payment_store.dart` that imports only `basket.dart` and shared_preferences, and import that from `session.dart`.
4. **Tests** (`test/features/payment_test.dart` and any session test that signs out):
   - Update the existing marker tests to pass a customer id. The tests' session or fake must give a `SignedIn` profile; check how `payment_test.dart` builds its container, and override `sessionProvider` if needed (follow other tests that do this; search `test/` for `sessionProvider.overrideWith`).
   - New: a marker saved for customer A is not returned for customer B, and is cleared by that read.
   - New: `signOut()` clears the marker (in the session or account test that already exercises sign-out, if practical; otherwise a focused unit test).

Append a "Review fixes 2" section to `docs/gemini-tasks/G1-stability-pack-notes.md` and list the files you changed.
