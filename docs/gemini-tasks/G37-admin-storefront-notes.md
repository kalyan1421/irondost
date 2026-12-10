# G37 — IronDost Admin App: Storefront (Catalogue, Promotions, Banners, Campaigns, Referrals) Notes

## What was built

Replaced the five `MoreGroup.storefront` placeholders in `apps/admin_app` (`/more/catalogue`, `/more/promotions`, `/more/banners`, `/more/campaigns`, `/more/referrals`) with full screens, add/edit forms, confirmations, and tests matching the web admin (`apps/admin/src/app/(app)/{catalog,promotions,banners,campaigns,referrals}`):

1. **Shared Storefront Input Helpers (`lib/core/storefront_input.dart`)**
   - Pure integer rupee-to-paise parsing (`parseRupeesToPaise`: `"25.50" → 2550`, `"19.99" → 1999`, `"0.05" → 5`) and formatting (`formatPaiseForInput`) with zero floating-point arithmetic.
   - Non-negative whole-number parsing (`parseWholeNumber`), web-parity category slug generation (`slugifyCategoryName`) and slug validation (`isValidCategorySlug`).
   - Strict IST (`UTC+05:30`) input parsing (`parseIstDateTimeToUtc`) and formatting (`formatUtcAsIstInput`) independent of device timezone, plus Material date + time picker helper (`pickIstDateTimeInput`).
   - Admin image URL validation (`isValidAdminImageUrl`: `https://` or server-relative `/uploads/...`) and RFC 4122 v4 UUID generation (`generateUuidV4`) for campaign `clientRequestId` idempotency.

2. **Shared Single-Image Picker & Multipart Uploader (`lib/features/photos/admin_image_uploader.dart`)**
   - Reusable `AdminImageUploadField` supporting `AdminImagePurpose` (`catalog`, `promotion`, `banner`), library and camera picking via `photoPickerProvider`, client-side file type (`JPEG/PNG/WebP/GIF/AVIF` + magic bytes) and `8 MB` size validation, multipart upload to `POST /v1/admin/uploads/images` with live progress and cancellation, local-bytes / remote-URL preview before saving, Replace/Remove controls, `"Paste a link instead"` `https://` field, and automatic temporary file cleanup (`deleteTempPhotoFile`).
   - Updated `DevicePhotoPicker.pick` (`lib/features/photos/photo_picker.dart`) to call `ImagePicker.pickImage(source: ImageSource.gallery)` when `limit == 1` instead of `pickMultiImage(limit: 1)` (which throws `ArgumentError` on `image_picker` when `limit < 2`).

3. **Catalogue and Prices (`lib/features/catalogue/`)**
   - `CatalogueScreen`: categories sorted by `sortOrder`, item rows grouped inside each category card with thumbnails, rupee effective price + crossed-out regular price when an offer price is active, pricing unit (`per piece`, `per pair`, `per set`, `per kg`), Express and custom turnaround chips, active switch with confirm dialog sending **only** `{"isActive": ...}`, and destructive delete confirm dialogs (handling `DeleteResultDto.deleted == false` soft-deactivation when past orders reference an item, and blocking non-empty category deletion with a clear notice).
   - `CategoryFormScreen` & `ItemFormScreen`: full-screen `SingleChildScrollView` + `Column` forms with auto-slugification on new categories, business default turnaround hours hint (`GET /v1/admin/settings`), image upload + preview, rupee price & offer-price validation (`offer < regular`), unit chips (`PIECE`, `PAIR`, `SET`, `KG`), sort order, Express/Active toggles, and confirm-before-save dialogs.

