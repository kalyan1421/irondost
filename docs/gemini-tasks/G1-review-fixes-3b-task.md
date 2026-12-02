# Task G1 review fixes, round 3b (`apps/customer`)

Same branch and rules as `G1-stability-pack-task.md`. Builds on round 2 (already committed: the marker is tied to the customer). Make the edits directly; do not stop after reading. Fix only the items below.

## 1. A notification tap or website link wins over the resume on a cold start
On a cold start, `ResumePendingPayment` (after the first frame), the website link handling in `AppShell.build` (`pendingLinkProvider`), and the "app started by tapping a notification" path (`pushHandlerProvider` → `source.launchedBy()` → `pushTapProvider`, in `lib/features/push/push_handler.dart` around line 90) can each push a screen. Two can end up stacked.
- Add in `push_handler.dart`: `final launchPushProvider = FutureProvider<PushMessage?>((ref) => ref.watch(pushSourceProvider).launchedBy());`. In `pushHandlerProvider`, replace the direct `source.launchedBy().then(...)` with `ref.read(launchPushProvider.future).then(...)` (same `onError: (_) {}`), so the platform's initial message is asked for only once.
- In `ResumePendingPayment`, after the first frame and once a customer is signed in:
  - if `ref.read(pendingLinkProvider) != null`, skip the resume (set `_checked = true` and leave the marker; it expires on its own);
  - otherwise `await ref.read(launchPushProvider.future).timeout(const Duration(seconds: 2), onTimeout: () => null)`, catching errors as null; if it returns a message, skip;
  - then, if still `mounted` and `ref.read(pushTapProvider) == null` and `ref.read(pendingLinkProvider) == null`, push the pay screen.
  Import `pendingLinkProvider` from where `app_shell.dart` gets it (`lib/app/links.dart`). Watch for import cycles.
- Tests: where tests pump `AppShell` or the push handler, `pushSourceProvider` is already faked (see `test/helpers.dart` and `test/features/push_test.dart`). Keep them passing. Add a test that the resume does not push the pay screen when the fake push source's `launchedBy()` returns a message, or when a pending link exists (a widget test around `ResumePendingPayment` with a minimal `GoRouter` is fine).

Append a "Review fixes 3b" section to `docs/gemini-tasks/G1-stability-pack-notes.md` and list the files you changed.
