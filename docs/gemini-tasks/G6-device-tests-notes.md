# G6 notes: on-device tests for the customer app

Built and run by Claude (the brief was written for Gemini; Claude could run the shell, so it did the work directly).

## Bug found: new customers cannot get past the name step (API 500)

The first real-app run found this. `SessionController.saveProfile` (name step and Edit profile) sends
`UpdateMeDto(name, email)`, which serialises as `{"name": "...", "email": null, "phone": null}`. The API's
`UsersService.update` passes `dto.phone` to `contactPhoneFor`, which only skips `undefined`; `null` goes on to
`normalizeIndianPhone(null)`, which calls `null.replace` and throws. PATCH /v1/me answers 500 and the app shows
"We couldn't save that. Try again." Reproduce:

```bash
curl -s -X PATCH http://localhost:4010/v1/me -H "Authorization: Bearer dev:90000xxxxx" \
  -H 'content-type: application/json' -d '{"name":"A B","email":null,"phone":null}'
# {"statusCode":500,"message":"Internal server error"}      (without "phone": 200)
```

`contactPhoneFor` came in with 5266398 (15 Nov). If production runs this code, every new sign-up is stuck on the name
step, and every Edit profile save fails. Fix in the API (treat `null` like `undefined` in `contactPhoneFor`, and add an
e2e test with `phone: null`), or in the app (`includeIfNull: false` for that DTO). Neither is in this branch: G6 allows
only Keys and Semantics in `lib/`, and the API is outside `apps/customer`.

So that the other flows can be checked, `integration_test/helpers.dart` has a clearly marked workaround: an interceptor
that drops a null `phone` from PATCH /v1/me. It is on by default; run with `"G6_NULL_PHONE_WORKAROUND": "false"` in the
env file to see flow 1 fail at the name step. Remove it once the bug is fixed.

## What was built

- `apps/customer/integration_test/app_test.dart`: five `testWidgets` flows, in order, one new customer per run
  (`+9190000` + the last 5 digits of the clock):
  1. Sign up and onboarding: Welcome → number → code (dev: `123456`) → name → confirm the pin → house no. and PIN
     code 500074 → Home with the address.
  2. Book: Home → Dry Cleaning → add `Shirt / T-shirt` and `Trousers / Jeans` → Review basket (expects the Travel
     charge line and ₹30) → Choose pickup time (the first open slot, or "Pick <earliest>") → Continue → Cash on
     delivery → Place order → "Pickup booked" with an `ID…` order number.
  3. Track and cancel: opens flow 2's confirmation route, Track order, "Not now" on the one-time notifications offer,
     expects "Booked" on the timeline, Cancel order → "I booked by mistake" → Cancel order → "You cancelled this order",
     and no Cancel button left.
  4. Telugu: Profile → Language → తెలుగు → back → Home shows "మీ బట్టలకు కావాల్సినవన్నీ"; then back to English.
  5. Sign out (Profile → Log out → Log out) and back in with the same number: Home shows the saved address, no name
     step.
- `apps/customer/integration_test/helpers.dart`: `bootApp`, `pumpUntil` (pumps 100 ms frames, fails with what it was
  waiting for and the text that was on screen), `tapWhenShown`, `fillField` / `fieldLabelled` (finds an `IdTextField`
  by its label), `scrollToAndTap`, `goBack`, `resetAppData`, English and Telugu strings via `lookupAppLocalizations`.
- `apps/customer/tool/device_tests.sh <device-id> <env-json>`: `adb reverse tcp:4010 tcp:4010` for non-simulator ids,
  a hint when the API does not answer, then `flutter test integration_test/app_test.dart`.
- README: "On-device tests" section. `pubspec.yaml`: `integration_test: sdk: flutter` (dev only).

## `lib/` changes

None. Every step is found by l10n text or an existing Semantics label (`itemStepperAddName`,
`homeScreenAddressSemantics`), so no Keys were needed.

## Choices

- **`bootApp` instead of `main()`**: `main()` assigns a `late final` lifecycle listener, so it cannot run twice in one
  process. `bootApp` does what `main()` does (Firebase, date formatting, SharedPreferences, `ProviderScope` with
  `noAutomaticRetry`, `IronDostApp`) with a new `ProviderScope` key per flow, i.e. a cold start. It refuses to run
  unless `AUTH_MODE=dev` and the API host is local.
- **Flow 1 resets app data** (SharedPreferences and secure storage): the iOS keychain survives reinstalling, so a
  simulator that ran the app before stays signed in, in its last language. The flows then build on each other.
- **Location is the one replaced provider** (`HubLocation`): the "Allow location?" prompt is native and a simulator has
  no real position. It answers at the hub (17.346688, 78.550438) after 3 s, like a quick GPS fix, with street, area,
  city and state but no PIN code, so the form asks for 500074 as the brief wanted. The map, the service-area check and
  the save are real. Answering at once was flaky: the map was not created yet, did not move, and its first camera rest
  on Hyderabad's centre (7 km from the hub, outside the area) replaced the place with "We're not in LB Nagar yet".
- **Realtime token read**: the app's `realtimeSourceProvider` reads `ref` inside the socket's auth callback. When the
  socket finishes connecting after its `ProviderScope` was disposed (end of each flow), that throws
  `UnmountedRefException`, which the test framework counts as a failure. The override builds the same
  `SocketRealtimeSource` with the auth repository read once. In the app this only matters on teardown (hot restart,
  tests), but `realtime.dart` could take the repository the same way.
- **Flow 3 opens the order through flow 2's route**: each flow is a fresh start, so it goes to `/order/<id>/confirmed`
  (as a link would) and taps Track order from there.

## Runs (iOS simulator, iPhone 17 Pro, local API on 4010)

The final version passed all five flows in 4 consecutive runs through `tool/device_tests.sh` (about 28 s of test time
each, about 90 s with the incremental Xcode build; a cold first build adds about 75 s). Flakes found and fixed on the
way, so a reviewer knows where to look if one comes back:

- **Pin step** (above): the fake location answering before the map existed. Fixed with the 3 s delay.
- **Address form**: the keyboard from "Flat or house number" shrinks the list while it slides in, and `ListView`
  builds lazily, so the "PIN code" field stopped existing between finding it and typing. `fillField` now closes the
  keyboard and scrolls the field into view before typing.
- **Profile → Log out** is below the fold: `scrollToAndTap`.
- Strings that `keepLastWordsTogether` joins with a no-break space ("You cancelled this order") need
  `textIgnoringNoBreak`, not `find.text`.

## What Claude should run first

```bash
cd apps/customer
curl -sf http://localhost:4010/v1/config      # API up with AUTH_DEV_BYPASS=true
tool/device_tests.sh <simulator-udid> <env.json>
```

Android was not run: the only phone connected holds the owner's real app, and `flutter test` installs the debug build
over it. Use a spare phone or an emulator (`env` with `API_BASE_URL=http://localhost:4010` plus the script's
`adb reverse`, or `10.0.2.2` on an emulator; `bootApp` refuses any API host but localhost, 127.0.0.1 and 10.0.2.2).
