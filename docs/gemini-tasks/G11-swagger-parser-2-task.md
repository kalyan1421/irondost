# Task G11: move the API client generator to swagger_parser 2.x (`apps/customer`)

Branch `gemini/swagger-parser-2`, worktree `Code/irondost-g11`. Coder: Gemini. Reviewer: Claude. Replaces Dependabot PR #41, whose CI fails.

Claude already put the Dependabot bump in this worktree: `apps/customer/pubspec.yaml` now has `swagger_parser: ^2.4.0` (and the lock file). Running the generator then fails at once:

```
$ dart run swagger_parser
Unknown option swagger_parser.yaml.swagger_parser.language.
Usage: dart run swagger_parser [--check] [options] [schema-path-or-url]
```

Version 2.0.0 replaced the v1 configuration format. The new reference is copied into this worktree: `docs/gemini-tasks/ref/CONFIGURATION.md` and `docs/gemini-tasks/ref/GUIDE.md` (read both; they are not part of the change and will be deleted before the PR).

## The job
1. Rewrite `apps/customer/swagger_parser.yaml` in the 2.x format so it produces the **same client as today**, as close as the new generator allows:
   - input `../../packages/contracts/openapi.json`, output `lib/data/api`;
   - `json_serializable` models, Retrofit + Dio clients (the app uses `retrofit` and `dio`; see `lib/data/api/clients/*.dart` and `lib/data/api/iron_dost_api.dart` for today's shape);
   - root client named `IronDostApi`, clients in a `clients/` folder, models in `models/`;
   - enums serialise to their JSON values, unknown enum values map to an `unknown` case instead of throwing;
   - generated files marked as generated; nulls not sent (`include_if_null: false` today);
   - **keep the same `include_paths` filter** (customer endpoints only; staff and partner routes must stay out of the app).
   For each v1 option, find its 2.x name in CONFIGURATION.md. If one has no equivalent, say so in the notes.
2. Read the current generated code (`lib/data/api/**`) and the app code that uses it (`grep` for `IronDostApi`, `.fromJson(`, client method names like `appVersionsControllerGet`, `ordersControllerList`). If 2.x will name things differently (method names, model or enum names, nullable fields, file names), add the matching config options so the names stay the same. Only where the generator can't keep a name, update the app code that calls it.
3. Update the CI step if the command changes: `.github/workflows/ci.yml` runs `dart run swagger_parser && dart run build_runner build -d` and then `git diff --exit-code -- lib/data/api`. Also update the same command wherever docs mention it (`grep -rn "swagger_parser" docs apps/customer/README.md` and the comment at the top of `swagger_parser.yaml`).

## Rules
- Work only in this worktree. No other package changes. Don't edit generated files by hand: Claude regenerates them.
- You can't run commands. Claude will run the generator, `build_runner`, `flutter analyze` and the tests, and send you the errors in a follow-up round if there are any. Aim for a config that generates the same public API so the app needs no changes.

## Done when
After Claude regenerates: `flutter analyze` clean, all customer tests pass, the CI drift check is clean, and the generated client still leaves out staff/partner endpoints. Write `docs/gemini-tasks/G11-swagger-parser-2-notes.md`: the old → new option mapping, anything that changed name, anything with no 2.x equivalent. List the files you changed at the end.