4. **Promotions (`lib/features/promotions/`)**
   - `PromotionsScreen`: lists promotions with `Include referral reward codes` (`includeRewards`) filter chip, lifecycle `StatusChip` (`Live`, `Scheduled`, `Expired`, `Limit reached`, `Off`), `System rule` / `Personal reward` badges, discount & minimum-order summary, redemption usage, IST validity window, active toggle sending **only** `{"isActive": ...}` (so `REFERRAL` system promotions can be switched on/off), and Edit/Delete restricted to `PUBLIC` promotions.
   - `PromotionFormScreen`: full web-parity validation across every rule field (`code`, `title`, `description`, `PERCENT` vs `FLAT` value, `minOrder`, `maxDiscount` cap for `PERCENT`, `perCustomerLimit`, `maxRedemptions`, IST `validFrom` / `validTo` with date+time pickers, optional banner image, and `isActive`). Switching from `PERCENT` to `FLAT` explicitly sends `maxDiscountPaise: null` on update.

5. **Banners (`lib/features/banners/`)**
   - `BannersScreen` & `BannerFormScreen`: 16:9 banner preview cards sorted by `sortOrder`, required image upload + preview before save, optional caption/title (`≤ 120` chars), optional app-screen (`/offers`) or `https://` tap link, sort order, active toggle sending **only** `{"isActive": ...}` without resetting `sortOrder`, and destructive delete confirm dialog.

6. **Campaigns (`lib/features/campaigns/`)**
   - `CampaignsScreen` & `CampaignPhonePreview`: live lock-screen push preview (`9:41`, `IronDost · now`, live title, message, optional 2:1 image), title (`≤ 65`) and message (`≤ 240`) counters, tap-link presets (`/catalogue`, `/offers`, `/basket`, `/orders`, none, custom), four audience segments (`ALL`, `AREA` with comma-separated 6-digit PIN codes, `INACTIVE` with days since last order, `NEVER_ORDERED`), debounced `POST /v1/admin/campaigns/audience-count` showing reachable vs matching customers, test send (`POST /v1/admin/campaigns/test`), `Send now` vs `Schedule` (IST → UTC with `≥ 1 min` ahead check and `SCHEDULE_IN_PAST` handling), strong confirm dialog showing the reachable audience count (`Send to <reachable>`), idempotent `clientRequestId` UUID per distinct payload (plus dropped-connection duplicate-send warning), history list (`GET /v1/admin/campaigns`), and cancel scheduled campaign (`POST /v1/admin/campaigns/{id}/cancel`).

7. **Referrals (`lib/features/referrals/`)**
   - `ReferralsScreen`: status filter chips (`All`, `Pending`, `Qualified`, `Rewarded`, `Void`), 25-per-page list with `Load more`, tappable Referrer and Friend links to `CustomerDetailScreen`, tappable first-order link to `OrderDetailScreen` with `OrderStatusChip` and total in ₹, issued reward code & IST timestamps, and `Void` confirm dialog requiring a 3–300 character reason sent in the request body (`POST /v1/admin/referrals/{id}/void`).

---

## Files created and modified

### Created
- `apps/admin_app/lib/core/storefront_input.dart`
- `apps/admin_app/lib/features/photos/admin_image_uploader.dart`
- `apps/admin_app/lib/features/catalogue/catalogue_repository.dart`
- `apps/admin_app/lib/features/catalogue/catalogue_providers.dart`
- `apps/admin_app/lib/features/catalogue/category_form_screen.dart`
- `apps/admin_app/lib/features/catalogue/item_form_screen.dart`
- `apps/admin_app/lib/features/catalogue/catalogue_screen.dart`
- `apps/admin_app/lib/features/promotions/promotions_models.dart`
- `apps/admin_app/lib/features/promotions/promotions_repository.dart`
- `apps/admin_app/lib/features/promotions/promotions_providers.dart`
- `apps/admin_app/lib/features/promotions/promotion_form_screen.dart`
- `apps/admin_app/lib/features/promotions/promotions_screen.dart`
- `apps/admin_app/lib/features/banners/banners_repository.dart`
- `apps/admin_app/lib/features/banners/banners_providers.dart`
- `apps/admin_app/lib/features/banners/banner_form_screen.dart`
- `apps/admin_app/lib/features/banners/banners_screen.dart`
- `apps/admin_app/lib/features/campaigns/campaigns_models.dart`
- `apps/admin_app/lib/features/campaigns/campaigns_repository.dart`
- `apps/admin_app/lib/features/campaigns/campaigns_providers.dart`
- `apps/admin_app/lib/features/campaigns/campaign_phone_preview.dart`
- `apps/admin_app/lib/features/campaigns/campaigns_screen.dart`
- `apps/admin_app/lib/features/referrals/referrals_repository.dart`
- `apps/admin_app/lib/features/referrals/referrals_providers.dart`
- `apps/admin_app/lib/features/referrals/referrals_screen.dart`
- `apps/admin_app/test/catalogue_screen_test.dart`
- `apps/admin_app/test/promotions_screen_test.dart`
- `apps/admin_app/test/banners_screen_test.dart`
- `apps/admin_app/test/campaigns_screen_test.dart`
- `apps/admin_app/test/referrals_screen_test.dart`
- `apps/admin_app/test/storefront_real_provider_flow_test.dart`
- `apps/admin_app/test/storefront_rules_test.dart`
- `docs/gemini-tasks/G37-admin-storefront-notes.md`

