# Task G30: Set up the IronDost Admin app (`apps/admin_app`, Flutter, iOS + Android)

Branch `gemini/admin-app-scaffold`, worktree `Code/irondost-g30`. Spec: `docs/2026-12-09-team-app-spec.md`
(the app is called **IronDost Admin**; one role, admin; no partner screens, no job offers).

Claude already ran `flutter create` in `apps/admin_app` (bundle id / applicationId `com.irondost.admin`, display name
"IronDost Admin") and committed it. **You cannot run commands.** Claude runs `flutter pub get`, `analyze`, `test` and
code generation after you finish, so write code and tests that will pass them.

## Read first
- `apps/customer/pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`, `lib/main.dart`, `lib/app/` (env, flavors, router,
  app widget), `lib/design/` (theme, `tokens.g.dart`, widgets), `lib/core/money.dart`, `phone.dart`, `version.dart`.
  The admin app uses **the same stack and versions**: flutter_riverpod, go_router, dio, intl, flutter_localizations.
  Do **not** add Firebase, push, Crashlytics, Socket.IO or the API client yet (that is G32).
- `apps/admin/src/app/(app)/layout.tsx` and its sidebar, to see the web admin's sections.
- `.github/workflows/ci.yml` (the customer Flutter job is the model).

## Build
1. **pubspec.yaml** for `irondost_admin`: version `1.0.0+1`, same SDK constraint and package versions as the customer
   app for what you use; `flutter_lints`; `generate: true`. Analysis options like the customer app.
2. **Env and flavors** `lib/app/env.dart`: `FLAVOR` (dev | staging | prod) and `API_BASE_URL` from `--dart-define`,
   with the same "only prod may ship" release check as the customer app. Unit tests for it.
3. **Design**: copy the customer app's `tokens.g.dart` and `theme.dart` into `lib/design/` (same brand: ink, blue, sky,
   sun). Light and dark themes. Shared small widgets you need now (empty state, error state with Retry, section header,
   status chip). Do not import from `apps/customer`; copy.
4. **Telugu + English**: `l10n.yaml`, `lib/l10n/app_en.arb`, `app_te.arb` with every string used in this task. Telugu
   must be real Telugu (the customer app's `app_te.arb` shows the tone); English default.
5. **Shell and router** (`lib/app/router.dart`, `lib/app/shell.dart`): go_router `StatefulShellRoute` with a bottom
   navigation bar of five tabs: **Today** (`/today`), **Orders** (`/orders`), **New order** (`/new`), **More**
   (`/more`), **Me** (`/me`). Each tab is a placeholder screen with its title and an empty state for now. **More**
   lists the sections to come, each opening a placeholder route: Customers, Payments, Dues, Issues, Catalogue and
   prices, Promotions, Banners, Campaigns, Referrals, Insights, Outside area, Notification log, Settings, Staff, App
   versions, Audit log. **No** Delivery partners, Cash handovers or Dispatch entries.
   A `/sign-in` placeholder route exists but is not wired yet (G32 adds auth and the redirect).
6. **App widget** `lib/app/app.dart` + `main.dart`: ProviderScope, MaterialApp.router, theme, locales, title
   "IronDost Admin". Locale choice kept in a Riverpod provider (persisting it is G32).
7. **Tests** (`test/`): env check; router has exactly the five tabs and the More entries above (and none of the removed
   ones); each tab renders in English and Telugu without overflow at 360 px wide; dark theme renders. Replace the
   default counter test.
8. **CI**: add an `admin-app` job to `.github/workflows/ci.yml` copied from the customer Flutter job (pub get, gen-l10n,
   analyze, test), `working-directory: apps/admin_app`, triggered on changes to `apps/admin_app/**`.
9. **README** `apps/admin_app/README.md`: what the app is, how to run each flavor, how to test.

## Rules
- Work only inside this worktree. Keep the diff to this task. Follow the skills in `~/.gemini/skills/INDEX.md`
  (Flutter, testing, code-review ones).
- No AI features, no secrets, no Firebase files.
- Notes in `docs/gemini-tasks/G30-admin-app-scaffold-notes.md`: files changed, anything you could not do and why,
  `Skills used:` line.

## Done when
`flutter analyze` is clean and `flutter test` passes (Claude runs them), and the app opens on iPhone and Android on
the Today tab with five tabs, More shows the 16 sections, Telugu switch works.
