# Task G5: Popular prices shows the real service and photo (`apps/customer`)

Branch `gemini/popular-prices`, worktree `Code/irondost-g5`. Coder: Gemini. Reviewer: Claude. Ships in 2.3.1 (before it is uploaded).

Why: on Home, the "Popular prices" row labels every item "Laundry". Since the December rate card, `isLaundry` (`lib/features/catalogue/laundry.dart`) matches both Wash & Fold and Wash & Iron, so the label hides the real service. All four items come from washing services, so Dry Cleaning (a service the owner wants to lead with) never shows. The row and the basket also draw old flat illustrations (`ServiceArt.match(item.name)`), while the price list shows the new item photos (`item.imageUrl`).

## Rules (read carefully)
- Edit files ONLY inside this worktree, and only under `apps/customer/` plus your notes file in `docs/gemini-tasks/`. You cannot run shell commands; Claude runs `flutter analyze` and `flutter test` afterwards.
- Flutter 3 / Dart 3.13, Riverpod 3. Follow the existing style: small changes, `///` doc comments that say *why*, no new packages.
- Keep every existing test passing (905). Update tests only where this task changes behaviour; add the tests listed below.
- No new user-facing strings are needed. Service and item names come from the server.
- Do not change `isLaundry` or `laundryCategoryOf`: booking still opens on the first laundry service.
- Brand name is "IronDost" only.

## Live price list (for reference; the code must not hard-code names or prices)
Services in order: Wash & Fold (`wash-and-fold`), Dry Cleaning (`dry-cleaning`), Wash & Iron (`wash-and-iron`), Home & Bulky (`home-and-bulky`), Ironing (`ironing`). Example items: Wash & Fold "Shirt / T-shirt / Kurta" ₹25; Dry Cleaning "Saree, silk / pattu" ₹250, "Suit (2 piece)" ₹330; Wash & Iron "Bedsheet (single)" ₹55; Home & Bulky "Blanket (single)" ₹280.

## Changes required

> **Resume note (2 Dec, 19:15):** an earlier run stopped on a quota error after step 1. `lib/design/widgets/item_photo.dart` exists and `item_row.dart` already uses it. Check that step 1 matches the brief, fix it if not, then do steps 2–5.

### 1. One shared item photo widget (new `lib/design/widgets/item_photo.dart`)
Move `_Thumb` out of `lib/features/catalogue/item_row.dart` into a public `ItemPhoto` widget:
- `const ItemPhoto({required String name, String? url, double size = IdSize.thumb})`.
- With a `url`: `Image.network` with `fit: BoxFit.cover`, `cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round()`, and the fallback below while loading or on error.
- Without a `url` (or on error): the old drawing, `ServiceArtImage(ServiceArt.match(name), size: size * 0.8)` centred, instead of the plain shirt icon used today.
- Same rounded `surfaceSoft` box and `ExcludeSemantics` as `_Thumb` today.
- `item_row.dart` uses `ItemPhoto` (always shown now, since it has a fallback).

### 2. Basket uses the photo (`lib/features/basket/basket_screen.dart`)
- Add `String? imageUrl` to `_Line`. Fill it from the catalogue item (`item.imageUrl`) when the item is in the price list, else null.
- Replace both `ServiceArtTile(ServiceArt.match(line.name), size: 52)` with `ItemPhoto(name: line.name, url: line.imageUrl, size: 52)`.

### 3. Popular prices: one item per service, labelled with the service (`lib/features/home/home_screen.dart`)
Rewrite `_popularItems` and the `serviceOf` map in `_PopularPrices`:
- Take the active services in the server's order and walk them in order until four items are picked: at most **one item per service**.
- For each service, pick the first item whose name contains (case-insensitive) the first matching keyword from a preference list chosen by the service slug, else the service's first item:
  - `wash-and-fold`: `['shirt']`
  - `dry-cleaning`: `['silk', 'saree', 'suit']`
  - `wash-and-iron`: `['bedsheet', 'shirt']`
  - `home-and-bulky`: `['blanket', 'quilt']`
  - `ironing`: `['saree', 'shirt']`
  - any other slug: `[]` (first item)
  Keep the map in one `const` near `_popularItems`, with a `///` comment saying why (show the range across services, not four shirts).
- The label under each card is the item's own **service name** (`category.name`). Remove the `homeScreenLaundry` use here. If that string is then unused anywhere, leave it in the `.arb` files anyway.
- The card picture is `ItemPhoto(name: item.name, url: item.imageUrl, size: 52)` instead of `ServiceArtImage(ServiceArt.match(item.name), size: 52)`.
- Tapping a card opens booking on that item's service: `startBooking(context, ref, service: <slug of its service>)`. Today the cards and "Full rate card" all call `startBooking(context, ref)`; keep "Full rate card" as it is.
- The screen-reader label keeps the pattern `'<item>, <price>, <service>'`.

### 4. Tests
- `test/features/home_screen_test.dart`: with a fake price list of the five services above (two or three items each, using the `home-and-bulky` etc. slugs), Popular prices shows exactly four cards, one each from Wash & Fold, Dry Cleaning, Wash & Iron and Home & Bulky, in that order; each card's label is its service name; "Laundry" does not appear; the Dry Cleaning card is the silk saree when one exists. Tapping the Dry Cleaning card opens booking on `dry-cleaning` (follow how existing tests check navigation).
- New `test/design/item_photo_test.dart`: with a null url it shows the `ServiceArtImage` fallback; with a url it builds an `Image` (no network needed in tests: check the widget type).
- `test/features/basket_screen_test.dart`: the basket line for an item with an `imageUrl` shows an `ItemPhoto` with that url.
- Update any existing test that expected `ServiceArtTile` in the basket or the "Laundry" label in Popular prices.

### 5. Notes
Write `docs/gemini-tasks/G5-popular-prices-notes.md`: what you changed, file by file, and anything Claude should check on a phone.

## Done when
`flutter analyze` is clean, all tests pass, the hard-coded string scanner reports 0, the design-token lint passes, and Home's Popular prices shows four different services with their own names and photos.