### Modified
- `apps/admin_app/lib/features/photos/photo_picker.dart`
- `apps/admin_app/lib/l10n/app_en.arb`
- `apps/admin_app/lib/l10n/app_localizations.dart`
- `apps/admin_app/lib/l10n/app_localizations_en.dart`
- `apps/admin_app/lib/app/screens/admin_screens.dart`
- `apps/admin_app/lib/app/router.dart`
- `apps/admin_app/test/part_a_audit_fixes_test.dart`

*(No files under `apps/admin_app/lib/data/api/` or `apps/api/` were modified.)*

---

## TDD: Tests expected to fail on pre-G37 code and why

The six widget and flow test suites use **only pre-G37 imports** (`router.dart`, `admin_screens.dart`, `format.dart`, `api_client.dart`, `auth_repository.dart`, `photo_picker.dart`, `main.dart`, and `test_helpers.dart`) so they compile cleanly against the pre-G37 tree and fail RED:

1. `test/catalogue_screen_test.dart`: Navigates to `MoreSection.catalogue.path` (`/more/catalogue`). On pre-G37 code, `/more/catalogue` renders `MoreSectionScreen` ("Coming soon"), so `find.byKey(ValueKey('catalogue-category-cat-iron'))` fails with `findsNothing`.
2. `test/promotions_screen_test.dart`: Navigates to `MoreSection.promotions.path` (`/more/promotions`). On pre-G37 code, renders `MoreSectionScreen`, so `find.text('WELCOME20')` and `find.byKey(ValueKey('promotions-add-button'))` fail.
3. `test/banners_screen_test.dart`: Navigates to `MoreSection.banners.path` (`/more/banners`). On pre-G37 code, renders `MoreSectionScreen`, so `find.text('Free pickup above ₹300')` and `find.byKey(ValueKey('banners-add-button'))` fail.
4. `test/campaigns_screen_test.dart`: Navigates to `MoreSection.campaigns.path` (`/more/campaigns`). On pre-G37 code, no `POST /v1/admin/campaigns/audience-count` request is made (`expect(audienceRequests, isNotEmpty)` fails).
5. `test/referrals_screen_test.dart`: Navigates to `MoreSection.referrals.path` (`/more/referrals`). On pre-G37 code, no `GET /v1/admin/referrals` request is made (`expect(recordedStatuses.first, isNull)` fails on empty list).
6. `test/storefront_real_provider_flow_test.dart`: Signs in via dev sign-in, opens `More` → `more-catalogue`, and expects `Cotton Shirt` / `₹15` and `catalogue-item-edit-item-shirt`; fails on pre-G37 code because `more-catalogue` opens `MoreSectionScreen`.
7. `test/storefront_rules_test.dart`: Unit tests for the new pure helpers in `storefront_input.dart`, `campaigns_models.dart`, and `promotions_models.dart` (fails to compile before those modules exist).

