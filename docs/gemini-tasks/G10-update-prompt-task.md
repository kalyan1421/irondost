# Task G10: soft "update available" prompt (`apps/customer`)

Branch `gemini/update-prompt`, worktree `Code/irondost-g10`. Coder: Gemini. Reviewer: Claude. Ships in the 2.4.0 store build (rebuilt as 2.4.0+111).

Today the app only has a **forced** update: below `minVersion` the router sends the user to `UpdateScreen` and the app can't be used. When a newer version exists but the installed one still works, nothing tells the customer. Add a gentle prompt.

## What exists (read first)
- `lib/features/startup/startup.dart`: `Startup.updateRequired` and `Startup.updateAvailable` (installed < `latestVersion`). `updateAvailable` is computed but not used anywhere.
- `lib/app/redirect.dart:35`: forced update redirect to `Routes.update`.
- `lib/features/system/system_screens.dart` `UpdateScreen`: how the store link opens (`launchUrl`, external app, snackbar `systemScreensUpdateLinkFailed` on failure). Reuse that logic; move it into a small shared helper (e.g. `lib/core/store_link.dart`) so both places use one function.
- `AppVersionDto` (`lib/data/api/models/app_version_dto.dart`, generated, don't edit): `minVersion`, `latestVersion`, `storeUrl`, `message`.
- Home screen: `lib/features/home/` (find the screen widget and its existing banner/card patterns). Account screen: `lib/features/account/`.
- Saved preferences: look at how other features store small flags with `SharedPreferences` (e.g. the pending-payment store from G1) and do the same.
- Design system: use tokens and shared widgets (`IdButton`, cards, `context.colors`, spacing tokens). The token lint (`test/design/design_tokens_lint_test.dart`) fails on raw colours, sizes or font styles.

## Build
1. **Home banner** when `updateAvailable && !updateRequired` and `storeUrl != null`: a compact card at the top of Home: title "A new version is ready", body = `version.message` if set, else "Update IronDost for the latest fixes and features.", a primary "Update" button (opens the store) and a close (×) button.
2. **Dismiss per version:** closing it saves `latestVersion` as dismissed; the banner stays hidden until the API reports a higher `latestVersion`. Saved per device (not per user).
3. **Account → app version row:** where the app shows its version (or add a row "App version 2.4.0" near the bottom if none exists), show "Update available" with a tap that opens the store when `updateAvailable`. This one is never dismissed.
4. No banner when `storeUrl` is null, when versions failed to load (`version == null`), or on the forced-update screen.
5. Analytics: if the app has an analytics helper (`test/features/analytics_test.dart` shows it), log `update_prompt_shown`, `update_prompt_tapped`, `update_prompt_dismissed` with the latest version as a parameter.

## Rules
- Work only in this worktree. No new pub packages. Don't edit anything under `lib/data/api/` (generated).
- Every new string in both `lib/l10n/app_en.arb` (with a `@description`) and `lib/l10n/app_te.arb` (Telugu; add the key to `docs/telugu-review.md` under a "G10" heading as needing a native check). No hard-coded strings: the scanner test fails on them.
- Works in light and dark mode, on a 320 px wide phone, with large text (1.3×), and with a screen reader (button labels).
- You can't run commands. Write the code and tests carefully; Claude runs `flutter analyze`, the tests and the coverage check after you.

## Tests (add under `test/features/update_prompt_test.dart`)
- Banner shows when installed < latest and ≥ min; hidden when equal or newer; hidden when `storeUrl` is null; hidden when version is null.
- Dismiss hides it and survives a restart (fake `SharedPreferences`); a higher `latestVersion` brings it back.
- Account row shows "Update available" only when an update exists.
- Tapping Update calls the store helper with `storeUrl` (inject or override the launcher; don't open real URLs in tests).
- Telugu locale renders without overflow on a small screen.

## Done when
`flutter analyze` clean, all customer tests pass, coverage stays ≥ 82%, string scanner and token lint pass. Write `docs/gemini-tasks/G10-update-prompt-notes.md`: files changed, how to set `latestVersion` in admin to test it, what to check on a phone. List the files you changed at the end.
