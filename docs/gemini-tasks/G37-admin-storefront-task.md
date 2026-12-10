# G37 — IronDost Admin app: Catalogue and prices, Promotions, Banners, Campaigns, Referrals

You are working in a git worktree of the IronDost monorepo. Edit files **only inside this worktree**. You cannot run shell commands: Claude runs `flutter pub get`, `gen-l10n`, `analyze`, `test` and the simulator afterwards, so write code that compiles the first time, and put anything you could not check in the notes file.

**This task is test-first (TDD).** Write each test before its code, and list in the notes the tests that fail on the current code and why.

Read first:
- `docs/2026-12-09-team-app-spec.md`, and the G33–G36 notes in `docs/gemini-tasks/`, **especially each "Claude review" section**. G36 was clean on the first try; keep doing what it did:
  - Use only design names that exist in `lib/design/` and helpers in `lib/core/` (check before you use one).
  - Use only the generated client (`ref.watch(apiProvider).openapi.<method>`), never raw `Dio`. The one allowed exception is the image upload below, if the generated client cannot send multipart. Say so in the notes.
  - Every reason or note the UI asks for must reach the API.
  - **Tests:** list screens with many rows call `useTallPhoneView(tester)` from `test/test_helpers.dart` (the default 800×600 test window does not build later rows). Clear a snack bar before tapping something under it.
  - The app already closes the keyboard on a tap outside a field (`core/dismiss_keyboard.dart`). Don't add your own.
- `apps/admin_app/lib/` as it is now: `app/router.dart` (`MoreSection`: catalogue, promotions, banners, campaigns, referrals are placeholders), `app/screens/admin_screens.dart`, `features/customers` and `features/issues` (G36 list and detail patterns to copy), `features/photos/photo_upload_controller.dart` (how photos are picked and uploaded today), `core/`, `design/`.
- **Parity source (web admin)**. Every control on these screens is in scope:
  - `apps/admin/src/app/(app)/catalog/page.tsx` + `_components/category-card.tsx`, `category-dialog.tsx`, `item-dialog.tsx`: categories and items (`GET /v1/admin/catalog`), add, edit and delete category and item, prices in ₹ (stored in paise), unit, active toggle, sort order, item image.
  - `apps/admin/src/app/(app)/promotions/page.tsx` + `_components/promotion-dialog.tsx`, `promotion-meta.tsx`: list, add, edit, delete, active toggle, every rule field the dialog has (code, type, value, minimum order, dates, limits).
  - `apps/admin/src/app/(app)/banners/page.tsx` + `_components/banner-dialog.tsx`, `banner-image.tsx`: list with image preview, add, edit, delete, active, sort order, link target, dates.
  - `apps/admin/src/app/(app)/campaigns/page.tsx` + `_components/compose.tsx`, `phone-preview.tsx`, `history.tsx`: compose a push campaign (title, body, audience, schedule), audience count (`POST /campaigns/audience-count`), send a test to yourself (`POST /campaigns/test`), send or schedule with a **strong confirm that shows the audience count**, history list, cancel a scheduled one.
  - `apps/admin/src/app/(app)/referrals/page.tsx`: list with filters and paging; void a referral (`POST /referrals/{id}/void`) with a reason and a confirm.
  - **Image upload:** `apps/admin/src/components/image-upload.tsx` and `apps/admin/src/lib/api/upload.ts` (`POST /v1/admin/uploads/images` with a purpose, type and size limits). Reuse `image_picker` as the pickup photos do. Show the uploaded image before saving.
- Generated client `lib/data/api/` (**never edit**).
- Skills index `~/.gemini/skills/INDEX.md`: Flutter/Riverpod, testing, accessibility, forms.

## Build
1. Replace the five placeholder More sections with real screens: list → add/edit (full-screen form or dialog) under `/more/<slug>/...`.
2. A shared image picker + uploader widget used by catalogue items and banners.
3. Campaign compose with a live phone-style preview of the push, audience count, test send, confirm and send.

## Rules
- English only, every string in `lib/l10n/app_en.arb`. Design tokens and widgets only. Touch targets ≥ 48 pt.
- Money in paise from the API, entered and shown as ₹ (no paise typing for the user; convert carefully, no floating-point rounding errors).
- Every action that changes something customers see (price, promotion, banner, campaign send) has a confirm, the API error shown on failure, and a refresh after. Delete needs a stronger confirm.
- Never log phone numbers, names, addresses or campaign text. No partner features. No AI features (no AI-written campaign text).
- Small files: `lib/features/catalogue/`, `lib/features/promotions/`, `lib/features/banners/`, `lib/features/campaigns/`, `lib/features/referrals/`, shared upload in `lib/features/photos/` or `lib/core/`.

## Tests (write first)
- Catalogue: list groups items by category; add/edit item sends the right body with ₹→paise (e.g. ₹25.50 → 2550); delete needs a confirm; active toggle sends only that field.
- Promotions: each field validates as the web does; add and edit send the right bodies.
- Banners: image upload then save sends the uploaded key/URL; sort order and active.
- Campaigns: audience count is fetched and shown; test send posts; send needs a confirm that shows the count; schedule sends the right time (IST); cancel a scheduled one.
- Referrals: filter query; void needs a reason and sends it.
- One real-provider test: dev sign-in → More → Catalogue → edit an item price → saved.
- All existing tests keep passing.

## Done means
Code and tests, plus notes in `docs/gemini-tasks/G37-admin-storefront-notes.md`: what you built, the file list, the tests expected to fail on the old code, a parity checklist (each web control: done / left out and why), anything unsure, and a "Skills used" line.