---

## Web Admin Parity Checklist

### Shared Image Upload (`components/image-upload.tsx` + `lib/api/upload.ts`)
- Pick image from device library or camera (`image_picker`): **Done**
- Client-side allowed types (`JPEG`, `PNG`, `WebP`, `GIF`, `AVIF`) and `8 MB` limit: **Done**
- Multipart upload to `POST /v1/admin/uploads/images` with `purpose` (`catalog` / `promotion` / `banner`): **Done**
- Preview image shown before saving + Replace / Remove: **Done**
- `"Paste a link instead"` (`https://` or `/uploads/...` validation): **Done**

### Catalogue and Prices (`(app)/catalog/`)
- Categories list with items grouped inside each category (`GET /v1/admin/catalog`), sorted by `sortOrder`: **Done**
- Add / edit category (`name`, auto-`slug`, optional image, optional custom `turnaroundHours` with default settings hint, `sortOrder`, `expressAllowed`, `isActive`): **Done**
- Delete empty category with destructive confirm; block non-empty category deletion with guidance: **Done**
- Add / edit item (`categoryId`, `name`, `description`, `unit` `PIECE`/`PAIR`/`SET`/`KG`, `pricePaise` in ₹, optional `offerPricePaise` in ₹ `< pricePaise`, optional image, `sortOrder`, `isActive`): **Done**
- Quick item active toggle sending only `{"isActive": ...}` with confirm: **Done**
- Delete item with destructive confirm + soft-deactivation message when `deleted == false`: **Done**

### Promotions (`(app)/promotions/`)
- List promotions (`GET /v1/admin/promotions`) with `includeRewards` toggle: **Done**
- Lifecycle badges (`Live`, `Scheduled`, `Expired`, `Limit reached`, `Off`) and `System rule` / `Personal reward` badges: **Done**
- Active toggle on both public and system (`REFERRAL`) promotions sending only `{"isActive": ...}` with confirm: **Done**
- Hide Edit and Delete on non-`PUBLIC` promotions: **Done**
- Add / edit promotion with all rule fields (`code`, `title`, `description`, `PERCENT`/`FLAT`, `discountValue`, `minOrder`, `maxDiscount` cap for `PERCENT`, `perCustomerLimit`, `maxRedemptions`, IST `validFrom` / `validTo` with pickers, `imageUrl`, `isActive`) and web-parity field errors: **Done**
- Delete promotion with destructive confirm + soft-deactivation notice when `deleted == false`: **Done**

### Banners (`(app)/banners/`)
- List banners (`GET /v1/admin/banners`) sorted by `sortOrder` with 16:9 image preview, title, tap target, status chip, and sort badge: **Done**
- Add / edit banner (`imageUrl` required via upload or `https://` link, optional `title`, optional `linkUrl`, `sortOrder`, `isActive`) with confirm: **Done**
- Active toggle sending only `{"isActive": ...}` without resetting `sortOrder`: **Done**
- Delete banner with destructive confirm: **Done**
- Banner dates: **Left out (intentionally)** — neither `BannerDto` / `CreateBannerDto` / `UpdateBannerDto` in `apps/api/src/banners/banners.controller.ts` nor `apps/admin/src/app/(app)/banners/_components/banner-dialog.tsx` has date fields, and NestJS runs `ValidationPipe({ whitelist: true, forbidNonWhitelisted: true })`, which rejects unknown fields with `400 Bad Request`.

