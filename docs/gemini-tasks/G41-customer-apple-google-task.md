# G41 — Customer app 2.4.3: Sign in with Apple + Google on iPhone, team wording, faster item pictures

Read `$HOME/.gemini/skills/INDEX.md` first and follow the "always", Flutter and NestJS skills. Name the skills you used
in the notes file `docs/gemini-tasks/G41-customer-apple-google-notes.md` (create it; list every file you changed and why).

You cannot run shell commands. Claude runs analyze, tests, code generation and the simulator after you finish.
Work only inside this worktree. No AI features. Do not change `apps/api/prisma/schema.prisma` and add no migration.
Write the failing tests in "Tests first" before the code that makes them pass.

## Why

1. Customers asked for Google sign-in on iPhone. It is already built (`apps/customer/README.md` → "Sign in with Google,
   and the mobile number") but hidden on iOS, because App Store rule 4.8 requires **Sign in with Apple** next to any
   other third-party sign-in. So: build Sign in with Apple, and show both on iPhone. A social sign-in customer must still
   add a mobile number before their first order — that rule already exists (`PHONE_REQUIRED`, `add_phone_screen.dart`)
   and must apply to Apple exactly as it does to Google.
2. Delivery partners are retired (G40): the IronDost team now does every pickup and delivery. The customer app still
   says "partner" in 46 English strings (and their Telugu versions). Customers must read about "our team" / "we".
3. Item pictures on the price list stay as empty grey boxes for several seconds: each `ItemPhoto` downloads a full
   ~70 KB image with `Image.network` (memory cache only, so every cold start downloads all of them again), and the
   fallback illustration shown while loading is not visible.

This ships as a **store update 2.4.3+114** (new native plugin + entitlement), not a Shorebird patch.

## A. API (`apps/api`)

1. `src/auth/token-verifier.ts`: accept `decoded.firebase.sign_in_provider === 'apple.com'`. Return
   `{ uid, phone, provider: 'apple', email, name }`. Unlike Google, **email may be missing** (the customer can hide it,
   and later tokens may not carry it): do not throw; `email` is the lower-cased email or `null`. `name` as for Google.
   Widen `VerifiedIdentity.provider` to `'google' | 'apple'` and update its doc comment.
2. Dev bypass: next to `dev-google:<email>[:<phone>]` add `dev-apple:<email>[:<phone>]` (same parsing, provider
   `'apple'`, uid `dev-apple-<email>`). Keep it gated exactly like the Google one.
3. `src/auth/auth.service.ts`: everything that today checks `provider === 'google'` must treat Apple the same way
   (call it a social sign-in): customer app only (`WRONG_APP` elsewhere), created on first sign-in with email + name,
   cannot claim a staff member's number, phone linking and `PHONE_IN_USE` exactly as for Google. Search the whole `src`
   for other `'google'` checks (e.g. users, orders `PHONE_REQUIRED`, admin customer views) and include Apple.
4. Do not merge accounts by email (an Apple user and a Google user with the same email stay separate accounts).

## B. Customer app (`apps/customer`)

### Sign in with Apple (iOS only)

1. `pubspec.yaml`: add `sign_in_with_apple` (latest stable compatible with Flutter 3.47) and `crypto` if needed for the
   nonce. Bump `version:` to `2.4.3+114`.
2. `ios/Runner/Runner.entitlements`: add `com.apple.developer.applesignin` = `["Default"]` (keep `aps-environment`).
3. `lib/features/auth/auth_repository.dart`: add `signInWithApple()` to the interface and the Firebase implementation:
   random raw nonce → SHA-256 → `SignInWithApple.getAppleIDCredential(scopes: [email, fullName], nonce: hashed)` →
   `OAuthProvider('apple.com').credential(idToken:, rawNonce:, accessToken: authorizationCode)` →
   `signInWithCredential`. If Apple returned a name (first sign-in only) and the Firebase user has no display name, call
   `updateDisplayName` before the session starts. Map cancel to a new `AuthFailureKind.appleCancelled` (no message) and
   other Apple errors to `appleUnavailable`. Dev mode (`AuthMode`/`AppEnv.devAuth`): sign in as
   `dev-apple:dev.apple@example.com`, mirroring how dev Google works.
4. `login_controller.dart`: `signInWithApple()` with an `appleBusy` flag, same shape as `signInWithGoogle()`.
5. UI: in `google_sign_in_button.dart` (rename the option widget if you like, e.g. `SocialSignInOptions`):
   - iOS: show **Sign in with Apple first** (Apple's style: black button, Apple logo, "Sign in with Apple" — use
     `SignInWithAppleButton` from the package or match it), then Google, under the existing "or" divider.
   - Android: Google only (no Apple).
   - `GoogleSignInOption.offered` is now true on iOS too. Both buttons disabled while either is busy.
   Add l10n strings (en + te) for Apple failures: `appleSignInFailed`, `appleSignInUnavailable`.
6. After an Apple sign-in with no name, the existing name screen must appear (check `session.dart` / router; reuse the
   Google path). The add-mobile-number step before the first order must appear for Apple users exactly as for Google.
7. **Account deletion** (App Store rule for Sign in with Apple): when an Apple-signed-in customer deletes their account,
   first get a fresh authorization code with `SignInWithApple.getAppleIDCredential` and call
   `FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code)`, then the existing delete call. If the customer
   cancels the Apple prompt, do not delete. Find the delete flow under `lib/features/account/`.
8. `README.md`: update the Google section — iOS now shows Apple + Google; add the setup line "Firebase → Authentication
   → Sign-in method → Apple → Enable (no Services ID needed for the iOS app)" and the account-deletion revoke note.
   `docs/customer-app-release.md` line with "or with Google on Android": change to "or with Google (and Sign in with
   Apple on iPhone)".

