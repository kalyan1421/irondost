# G10 round 2: fix the failing tests

Claude ran your work. `flutter analyze`: no issues. Full suite: 941 pass, 7 fail, all 7 in test/features/update_prompt_test.dart:

- Home update banner shows default copy when installed < latest and >= min, and logs update_prompt_shown [E]
- Home update banner uses server message when provided [E]
- Home update banner hidden when equal, newer, below minVersion, storeUrl is null, or version is null [E]
- Home update banner dismiss hides the banner, survives a restart, and a higher latestVersion brings it back [E]
- Home update banner tapping Update opens storeUrl via the launcher and logs update_prompt_tapped [E]
- Home update banner shows a snackbar if the store link cannot be opened or throws [E]
- Account app version row shows Update available only when an update exists, is never dismissed, and opens store on tap [E]

Main cause (Home banner tests): `Assertion failed: "Tried to override a provider twice within the same container: Provider<SharedPreferences>"`. `basketOverrides(saved: ...)` in test/helpers.dart (line ~294) already calls `SharedPreferences.setMockInitialValues(saved)` and overrides `sharedPreferencesProvider`; your pump helper adds a second `sharedPreferencesProvider.overrideWithValue(prefs)` on top (around line 190). Use one source: either drop your override and pass the dismissed version through `saved`, or skip basketOverrides' prefs. For the restart test, `SharedPreferences.getInstance()` returns the same mocked instance, so the stored value survives a new ProviderScope.

After the overrides are fixed, check every remaining failure (the "Found 0 widgets with text 'A new version is ready'" ones may be the same cause or a missing pump/settle after the startup future). Change test code unless the app code is really wrong; if you change app code, say why in the notes. Do not touch other tests. Add a "Round 2" section to docs/gemini-tasks/G10-update-prompt-notes.md with what you fixed and the skills you used. Claude will re-run the tests.