### Campaigns (`(app)/campaigns/`)
- Compose push notification (`title` ≤ 65, `body` ≤ 240, optional image upload with `purpose="promotion"`, tap-link presets + custom app/https link): **Done**
- Live phone lock-screen preview (`9:41`, `IronDost · now`, live title, body, and image): **Done**
- Audience selector (`ALL`, `AREA` with 6-digit PINs, `INACTIVE` with days, `NEVER_ORDERED`) + debounced `POST /v1/admin/campaigns/audience-count` display: **Done**
- Send test to one customer phone (`POST /v1/admin/campaigns/test`) with delivered / no-device / refused feedback: **Done**
- `Send now` vs `Schedule` (IST input converted to UTC, `≥ 1 min` ahead check, `SCHEDULE_IN_PAST` handling): **Done**
- Strong confirm dialog displaying the reachable audience count (`Send to <count>`) + idempotent `clientRequestId` UUID + dropped-connection duplicate-send warning: **Done**
- Sent & scheduled history list (`GET /v1/admin/campaigns`) with delivery stats + cancel `SCHEDULED` campaign (`POST /v1/admin/campaigns/{id}/cancel`): **Done**
- Automatic 5-second background timer polling on history: **Left out (replaced by pull-to-refresh + automatic refresh after send/cancel)** so open mobile screens and widget tests (`pumpAndSettle`) do not keep a periodic timer running indefinitely.

### Referrals (`(app)/referrals/`)
- Paged referrals list (`GET /v1/admin/referrals`, 25 per page) with status filter (`All`, `Pending`, `Qualified`, `Rewarded`, `Void`) and `Load more`: **Done**
- Referrer & Friend customer detail links, First-order detail link with `OrderStatusChip` and rupee total, reward code, and IST timestamps: **Done**
- Void referral (`POST /v1/admin/referrals/{id}/void`) with destructive confirm **and required 3–300 character reason** sent to the API: **Done**

---

## Anything unsure / notes for Claude review

1. **Two targeted `dioProvider` uses (documented exceptions)**:
   - **`POST /v1/admin/uploads/images` (`AdminImageUploadField`)**: Uses `dioProvider` with `FormData` + `MultipartFile.fromBytes`, `CancelToken`, and `onSendProgress` (matching `PhotoUploadController` and the allowed exception in the G37 brief) because the generated Retrofit method `uploadsControllerUploadImage` requires a `dart:io File` and exposes neither upload progress nor cancellation.
   - **`POST /v1/admin/referrals/{id}/void` (`ReferralsRepository.voidReferral`)**: The brief specifies *"Every reason or note the UI asks for must reach the API"*, *"void a referral (`POST /referrals/{id}/void`) with a reason and a confirm"*, and *"Referrals: filter query; void needs a reason and sends it"*. In the checked-in generated client (`openapi_client.g.dart`), `adminReferralsControllerVoid({required String id})` currently takes no body parameter (hardcoding `_data = null`) because `AdminReferralsController.void` in `apps/api/src/referrals/referrals.controller.ts` has no `@Body()` parameter yet. Rather than editing `apps/api` or `lib/data/api/`, `ReferralsRepository.voidReferral` posts `{"reason": trimmed}` via `dioProvider` (which NestJS accepts with `200 OK` since `void()` has no `@Body()` validator). If `apps/api/src/referrals` later adds an optional `@Body() dto: VoidReferralDto { reason?: string }` to record the reason in `audit.log` and regenerates `lib/data/api/`, `voidReferral` can switch to `_api.openapi.adminReferralsControllerVoid`.
2. **Generated `Update*Dto` non-nullable defaults**:
   - `swagger_parser` generated non-nullable fields with defaults on `UpdateCategoryDto`, `UpdateItemDto` (`unit = ItemUnit.piece`, `sortOrder = 0`, `isActive = true`), `UpdatePromotionDto` (`minOrderPaise = 0`, `isActive = true`), and `UpdateBannerDto` (`sortOrder = 0`, `isActive = true`), and omitted `null` entries in `.g.dart`. Subclassing those DTOs in each repository and overriding `toJson()` keeps every call going through `_api.openapi.*` without modifying `lib/data/api/`, while ensuring active toggles send **only** `{"isActive": ...}` (required by the backend for `REFERRAL` system promotions and preventing `sortOrder`/`unit` clobbering) and full edits explicitly clear nullable fields (`null`).