### Team wording instead of "partner" (en + te)

1. Change every English **value** in `lib/l10n/app_en.arb` that mentions a partner so it speaks of the team or "we".
   Examples (follow this tone everywhere, short and plain):
   - `catalogueScreenPartnerConfirms`: "We confirm the count at pickup."
   - `accountAddPhoneBody` / `addPhoneSubtitle` / `phoneScreenHelp` / `checkoutScreenPartnerCalls` /
     `editProfilePartnerCalls`: "We call this number if needed." (keep each string's role; `editProfileNoPhone`: "Not
     added yet. We call this number at pickup, so it is needed before you book.")
   - `nameScreenSubtitle`: "We use your name at pickup."  `editProfileNameError`: "Enter your name."
   - `addressFormLandmarkHelp`: "Helps us find you faster."  `scheduleScreenWindowNote`: "We arrive within the window
     you pick."
   - `careNoteSectionIntro`: "This is for the team who clean them. The pickup note below is for whoever picks them up."
   - `howItWorksPickupBody` / `howItWorksBackBody`: "We collect your clothes…" / "We bring them back in the window you
     picked…"
   - `orderBillTravelKept` / `orderDetailTravelKept`: "…we had already travelled".
   - `orderDetailDelayedNear` / `orderDetailDelayedFar`: "We're running late. We'll call you if we can't make it by …"
   - `orderDetailMissedCanReschedule` / `…NoReschedule`: "Sorry, we couldn't reach you in time. …"
   - `orderDetailDuePayPartner`: "Or pay when your clothes come back, in cash or by UPI."
   Keep placeholders and ICU plurals intact. Update the `@` descriptions too.
2. Same strings in `lib/l10n/app_te.arb`: replace "పార్ట్‌నర్" phrasing with "మా టీమ్" / "మేము" phrasing matching the
   new English meaning. Keep the existing tone of the Telugu file.
3. Order detail (`lib/features/orders/order_detail_screen.dart`, `partnerFor` / `partnerRole` / `partnerCaption` and the
   card using `orderDetailYourPartner` / `orderDetailPartnerPendingBody`): orders are now run by the team, usually with
   **no** `pickupDriver`/`deliveryDriver`. Keep showing a person's name and call button when the API does send one (old
   orders). When there is none, do **not** show "once they accept" text: show a team card ("IronDost team" + the
   matching caption, e.g. "Coming to pick up your clothes") with the existing support call action, or hide the card if
   that fits the screen better — pick one and explain it in the notes. Rename strings whose keys say partner only if
   it keeps the change small; values matter more than keys.
4. Do not change `apps/customer/lib/data/api/` (generated) or the API field names.

### Item pictures

1. Add `cached_network_image` (latest stable) and use it in `lib/design/widgets/item_photo.dart` so pictures are kept on
   disk between launches; keep `memCacheWidth` sized to the thumbnail like the current `cacheWidth`.
2. While loading and on error, the fallback illustration (`ServiceArtImage(ServiceArt.match(name))`) must actually be
   visible. Find why it renders empty today (check `ServiceArt.match` for these item names and the image's
   size/opacity) and fix it so a recognisable illustration — or at least the service's icon — shows; fade the real photo
   in (about 150 ms) when it arrives.
3. Also use it for the home screen item tiles that use `ItemPhoto`. Leave banners alone.

## Tests first (they must fail before your change)

API (`apps/api/src/auth/*.spec.ts`, and `test/app.e2e-spec.ts` next to the Google e2e cases):
- verifier: an `apple.com` token with email → `provider: 'apple'`, lower-cased email; without email → `email: null`,
  no throw; `dev-apple:<email>:<phone>` parses like `dev-google`.
- service: first Apple sign-in to CUSTOMER creates a customer with email + name and no phone; Apple sign-in to
  ADMIN → `WRONG_APP`; Apple identity with a staff member's phone → `WRONG_APP`; linking a phone already on another
  account → `PHONE_IN_USE`.
- e2e: `dev-apple:` customer can sign in, `POST /v1/orders` returns `PHONE_REQUIRED` until `PATCH /v1/me { phone }`.

Customer (`apps/customer/test/...`):
- `features/ios_sign_in_test.dart` (update): on iOS both "Sign in with Apple" and "Continue with Google" show, Apple
  first; on Android Google shows and Apple does not.
- login controller: Apple success starts the session; Apple cancel returns no error; busy flags block double taps.
- an Apple customer with no phone is sent to the add-phone step before placing the first order (mirror the Google test
  in `add_phone_flow_test.dart`).
- account deletion for an Apple user calls revoke before delete; if the Apple prompt is cancelled nothing is deleted
  (use a fake auth repository).
- l10n: a test that no English or Telugu **value** in the arb files contains "partner" / "పార్ట్‌నర్"
  (case-insensitive).
- order detail: an order with no driver shows no "once they accept" text and shows the team card (or no card).
- `ItemPhoto`: while the image is loading the fallback illustration widget is present.

## Done when

All tests above exist and pass (Claude runs them), `flutter analyze` is clean, no "partner" left in customer-facing
text, and the notes file lists files, decisions (team card vs hidden) and skills used.
