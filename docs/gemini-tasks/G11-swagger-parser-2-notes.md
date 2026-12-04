# G11 Notes: `swagger_parser` 2.x Migration (`apps/customer`)

## Summary of Changes

1. **Rewrote `apps/customer/swagger_parser.yaml` for `swagger_parser` 2.4.0** using the 2.x configuration schema (`docs/gemini-tasks/ref/CONFIGURATION.md` and `docs/gemini-tasks/ref/GUIDE.md`), preserving the input contract path, output directory, `IronDostApi` facade name, Retrofit + Dio HTTP client, `json_serializable` DTOs, unknown enum preservation, query parameter defaults, null omission, customer-only `include_paths` filter, and unused-model pruning.
2. **Updated `apps/customer/lib/data/api_client.dart`** (`import` and `export` changed from `'api/export.dart'` to `'api/iron_dost_api.dart'`). In 2.x, the barrel file is named `exports.dart` (plural) and `iron_dost_api.dart` declares `IronDostApi` while re-exporting `exports.dart` (`CONFIGURATION.md` § `generation.root_api_class_name`; `GUIDE.md` § `Generated HTTP client`).
3. **Checked CI and documentation commands** (`.github/workflows/ci.yml`, `apps/customer/README.md`, `docs/ci-cd.md`, `docs/customer-app-plan.md`, and the header comment in `apps/customer/swagger_parser.yaml`). In `swagger_parser` 2.x, running `dart run swagger_parser` with no `-f` flag still reads `swagger_parser.yaml` in the working directory (`CONFIGURATION.md` § `Config location and command-line overrides`), followed by `dart run build_runner build -d`. Because `dart run swagger_parser && dart run build_runner build -d` did not change, `.github/workflows/ci.yml`, `apps/customer/README.md`, and `docs/ci-cd.md` needed no command edits.

---

## Option Mapping (v1 → v2.4.0)

