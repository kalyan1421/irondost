# Task G10 Notes: Soft "update available" prompt (`apps/customer`)

## Summary

Added a gentle, per-version dismissible update prompt at the top of **Home** and a persistent **"Update available"** version row at the bottom of **Account** when `installedVersion < latestVersion` (and `installedVersion >= minVersion` for the Home card), reusing a shared store-link helper across both places and the forced `UpdateScreen`.

## Files changed

- `apps/customer/lib/core/store_link.dart` *(new)* — shared `openStoreLink` helper, `hasStoreUrl`, and injectable `storeLinkLauncherProvider` (`LaunchMode.externalApplication`, shows `systemScreensUpdateLinkFailed` snackbar on failure).
- `apps/customer/lib/features/system/system_screens.dart` — updated `UpdateScreen` to use `hasStoreUrl` and `openStoreLink`.
- `apps/customer/lib/features/analytics/analytics.dart` — added `UpdateEvents` (`update_prompt_shown`, `update_prompt_tapped`, `update_prompt_dismissed`).
- `apps/customer/lib/features/startup/update_prompt.dart` *(new)* — `UpdatePromptStore` (`SharedPreferences` key `dismissed_update_version_v1`, device-scoped), `dismissedUpdateVersionProvider`, `shouldShowUpdateBanner`, and `UpdatePromptBanner` widget.
- `apps/customer/lib/features/home/home_screen.dart` — placed `UpdatePromptBanner` at the top of the Home `ListView`.
- `apps/customer/lib/features/account/account_screen.dart` — replaced the plain version footer with a tappable `IdCard` row showing `IronDost <version>` and `"Update available"` whenever `startup.updateAvailable` is true (never dismissed).
- `apps/customer/lib/l10n/app_en.arb` — added `updatePromptTitle`, `updatePromptBody`, `updatePromptAction`, `updatePromptDismiss`, and `accountUpdateAvailable` with `@description` metadata.
- `apps/customer/lib/l10n/app_te.arb` — added Telugu translations for the five new keys.
- `apps/customer/lib/l10n/app_localizations.dart` — added generated getter declarations for the five new keys.
- `apps/customer/lib/l10n/app_localizations_en.dart` — added English implementations for the five new keys.
- `apps/customer/lib/l10n/app_localizations_te.dart` — added Telugu implementations for the five new keys.
- `apps/customer/test/features/update_prompt_test.dart` *(new)* — unit and widget tests for banner visibility rules, `SharedPreferences` dismissal across restarts, re-showing on a higher `latestVersion`, Account row behavior, store launcher injection/failure handling, analytics events, and 320 px Telugu dark-mode layout at 1.3× text scale.
- `docs/telugu-review.md` — listed the five new Telugu keys under a `G10` heading for native review.
- `docs/gemini-tasks/G10-update-prompt-notes.md` *(new)* — these task notes.

## How to set `latestVersion` in Admin to test it

1. Sign in to the Admin console (`apps/admin`) with a **Super admin** account.
2. In the left sidebar under **Administration**, open **App versions** (`/app-versions`).
3. Choose the card for the platform under test (**Android (Google Play)** or **iPhone (App Store)**):
   - **Minimum version**: set at or below the installed build (e.g. `2.0.0` or `2.4.0` when testing build `2.4.0+111`) so the forced update screen is **not** triggered.
   - **Latest version**: set higher than the installed build (e.g. `2.5.0`) to trigger the soft update prompt.
   - **Store link**: set a valid `https://` Play Store or App Store URL (required for the Home banner to show; leaving it empty hides the Home banner).
   - **Message (optional)**: leave blank to verify the default localized copy (*"Update IronDost for the latest fixes and features."*), or enter a custom release note (up to 300 characters) to verify custom body text.
4. Click **Save** (`PUT /v1/app-versions`), then cold-start the customer app (`startupProvider` fetches `/v1/app-versions` at launch).
5. To test re-appearance after dismissal: dismiss the Home banner (`×`), return to **Admin → App versions**, bump **Latest version** to e.g. `2.5.1`, save, and relaunch the app.

## What to check on a phone

1. **Home banner visibility & copy**:
   - Appears at the top of Home when `minVersion <= installedVersion < latestVersion` and `storeUrl` is configured.
   - Shows custom `message` when set in Admin, or the localized fallback copy when `message` is blank.
   - Does **not** appear when `installedVersion >= latestVersion`, when `storeUrl` is blank, or when offline / `/v1/app-versions` fails.
2. **Store opening**:
   - Tapping **Update** on the Home card opens Google Play / App Store externally (`LaunchMode.externalApplication`).
   - If no store/browser can handle the link, the error snackbar (*"Couldn’t open the update link…"* ) appears cleanly.
3. **Per-version dismissal (device-wide)**:
   - Tapping `×` immediately hides the Home card.
   - Force-closing and relaunching the app keeps the Home card hidden for that `latestVersion` (even after signing out and into another customer account on the same phone).
   - Raising `latestVersion` in Admin and relaunching brings the Home card back.
4. **Account → App version row**:
   - Open **Profile (Account)** and scroll to the bottom: shows `IronDost 2.4.0` with **Update available** even after dismissing the Home card.
   - Tapping the row opens the store link.
   - When `installedVersion >= latestVersion`, only the plain `IronDost 2.4.0` caption is shown without **Update available**.
5. **Visuals, Telugu, large text, and screen reader**:
   - Check both **Light** and **Dark** themes (card border in dark, soft shadow in light, contrast on icon badge and buttons).
   - Switch **Profile → Language → తెలుగు** and enable **1.3× font size** on a narrow screen: verify no text clipping or horizontal overflow on Home or Account.
   - With TalkBack / VoiceOver enabled, verify the Home card heading, **Update** button, **Dismiss update notice** (`×`) button (48×48 dp target), and Account **Update available** button announce clear labels.
   - In Firebase Analytics DebugView, verify `update_prompt_shown`, `update_prompt_tapped`, and `update_prompt_dismissed` carry `latest_version`.
