# Task G30 Notes: IronDost Admin App Scaffold (`apps/admin_app`)

## Files Changed / Added

- `.github/workflows/ci.yml` — added `admin_app` path filter (`apps/admin_app/**`) to `changes` and added the `admin-app` Flutter CI job (`flutter pub get`, `flutter gen-l10n`, `flutter analyze`, `flutter test`).
- `apps/admin_app/pubspec.yaml` — configured `irondost_admin` `1.0.0+1` with SDK `^3.13.2`, matching customer app versions for `flutter_riverpod` (`^3.5.0`), `go_router` (`^18.0.2`), `dio` (`^5.11.1`), `intl` (`^0.20.3`), `flutter_localizations`, `cupertino_icons` (`^1.0.8`), `flutter_lints` (`^6.0.0`), and `generate: true`.
- `apps/admin_app/analysis_options.yaml` — aligned analyzer strictness (`strict-casts`, `strict-raw-types`) and lint rules with `apps/customer/analysis_options.yaml`.
- `apps/admin_app/l10n.yaml` — configured `gen-l10n` (`lib/l10n`, `app_en.arb`, `AppLocalizations`, `nullable-getter: false`).
- `apps/admin_app/lib/l10n/app_en.arb` — English strings (default locale) for app title, all five tabs, all 16 More sections, section groupings, empty/error states, language switcher, and `/sign-in` placeholder.
- `apps/admin_app/lib/l10n/app_te.arb` — Telugu (`te`) translations for every key in `app_en.arb`.
- `apps/admin_app/lib/l10n/l10n.dart` — `supportedAppLocales`, `context.l10n` extension, `LocaleSync` builder, and Riverpod `localeProvider` (`LocaleController`) defaulting to English (`en_IN`).
- `apps/admin_app/lib/app/env.dart` — `AppEnv` reading `FLAVOR` (`dev` | `staging` | `prod`) and `API_BASE_URL` from `--dart-define`, with the "only prod may ship" `releaseProblem` / `problemFor` check.
- `apps/admin_app/lib/design/tokens.g.dart` — copied IronDost design tokens (`IdColors` light & dark, `IdShadows`, `IdSpace`, `IdRadius`, `IdSize`, `IdFont`, `IdType`) from `apps/customer`.
- `apps/admin_app/lib/design/theme.dart` — copied IronDost Material 3 light & dark `buildTheme` and `IdTextStyles` from `apps/customer`.
- `apps/admin_app/lib/design/widgets/empty_state.dart` — reusable `EmptyState` widget safe in both bounded (`Scaffold.body`) and scrollable (`ListView`) layouts.
- `apps/admin_app/lib/design/widgets/error_state.dart` — reusable `ErrorState` widget with Retry action.
- `apps/admin_app/lib/design/widgets/section_header.dart` — reusable `SectionHeader` widget with optional trailing widget.
- `apps/admin_app/lib/design/widgets/status_chip.dart` — reusable `StatusChip` and `StatusTone` pill widget.
- `apps/admin_app/lib/design/widgets/surfaces.dart` — `IdCard`, `IdListGroup`, and `IdListRow` surfaces adapted from `apps/customer`.
- `apps/admin_app/lib/app/router.dart` — `AdminRoutes`, `AdminTab` (5 tabs), `MoreGroup`, `MoreSection` (16 sections; no Delivery partners, Cash handovers, or Dispatch), `buildAdminRouter` (`StatefulShellRoute.indexedStack` + unwired `/sign-in`), and `routerProvider`.
- `apps/admin_app/lib/app/shell.dart` — `AdminShell` five-tab bottom `NavigationBar` shell with clamped text scaling so 360 px viewports never overflow.
- `apps/admin_app/lib/app/screens/admin_screens.dart` — placeholder screens for `/today`, `/orders`, `/new`, `/more`, all 16 `/more/<slug>` routes, `/me` (with working English/Telugu switch and flavor `StatusChip`), and `/sign-in`.
- `apps/admin_app/lib/app/app.dart` — `IronDostAdminApp` (`MaterialApp.router`, light & dark themes, locales, title `"IronDost Admin"`).
- `apps/admin_app/lib/main.dart` — `ProviderScope`, release-mode `AppEnv.releaseProblem` guard, `en_IN` date formatting init, and `buildAdminRoot`.
- `apps/admin_app/test/env_test.dart` — unit tests for `AppEnv` defaults and `problemFor` release checks.
- `apps/admin_app/test/router_test.dart` — unit and widget tests verifying the 5 tabs, 16 More entries, absence of removed partner/cash/dispatch entries, and `/sign-in` placeholder route.
- `apps/admin_app/test/widget_test.dart` — replaced default counter test with 360 px English and Telugu rendering tests across all tabs and More items, interactive Telugu switch test, dark theme rendering test, and shared design widget (`ErrorState` Retry, `StatusChip`, `SectionHeader`) tests.
- `apps/admin_app/README.md` — documented app overview, `--dart-define` configuration for `dev` / `staging` / `prod` flavors, and analysis/test commands.
- `docs/gemini-tasks/G30-admin-app-scaffold-notes.md` — task notes.

## Anything Not Done and Why

- **Running `flutter pub get`, `flutter gen-l10n`, `flutter analyze`, and `flutter test`**: Shell commands cannot be executed in this environment, so `lib/l10n/app_localizations*.dart` will be generated when Claude runs `flutter pub get` / `flutter gen-l10n`.
- **Copying binary font/brand assets (`assets/fonts/*`, `assets/brand/*`)**: Binary `.ttf`/`.otf`/`.png` files cannot be copied without shell commands, so `pubspec.yaml` intentionally omits `assets:` and `fonts:` file declarations to avoid missing-asset build failures during `flutter pub get` and `flutter test` (`theme.dart` falls back cleanly to platform/test fonts until binary font files are copied).

Skills used: incremental-implementation, test-driven-development, code-review-and-quality, code-simplification, debugging-and-error-recovery, security-and-hardening, doubt-driven-development, frontend-ui-engineering, performance-optimization, ci-cd-and-automation, ui-typography

## Claude review (9 Dec 2026)

- Checks: `flutter pub get`, `gen-l10n`, `analyze` (clean), `test` (15 → 13 after the change below, all pass), iOS simulator build and run (iPhone 17, iOS 27), Android debug APK build.
- Simulator check: opens on Today; five tabs; More shows the 16 sections in Operations / Storefront / … groups, no partner, cash-handover or dispatch entries; Me shows the environment chip.
- Claude copied the brand fonts and logos (binary files Gemini cannot copy) and registered them in `pubspec.yaml`.
- **Owner change (9 Dec): no Telugu in the admin app.** Claude removed `app_te.arb`, the Noto Sans Telugu font, the language switch on Me, `localeProvider` / `LocaleSync`, and the two Telugu tests; the app is English only.
- Rating: brief 5, correct 5, tests 4, review rounds 1.