| v1 Option (`swagger_parser` 1.x) | v2 Option (`swagger_parser` 2.4.0) | Notes |
| --- | --- | --- |
| `schema_path: ../../packages/contracts/openapi.json` | `schema_path: ../../packages/contracts/openapi.json` | Unchanged; resolved relative to `apps/customer/swagger_parser.yaml`. |
| `output_directory: lib/data/api` | `output_directory: lib/data/api` | Unchanged; resolved relative to `apps/customer/swagger_parser.yaml`. |
| `language: dart` | *(no 2.x equivalent — removed)* | 2.x generates Dart exclusively (`Unknown option ...language` if kept). HTTP backend is set via `generation.http_client: retrofit` (also the 2.x default). |
| `json_serializer: json_serializable` | `generation.serializer: json_serializable` | Required in 2.x because the default serializer changed to `plain`. |
| `root_client: true` | *(no 2.x toggle — always enabled)* | 2.x always generates the root facade class (`api.dart` or `<snake_case_name>.dart`) plus `exports.dart`. |
| `root_client_name: IronDostApi` | `generation.root_api_class_name: IronDostApi` | Generates `class IronDostApi` in `lib/data/api/iron_dost_api.dart` (default in 2.x is `Api`). |
| `put_clients_in_folder: true` | *(no 2.x equivalent — removed)* | 2.x has a fixed per-tag folder layout: `<tag>/<tag>_client.dart` and `<tag>/models/<model>.dart` (with unused schemas in top-level `models/`), all re-exported through `exports.dart` and `iron_dost_api.dart`. |
| `enums_to_json: true` | *(no 2.x toggle — always enabled)* | 2.x enums always serialize to and from their JSON wire values via `toJson()` / `fromJson()`. |
| `unknown_enum_value: true` | `generation.unknown_enum_values: preserve` | Maps unrecognised wire values to `<Enum>Unknown` instead of throwing (2.x default is `reject`). See behavioural note below. |
| `mark_files_as_generated: true` | *(no 2.x toggle — always enabled)* | 2.x always writes generated ownership headers. Note: `analysis_options.yaml` and `tool/check_coverage.dart` both exclude `lib/data/api/` by path. |
| `include_if_null: false` | `generation.use_presence_records: false` + `generation.include_null_parameters: false` | Both default to `false` in 2.x and are set explicitly: optional nullable DTO fields remain `T?` and omit `null` keys in `toJson()`, and `null` query/header parameters are omitted. |
| `include_paths: [...]` | `generation.operation_filters.include_paths: [...]` | Moved under `generation.operation_filters`. All 13 customer path globs are preserved verbatim (`*` / `**` occupy full path segments, matching 2.x's glob rules). |
| *(implicit in v1 with `include_paths`)* | `generation.prune_unused_models: true` | Added explicitly because 2.x defaults `prune_unused_models` to `false` (retaining all named schemas in `openapi.json`, including staff/admin DTOs like `CreateStaffDto` and `UpdateSettingsDto`). Setting `true` keeps only schemas reachable from the filtered customer operations, matching v1. |
| *(implicit in v1)* | `generation.apply_parameter_defaults: true` | Added explicitly because 2.x defaults `apply_parameter_defaults` to `false`. Setting `true` preserves v1's parameter defaults on generated client methods (`page = 1`, `pageSize = 20`, `days = 7`, `express = false`). |

---

## Things to Watch / Potential Follow-ups When Regenerating

1. **Delete v1 files in `lib/data/api` before the first 2.x run:**
   Per `CONFIGURATION.md` (§ `output_directory`), 2.x tracks generated files with its own ownership marker and *"An unmarked file at an expected path stops the run."* Because existing files in `lib/data/api/` were generated by 1.x, run `rm -rf lib/data/api` once in `apps/customer` before running `dart run swagger_parser && dart run build_runner build -d`. Subsequent runs (including CI) replace marked files in place.
2. **Direct imports under `lib/data/api/` (folder layout change):**
   `apps/customer/lib/data/api_client.dart` has been updated from `'api/export.dart'` to `'api/iron_dost_api.dart'`. Because 2.x places tag clients and owned models in `<tag>/<tag>_client.dart` and `<tag>/models/*.dart` instead of flat `clients/` and `models/` folders, any other file in `lib/` or `test/` that imports `data/api/export.dart`, `data/api/clients/...`, or `data/api/models/...` directly (rather than importing `data/api_client.dart` or `data/api/iron_dost_api.dart`) will surface in `flutter analyze`.
3. **`unknown_enum_values: preserve` generates a `sealed class` instead of `enum` with `$unknown`:**
   In 1.x, `OrderStatus` was `enum OrderStatus { pending, ..., $unknown }`. In 2.x (`GUIDE.md` § `Unknown values`), `unknown_enum_values: preserve` generates `sealed class OrderStatus` with `OrderStatusKnown(OrderStatusValue value)`, `OrderStatusUnknown(rawValue)`, and static constants such as `OrderStatus.pending`. Passing `ClientApp.customer` or `OrderStatus.pending` still works, but any caller referencing `.$unknown`, `.values`, `.$valuesDefined`, or enum-only exhaustive `switch` branches will need updating to `<Enum>Unknown` / `<Enum>Known` (or, if strict Dart `enum`s are preferred over unknown-value fallback, changing `unknown_enum_values` to `reject`).
4. **Multipart upload parameter type (`UploadsClient`):**
   In 1.x, `customerUploadsControllerUpload` and `customerUploadsControllerUploadCarePhoto` accepted `required File file` (`dart:io`). Per `GUIDE.md` (§ `Bodies and streams`), 2.x Dio/Retrofit multipart file parts use Dio's `MultipartFile` instead of `dart:io` `File`. If app callers pass a `File`, `flutter analyze` will flag those call sites for conversion to `MultipartFile.fromFile(...)` / `MultipartFile.fromBytes(...)`.
5. **Inline query enum naming (`Scope`) and untyped JSON return (`AppVersionsClient.appVersionsControllerGet`):**
   - `GET /v1/orders` has an inline `scope` query enum (`active` | `past`), named `Scope` in 1.x; confirm after regeneration whether 2.x keeps `Scope` or prefixes the operation name.
   - `GET /v1/app-versions` had no response schema and returned `Future<dynamic>` in 1.x; 2.x types untyped JSON responses as `Future<Object?>` (`CONFIGURATION.md` § `generation.response_mode`).

---

## Files Changed

- `apps/customer/swagger_parser.yaml`
- `apps/customer/lib/data/api_client.dart`
- `docs/gemini-tasks/G11-swagger-parser-2-notes.md`

---

## Round 3

### 1. Config Rules (`apps/customer/swagger_parser.yaml`) and Expected Generated Names

Added `generation.keep_models` and `generation.naming.replace_rules` so regeneration restores the 1.x model names wherever a single schema owns the name:

| Config rule | Generated Dart type | Generated file | Notes |
| --- | --- | --- | --- |
| `keep_models: ['#/components/schemas/PersonRefDto']` | `class PersonRefDto` | `lib/data/api/models/person_ref_dto.dart` | Retains the shared `{id, name, phone}` component schema despite `prune_unused_models: true`, keeping UI widgets (`_PartnerRow`) and test fixtures (`const PersonRefDto(...)`) unchanged. |
| `replace_rules`: `^[Oo]rders[ _]?[Cc]ontroller[ _]?[Ll]ist[ _]?[Ss]cope$` → `'Scope'` | `sealed class Scope` (`ScopeKnown`, `ScopeUnknown`, `ScopeValue`) | `lib/data/api/orders/models/scope.dart` | Restores `Scope` (`Scope.active`, `Scope.past`) for `GET /v1/orders` query parameter `scope`. |
| `replace_rules`: `^Order[ _]?Intake[ _]?Dto$` → `'OrderIntakeDtoUnused'`, then `^[Oo]rder[ _]?[Dd]to[ _]?[Ii]ntake$` → `'OrderIntakeDto'` | `class OrderIntakeDto` | `lib/data/api/orders/models/order_intake_dto.dart` | Steps the unreferenced component `OrderIntakeDto` out of the way first (before pruning/collision checks) so renaming inline `OrderDto.intake` produces `OrderIntakeDto` rather than `OrderIntakeDto2`. |
| `replace_rules`: `^Order[ _]?Delivery[ _]?Dto$` → `'OrderDeliveryDtoUnused'`, then `^[Oo]rder[ _]?[Dd]to[ _]?[Dd]elivery$` → `'OrderDeliveryDto'` | `class OrderDeliveryDto` | `lib/data/api/orders/models/order_delivery_dto.dart` | Same two-step rename for `OrderDto.delivery` (`$` anchor leaves `OrderDtoDeliveryDriver` untouched). |

**Why `OrderDtoPickupDriver` / `OrderDtoDeliveryDriver` and `OrderDtoRating` stay distinct in config:**
- `OrderDto` declares `customer`, `pickupDriver`, and `deliveryDriver` as three separate inline `type: object, nullable: true, allOf: [$ref: PersonRefDto]` schemas, and `PUT /v1/orders/{id}/rating` references `OrderRatingDto` while `OrderDto.rating` is an inline `allOf` (`OrderDtoRating`). In `swagger_parser` 2.4.0, `replace_rules` renames candidates before collision checks and appends numeric suffixes (`2`, `3`) on collisions rather than merging distinct inline schemas. Keeping `PersonRefDto` via `keep_models` and adapting at `partnerFor` (`lib/features/orders/order_detail_screen.dart`) and `testOrder` (`test/helpers.dart`), plus mapping `OrderDtoRating` ↔ `OrderRatingDto` at those two sites, avoids churn across all callers.

### 2. Code Patterns Changed

1. **Sealed enum `$unknown` branches → wildcard `_` / `<Enum>Unknown`:**
   - Under `unknown_enum_values: preserve`, each enum `E` is a `sealed class` with `EKnown` (overriding `==` and `hashCode`) and `EUnknown(String rawValue)`. Because `EKnown` overrides `==`, constant case patterns (`OrderStatus.pending`, etc.) do not satisfy Dart 3 exhaustiveness without a wildcard default, so `E.$unknown => ...` arms in `order_status.dart`, `order_text.dart`, `order_timeline.dart`, `quantities.dart`, `slots.dart`, `quote.dart`, `referral.dart`, and `refund_list.dart` were updated to `_ => ...` (and `OrderStatusUnknown()` before `_ =>` in `OrderStatusCopy.tone`).
   - Replaced the fallback expression `ItemUnit.$unknown` in `lib/features/basket/basket.dart` with `const ItemUnitUnknown('')`.
2. **Enum `.json` and `.name` → `.toJson()` / direct equality:**
   - Replaced `.json` / `.json ?? ''` with non-nullable `.toJson()` in `checkout.dart`, `issue_screens.dart`, `rating_card.dart`, `razorpay_checkout.dart`, and `schedule.dart`.
   - Replaced `pickup.slot.name` / `delivery.slot.name` in `reschedule_order.dart` with `.toJson()`, and `state().area?.reason?.name` in `map_pin_controller_test.dart` with `expect(state().area?.reason, NotServiceableReason.outsideRadius)`.
3. **Protected Dart keyword enum constants (`valueSet`, `valueLate`):**
   - Updated `ItemUnit.valueSet` → `ItemUnit.set2` (`quantities.dart`, `price_approval.dart`, `order_text_test.dart`) and `IssueCategory.valueLate` → `IssueCategory.late2` (`issues.dart`), matching 2.x identifier protection.
4. **Enum `.index` and `.values` removal + shared helper (`lib/core/api_enums.dart`):**
   - Replaced `o.status.index >= OrderStatus.pickedUp.index` in `canPayNow` (`lib/core/order_text.dart`) with an explicit `switch (o.status)` (`false` for `pending`, `pickupAssigned`, `cancelled`; `true` otherwise).
   - Added `lib/core/api_enums.dart` (with `knownOrderStatuses` and `knownReferralErrors` built from `<Enum>Value.values`) and `test/core/api_enums_test.dart`, updating `order_stages_test.dart` and `referral_test.dart`.
5. **Non-primitive `const` map keys:**
   - Changed `const labels = {TimeSlot.morning: ...}` in `test/helpers.dart` to `final labels = ...` because `TimeSlotKnown` overrides `==` and `hashCode`.
6. **Untyped inline `type: "object"` wrappers (`NotificationDtoData`, `AppVersionsControllerGetResponse200`):**
   - Updated `notifications.dart` to read `n.data?.additionalProperties` and `testNotification` (`test/helpers.dart`) to wrap map inputs in `NotificationDtoData(additionalProperties: ...)`.
   - Updated `startup.dart` to inspect `raw.additionalProperties` and return `null` when empty.
7. **OpenAPI 3.0 `nullable: true` enum fields generated as non-nullable:**
   - Seven fields in `packages/contracts/openapi.json` (`AddressDto.notServiceableReason`, `ServiceAreaCheckDto.reason`, `SlotOptionDto.reason`, `QuoteDto.promoError`, `QuoteDto.referralError`, `OrderEventDto.fromStatus`, `OrderEventDto.actorRole`) are generated as required non-nullable fields with `disallowNullValue: true` in 2.4.0 because `@nestjs/swagger` emits OpenAPI 3.0 enums without `null` in `enum` and wraps `$ref` enums in `allOf` whose target enum is non-nullable.
   - Added empty-wire-value `<Enum>Unknown('')` sentinels in `lib/core/api_enums.dart` (`noNotServiceableReason`, `noSlotUnavailableReason`, `noPromoError`, `noReferralError`, `noOrderStatus`, `noActorRole`) for Dart/test construction (`schedule.dart`, `helpers.dart`, `redirect_test.dart`, `order_timeline_test.dart`, `slots_test.dart`).
   - Updated `promoErrorText` (`quote.dart`) and `referralErrorText` (`referral.dart`) so empty `rawValue` (`''`) returns `null` (no error) while non-empty unknown server codes still return fallback copy, and updated `quote_bill.dart` (`referralNote`), `basket_screen.dart` (`_PromoRow`), and `quote.dart` to check `promoErrorText(...)` / drop redundant null assertions.
   - Added `_ApiJsonNormalizeInterceptor` (`normalizeApiJson`) in `lib/data/api_client.dart` to convert `null`/missing wire values on those 6 enum fields to `''` and `null` on `GET /v1/app-versions` to `{}` before generated `fromJson` decoders run.

### 3. Behaviour Notes

- **HTTP responses vs direct `<Dto>.fromJson` calls on the 7 OpenAPI-3.0 nullable-enum fields:** Over Dio (`dioProvider`), runtime behaviour matches 1.x — `null` (or omitted `reason`) from the API normalises to `''` (`<Enum>Unknown('')`, treated as "none" by `isFull`, `promoErrorText`, `referralErrorText`, and `referralNote`), and `GET /v1/app-versions` returning `null` normalises to `{}` (`Startup.version == null` without a spurious `CrashLog` entry). Direct `<Dto>.fromJson` callers bypassing Dio must pass normalised maps (`normalizeApiJson`, as used in `test/features/full_windows_test.dart`) because the generated `.g.dart` files enforce `requiredKeys` and `disallowNullValues`. Updating `apps/api/scripts/export-openapi.mjs` later to emit `nullable: true` on target enum refs / include `null` in nullable enum arrays would let `swagger_parser` generate native nullable `T?` fields without transport normalisation.
- **In-memory reschedule signature (`lib/features/orders/reschedule_order.dart`):** `_signature` now formats slots with `toJson()` (`MORNING`) instead of `.name` (`morning`). It is only compared against the previous `_signature` within `_RescheduleScreenState` to mint a new idempotency key when the selection changes, so user-visible and API behaviour are unchanged.

### 4. Round 3 Files Changed

- `apps/customer/swagger_parser.yaml`
- `apps/customer/lib/core/api_enums.dart` *(new)*
- `apps/customer/lib/core/order_status.dart`
- `apps/customer/lib/core/order_text.dart`
- `apps/customer/lib/core/order_timeline.dart`
- `apps/customer/lib/core/quantities.dart`
- `apps/customer/lib/core/slots.dart`
- `apps/customer/lib/data/api_client.dart`
- `apps/customer/lib/features/basket/basket.dart`
- `apps/customer/lib/features/basket/basket_screen.dart`
- `apps/customer/lib/features/basket/quote.dart`
- `apps/customer/lib/features/basket/quote_bill.dart`
- `apps/customer/lib/features/checkout/checkout.dart`
- `apps/customer/lib/features/issues/issue_screens.dart`
- `apps/customer/lib/features/issues/issues.dart`
- `apps/customer/lib/features/notifications/notifications.dart`
- `apps/customer/lib/features/orders/order_detail_screen.dart`
- `apps/customer/lib/features/orders/price_approval.dart`
- `apps/customer/lib/features/orders/rating_card.dart`
- `apps/customer/lib/features/orders/refund_list.dart`
- `apps/customer/lib/features/orders/reschedule_order.dart`
- `apps/customer/lib/features/payment/razorpay_checkout.dart`
- `apps/customer/lib/features/referral/referral.dart`
- `apps/customer/lib/features/schedule/schedule.dart`
- `apps/customer/lib/features/startup/startup.dart`
- `apps/customer/test/core/api_enums_test.dart` *(new)*
- `apps/customer/test/app/redirect_test.dart`
- `apps/customer/test/core/order_text_test.dart`
- `apps/customer/test/core/order_timeline_test.dart`
- `apps/customer/test/core/slots_test.dart`
- `apps/customer/test/features/full_windows_test.dart`
- `apps/customer/test/features/map_pin_controller_test.dart`
- `apps/customer/test/features/order_stages_test.dart`
- `apps/customer/test/features/referral_test.dart`
- `apps/customer/test/helpers.dart`
- `docs/gemini-tasks/G11-swagger-parser-2-notes.md`

## Skills used

incremental-implementation, test-driven-development, code-review-and-quality, code-simplification, debugging-and-error-recovery, security-and-hardening, doubt-driven-development, frontend-ui-engineering, performance-optimization, ci-cd-and-automation, deprecation-and-migration, source-driven-development, documentation-and-adrs, api-and-interface-design
