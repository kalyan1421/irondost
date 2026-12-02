# Task G1 review fixes (`apps/customer`)

Same branch and rules as `G1-stability-pack-task.md`. Claude ran `flutter analyze` (1 info) and `flutter test` (848 passed, 13 failed). Fix exactly these; change nothing else.

1. **`lib/features/payment/pending_payment.dart`: remove the `try { … } on UnimplementedError` in `pendingPaymentStoreProvider`.** In Riverpod 3, reading a provider whose build threw gives a `ProviderException`, not the original `UnimplementedError`, so the catch never runs. That is why 12 tests in `test/features/payment_screen_test.dart` fail with "sharedPreferencesProvider must be overridden". Production always overrides it in `main.dart`. Make it:
   ```dart
   final pendingPaymentStoreProvider = Provider<PendingPaymentStore>((ref) => PendingPaymentStore(ref.watch(sharedPreferencesProvider)));
   ```
   Make `PendingPaymentStore._prefs` non-nullable (`final SharedPreferences _prefs;`) and drop the null checks in `save`, `read` and `clear`.
   Also remove the unused import `package:flutter/foundation.dart` (analyzer: `unnecessary_import`; `visibleForTesting` comes from `widgets.dart`).

2. **`test/features/payment_screen_test.dart`: give every pumped widget real preferences.** Wherever the test builds overrides for `themedRouter(...)` (around lines 48, 140, 164, 192 and 228), add `sharedPreferencesProvider.overrideWithValue(prefs)`, where `prefs` comes from `SharedPreferences.setMockInitialValues({})` then `await SharedPreferences.getInstance()` in a `setUp` (or at the start of each test helper). Import `sharedPreferencesProvider` from `package:irondost_customer/features/basket/basket.dart` and `package:shared_preferences/shared_preferences.dart`. Follow how other tests already do this; search `test/` for `setMockInitialValues`.

3. **`test/features/payment_test.dart`, test "saves the marker when checkout opens, and clears it after paid, cancelled, or cash" (around line 229).** The cash part calls `payCash()` right after `setUp()`, while the controller is still in its initial `preparing` state. `payCash()` correctly refuses while `busy`, so the expectation `isTrue` fails at line 232. First take the controller to a failed state (for example `await setUp(results: [const CheckoutCancelled()]); await pay().start();`), then `store().save(orderId)`, then `payCash()`, which should succeed and clear the marker. Keep the other assertions.

When finished, append a "Review fixes" section to `docs/gemini-tasks/G1-stability-pack-notes.md` and list the files you changed.