3. **Checked-in localization files**:
   - Updated `lib/l10n/app_en.arb`, `lib/l10n/app_localizations.dart`, and `lib/l10n/app_localizations_en.dart` in lockstep; running `flutter gen-l10n` will regenerate the identical localization getters/methods cleanly.
4. **No shell access**:
   - Could not run `flutter gen-l10n`, `flutter analyze`, `flutter test`, or the simulator directly; audited all new and modified files manually against `analysis_options.yaml` (`strict-casts`, `strict-raw-types`, `prefer_single_quotes`, `prefer_const_constructors`, `prefer_final_locals`, `unawaited_futures`, `always_declare_return_types`, `avoid_dynamic_calls`).

## Skills used

- `incremental-implementation` (`/Users/kalyan/.claude/skills/incremental-implementation/SKILL.md`)
- `test-driven-development` (`/Users/kalyan/.claude/skills/test-driven-development/SKILL.md`)
- `code-review-and-quality` (`/Users/kalyan/.claude/skills/code-review-and-quality/SKILL.md`)
- `code-simplification` (`/Users/kalyan/.claude/skills/code-simplification/SKILL.md`)
- `debugging-and-error-recovery` (`/Users/kalyan/.claude/skills/debugging-and-error-recovery/SKILL.md`)
- `security-and-hardening` (`/Users/kalyan/.claude/skills/security-and-hardening/SKILL.md`)
- `doubt-driven-development` (`/Users/kalyan/.claude/skills/doubt-driven-development/SKILL.md`)
- `frontend-ui-engineering` (`/Users/kalyan/.claude/skills/frontend-ui-engineering/SKILL.md`)
- `performance-optimization` (`/Users/kalyan/.claude/skills/performance-optimization/SKILL.md`)
- `ui-typography` (`/Users/kalyan/.agents/skills/ui-typography/SKILL.md`)
- `full-output-enforcement` (`/Users/kalyan/.agents/skills/full-output-enforcement/SKILL.md`)

---

## Claude review (10 Dec)

**Result:** merged after one round of fixes by Claude. Gemini's first two runs hit the Gemini quota and produced nothing; the run after the quota reset produced the full task. `flutter analyze` was clean on the first run. It uses only the generated client, plus the allowed multipart upload. No personal data or campaign text is logged. Red check: all 7 new test files failed on the old code (the new code was missing). Now 139 tests pass.

**Code checks:**
- ₹→paise uses whole-number maths only (no floating point).
- Campaign send shows the reach count in the confirm.
- Schedule input is IST and is sent to the API as UTC.
- Each send has a request ID, so a retry cannot send twice.
- Delete asks for a stronger confirm, and an item that is in use is switched off instead of deleted, as the API does.

**Simulator (iPhone 17, local API):**
- Catalogue: categories, items with images, ₹ prices, switches, and the edit form.
- Promotions: the system referral rule shows only a switch; expired codes are marked.
- Banners: list, switch, edit and delete.
- Campaigns: live lock-screen preview, real audience count ("1 of 32"), and Send blocked until required fields are filled.
- Referrals: filter chips and the empty state.

**Fixed by Claude:**
- **Promotion Edit/Delete row overflowed by 30 px on a phone.** This was a real layout bug, caught by the test. The row now wraps and the buttons stay right-aligned. The button says "Edit" (the form title stays "Edit promotion").
- **Catalogue title cut to "Catalo…".** Two text buttons crowded the top bar. The top "Add item" repeated the one inside each category, so I removed it, and "Add category" is now an icon button with a tooltip and screen-reader label.
- **3 failing tests, all test-only:**
  - The router test still expected the old placeholder for the five new screens.
  - The referrals test tapped a filter chip that was off-screen in the sideways-scrolling row; it now scrolls the chip into view first.
  - The catalogue test's fake server tried to change a list that cannot be changed, so the delete failed inside the fake. The app was correct to show an error.

**Not checked on the simulator:** uploading an image, sending a test push, sending or scheduling for real, and voiding a referral (no referrals locally). The widget tests cover these. Banner images don't show locally only because the local data points at port 4000.
