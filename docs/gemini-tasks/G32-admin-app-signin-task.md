# G32 — IronDost Admin app: sign-in, API client, live updates, push, crash reports, update prompt

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude will run `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles first time and say in the notes file anything you could not check.

Read first:
- `docs/2026-12-09-team-app-spec.md` (the admin app spec; one role, admin, English only)
- `apps/admin_app/` (G30: shell with 5 tabs, router, design system, `lib/app/env.dart`)
- `apps/customer/lib/` — the customer app solves the same problems; **copy its patterns** (auth repository + session, `data/api_client.dart`, `data/api_failure.dart`, `features/realtime/realtime.dart`, `features/push/*`, `core/crash_log.dart`, `features/startup/update_prompt.dart`). Adapt, do not import across apps.
- `apps/api/src/auth/auth.controller.ts`, `token-verifier.ts`, `apps/api/src/realtime/realtime.gateway.ts`, `apps/api/src/app-versions/`, `apps/api/src/users/` (devices).
- Skills index `~/.gemini/skills/INDEX.md` — use the Flutter/Riverpod, testing and security skills that fit.

## Already done for you (do not redo)
- `pubspec.yaml` has: retrofit, json_annotation, firebase_core, firebase_auth, firebase_messaging, firebase_crashlytics, flutter_secure_storage, package_info_plus, socket_io_client (+ build_runner, json_serializable, swagger_parser, retrofit_generator). Do not add other packages without saying why in the notes.
- **Generated typed API client** in `apps/admin_app/lib/data/api/` (`IronDostAdminApi`, one merged client `lib/data/api/clients/openapi_client.dart`, models in `lib/data/api/models/`). It is generated — **never edit it**. Read it to find method and model names (e.g. `authControllerAdminLogin`, `authControllerSession`, `usersControllerRegisterDevice`, `appVersionsControllerGet`, the `/v1/me` method).

## What to build

### 1. Sign-in (admin only)
How the API works today:
1. `POST /v1/auth/admin-login {email, password}` → `{token}`: a **Firebase custom token**.
2. `FirebaseAuth.signInWithCustomToken(token)` → Firebase ID token.
3. Every call sends `Authorization: Bearer <ID token>`. Start the session with `POST /v1/auth/session {app: ADMIN}` → user.
4. Only role `ADMIN` or `SUPER_ADMIN` may use the app. Any other role → sign out at once and show "This app is for IronDost staff only."

Dev flavor without Firebase: the API accepts `dev:<+91 phone>` as the bearer when `AUTH_DEV_BYPASS=true`. In **dev flavor only**, the sign-in screen shows a "Dev sign-in" section: phone field (default from `--dart-define=DEV_ADMIN_PHONE`, empty if unset) and a button that uses `dev:<phone>` as the token. Never compiled into a prod path: guard with `AppEnv.isDev`.

Firebase may not be configured yet (the `com.irondost.admin` Firebase apps are registered later). So:
- Add `AppEnv.firebaseEnabled` = `bool.fromEnvironment('FIREBASE_ENABLED', defaultValue: false)`.
- `lib/firebase_options.dart`: create a **placeholder** that throws `UnsupportedError('Run flutterfire configure for com.irondost.admin')` from `currentPlatform`, with a comment. Claude replaces it later with the real generated file.
- `main.dart`: initialise Firebase (and Crashlytics, push) **only** when `firebaseEnabled`. With it off, email/password sign-in shows "Email sign-in needs Firebase, which is not set up in this build" and dev sign-in still works.
- Release check: add to `AppEnv.problemFor` that prod requires `FIREBASE_ENABLED=true` (update `env_test.dart`).

Screen (`/sign-in`, already a placeholder in G30): IronDost logo, email, password (obscured, show/hide), Sign in button with loading state, clear error text for wrong password (401), too many tries (429), offline. Autofill hints. Keyboard "done" submits.

Session handling:
- `AuthRepository` (Riverpod) exposing current user, `signIn`, `devSignIn`, `signOut`, `token()` (fresh Firebase ID token, or the dev token).
- Dev token kept in `flutter_secure_storage` so dev sign-in survives restarts; Firebase keeps its own session.
- Router redirect: signed out → `/sign-in`; signed in on `/sign-in` → `/today`. While the session is loading show a plain splash (logo + spinner), not the sign-in form flash.
- Me tab: show name, phone/email, role chip (Admin / Super admin), app version + flavor, **Sign out** (with confirm dialog). Keep the environment chip.

### 2. API client wrapper
`lib/data/api_client.dart` like the customer app: one `Dio` with base URL `AppEnv.apiBaseUrl`, auth interceptor adding the bearer from `token()`, one retry after refreshing the Firebase token on 401, then sign out. `ApiFailure` mapping (offline, timeout, 4xx with the API's `{code, message}`, 5xx) with English messages. Provider `adminApiProvider` returning `IronDostAdminApi`.

### 3. Live updates (Socket.IO)
`lib/features/realtime/realtime.dart` like the customer app: connect to `AppEnv.apiBaseUrl` with `auth: {token}`, reconnect with back-off, disconnect on sign-out. Admins are put in the admin room by the server and receive `order.updated` and `issue.updated`. Expose them as a Riverpod stream provider (`realtimeEventsProvider`) with a small typed event class. No screen uses it yet (G33 will); a debug-only line in Me ("Live updates: connected/disconnected") is enough.

### 4. Push notifications
Like the customer app's `features/push`: when Firebase is enabled and signed in, ask notification permission once (after sign-in, not at launch), get the FCM token, register with `POST /v1/me/devices` (app `ADMIN`, platform), update on token refresh, remove on sign-out. Tapping a notification with `orderId` opens `/orders/<id>` (route can stay a placeholder screen showing the id). Android notification channel "Orders".

### 5. Crash reports
`lib/core/crash_log.dart` like the customer app: Crashlytics when Firebase is enabled, otherwise `debugPrint`. Wire `FlutterError.onError` and `PlatformDispatcher.instance.onError`. Set the Crashlytics user id to the user id (no phone, no email).

### 6. Update prompt
Like the customer app's `update_prompt.dart`: on start (after sign-in), read `GET /v1/app-versions` for app ADMIN; if the installed build is below the minimum, show a blocking "Update IronDost Admin" screen; if below latest, a dismissible banner. Store links can be empty for now (button hidden when empty).

## Rules
- English only. Put every user-visible string in `lib/l10n/app_en.arb` (no Telugu file exists; do not add one).
- Use the G30 design widgets and tokens; no new colours or fonts.
- No partner, job-offer, dispatch or cash-handover features.
- No AI features.
- Keep files small and focused; follow `analysis_options.yaml` (strict casts, strict raw types).
- Never log tokens, passwords, phone numbers or emails.

## Tests (write them; Claude runs them)
- `env_test.dart`: prod without Firebase is a release problem.
- Sign-in screen: validation, loading state, error messages for 401/429/offline (fake `AuthRepository`).
- Router redirect: signed out → `/sign-in`; signed-in admin → `/today`; customer role → signed out with the staff-only message.
- Api client: bearer added; 401 → one refresh + retry, then sign-out (use a Dio test adapter or a fake `HttpClientAdapter`; no new packages).
- Update prompt: below minimum blocks, below latest shows banner, current shows nothing.
- Existing 13 tests keep passing (update ones the sign-in redirect changes by overriding the auth provider with a signed-in fake).

## Done means
- Code + tests above, `README.md` updated (how to run dev with `--dart-define=FLAVOR=dev --dart-define=DEV_ADMIN_PHONE=+91…`, and that Firebase arrives with `flutterfire configure`).
- Notes in `docs/gemini-tasks/G32-admin-app-signin-notes.md`: what you built, file list, anything unsure or unchecked, and anything Claude must do (e.g. platform files for push: iOS capability, Android manifest permission `POST_NOTIFICATIONS`).

## Reading package source
Dart package source (firebase_auth, socket_io_client, dio, retrofit, …) is readable at `~/.pub-cache/hosted/pub.dev/<package>-<version>/` (read-only). Read only what you need. Do not try to run any command; if something needs a command, write it in the notes for Claude.
