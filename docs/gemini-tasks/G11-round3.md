# G11 round 3: make the app build on the 2.x client

Claude regenerated the client with your config (`rm -rf lib/data/api && dart run swagger_parser && dart run build_runner build -d`): 109 files, now in apps/customer/lib/data/api/ (read them; they are the source of truth for the new names). Claude also replaced every `data/api/export.dart` import with `data/api/exports.dart`.

`flutter analyze` now reports the errors in docs/gemini-tasks/G11-analyze-round2.txt (one per line, file:line). Main groups:
1. Inline types renamed: `Scope` (orders list query), `PersonRefDto`, `OrderIntakeDto`, `OrderDeliveryDto`, `OrderRatingDto` vs `OrderDtoRating`, `NotificationDtoData`, and similar.
2. Enums are now sealed classes (unknown_enum_values: preserve, keep it): no `$unknown`, `.values`, `.name`, `.json`, `valueSet`; `XKnown`/`XUnknown` wrappers; known-value maps can't use them as const map keys.
3. Fields that became nullable (e.g. `NotServiceableReasonKnown?`, `SlotUnavailableReason?`, `QuoteDtoPromoError?`).

Do it in this order:
- First, prefer config over code churn: use `generation.naming.replace_rules` (docs/gemini-tasks/ref/CONFIGURATION.md, "generation.naming.replace_rules") to bring back the old type names where 2.x only renamed an inline type (e.g. back to `Scope`, `PersonRefDto`, `OrderIntakeDto`, `OrderDeliveryDto`). Write the exact rules into swagger_parser.yaml and list in your notes which names they should produce. Claude will regenerate and send you the result; do not edit files under lib/data/api by hand (they are generated).
- Then fix the app and test code for what config can't hide (sealed enums, nullability), in lib/, test/, integration_test/ and tool/. Keep behaviour the same: an unknown server value must still be handled the way `$unknown` was (fallback labels, no crash). Add a small helper if the same pattern repeats (e.g. for `.values` lists of known values), with a test.
- Change only what the errors need. Add a "Round 3" section to docs/gemini-tasks/G11-swagger-parser-2-notes.md: config rules, each code pattern you changed, anything that changes behaviour, and the skills you used.
