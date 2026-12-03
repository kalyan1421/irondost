# Task G13: golden screenshot tests for the main customer screens (`apps/customer`)

Branch `gemini/golden-tests`, worktree `Code/irondost-g13`. Coder: Gemini. Reviewer: Claude. Test-only: no change to what users see.

Goal: catch accidental UI changes (spacing, colours, overflow, Telugu layout) in CI by comparing screens against stored images.

## Approach
- Use the **`alchemist`** package (dev dependency only; the one package this task may add: `alchemist: ^0.15.0` in `dev_dependencies`). It produces **CI goldens** that render text as blocks, so the images are identical on macOS and on the Linux CI runner, plus platform goldens for local viewing. Configure it in `test/flutter_test_config.dart` so that **only CI goldens** are compared (`platformGoldensConfig: PlatformGoldensConfig(enabled: false)` or the equivalent in the version you pick). Keep the existing `orderClock` setup in that file working (wrap `testMain` inside `AlchemistConfig.runWithConfig`).
- Put the tests in `test/goldens/`, tag them `golden` (`@Tags(['golden'])`) and store images under `test/goldens/goldens/ci/`.
- Reuse existing test helpers and fixtures (`test/helpers.dart`, `test/fixtures/`): look at how `test/features/home_screen_test.dart`, `order_detail`/`orders` tests, `basket_screen_test.dart` and `checkout_screen_test.dart` pump screens with fake providers and the pinned `testToday`. Don't hit the network.

## Screens (each in light + dark; the first three also in Telugu)
1. Home (signed in, one active order, popular prices).
2. Order detail: an order in progress, and a delivered order with the delivery photo (use a local placeholder image from test assets, not a network URL).
3. Basket with three items.
4. Checkout (slot picked, cash).
5. Account.
6. Sign-in (phone entry).
Phone size 390×844; also Home at 320×640 with text scale 1.3.

Use `GoldenTestGroup` / `GoldenTestScenario` so each file produces one image per screen with its variants side by side. Keep the count reasonable (about 6–8 image files).

## CI
- `.github/workflows/ci.yml`, customer job: the normal test run must **exclude** the golden tag (`flutter test --exclude-tags golden ...` added to the existing command, keep its coverage flags), and a new step runs `flutter test --tags golden`. Coverage must not count the golden files (they're tests anyway).
- If a golden fails, upload `test/goldens/failures/` as an artifact (`actions/upload-artifact` pinned by full SHA like the other actions in `ci.yml`; copy the pinning style).
- Add `test/goldens/failures/` to `apps/customer/.gitignore`.

## Docs
Add "Golden tests" to `apps/customer/README.md`: how to run them, how to update after an intended UI change (`flutter test --tags golden --update-goldens`), and that images are CI goldens (blocks for text).

## Rules
- Work only in this worktree. Only `alchemist` may be added, as a dev dependency. No changes under `lib/` except, if a screen can't be pumped in a test, the smallest change that makes it injectable (explain it in the notes).
- You can't run commands. Write the tests; Claude runs `flutter pub get`, generates the images with `--update-goldens`, reviews them, and runs the full suite. Claude sends errors back to you if there are any.

## Done when
`flutter analyze` clean; `flutter test --exclude-tags golden` passes with coverage ≥ 82%; `flutter test --tags golden` passes after images are generated; CI changes in place. Write `docs/gemini-tasks/G13-golden-tests-notes.md` (screens covered, how to update, any app change made for testability). List the files you changed at the end.
