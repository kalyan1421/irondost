# G5 notes: Popular prices shows the real service and photo

Gemini (gemini-4-carbon-high) did step 1 and then stopped on an account-wide quota error (2 Dec, 19:10). The owner chose to have Claude finish the rest the same evening so the 2.3.1 Shorebird builds could include it.

## Changes
- `lib/design/widgets/item_photo.dart` (Gemini): shared `ItemPhoto`. The item's catalogue photo, or its old drawing while loading, on error, or when there is no photo.
- `lib/features/catalogue/item_row.dart` (Gemini, imports fixed by Claude): the price list uses `ItemPhoto`; the private `_Thumb` is gone.
- `lib/features/basket/basket_screen.dart` (Claude): basket lines show the item photo instead of the drawing.
- `lib/features/home/home_screen.dart` (Claude): Popular prices picks one item per service in the admin's order, using preferred words by slug (`_popularWords`), and labels each card with its own service name instead of "Laundry". Tapping a card opens booking on that service.
- Tests (Claude): Popular prices order, labels and tap, in `home_screen_test.dart`; basket photo, in `basket_screen_test.dart`; `ItemPhoto` fallback and size, in `test/design/item_photo_test.dart`.

## Check on a phone
- Home → Popular prices shows Wash & Fold, Dry Cleaning, Wash & Iron and Home & Bulky cards with photos and their own names.
- Tapping the Dry Cleaning card opens the price list on Dry Cleaning.
- The basket shows the same photos as the price list.
