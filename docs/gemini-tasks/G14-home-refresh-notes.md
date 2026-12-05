# G14 notes (implemented by Claude; Gemini quota was out)

- Service tiles: Dry Cleaning | Wash & Iron (tall, 196), then Wash & Fold | Ironing (140). Home & Bulky unchanged.
- Dry Cleaning shows saree (behind, left, 0.9x) and suit (front, right) via `_Tile.renders` / `_TileArt` pair.
- `_DoorstepBanner`, `_HowItWorksCard`, `_TagLine`, `_footerArt` removed (and the now-unused flutter_svg import). Added `_PromiseCard` (route with dashed `_DashedLinePainter`, How it works + Book a pickup) and `_SignOff`.
- The bottom button row is a `Wrap`, so it drops to two lines in Telugu / large text instead of overflowing.
- Tab bar: solid primary pill, white icon and label; dark mode uses `c.royal` for the pill (dark `primary` is light blue, white on it fails 4.5:1). Hairline border only in dark mode. 200 ms `AnimatedContainer`, zero when animations are disabled. Badge is white with pill-coloured text on the selected Basket tab.
- l10n: new `homeScreenBookPickup`; English `homeScreenDoorstepLaundry` is now "Doorstep laundry" (was all caps) and `homeScreenPriceShownFirst` is "Price shown first" (was "@ price shown first!"), as the brief specified. Telugu strings for those two unchanged. There is no `x-needs-review` marker convention in the arb files, so the new Telugu string is unmarked: please have it reviewed.
- Unused now: `homeScreenDoorstepSemantics`, `homeScreenOpensExplanation` (left in the arb files).
- Tests: home_screen_test order/pair test and a new promise card test; home and home_compact goldens regenerated.
- Formatting: `dart format` reflowed all of home_screen.dart, app_shell.dart and home_screen_test.dart (they were not formatted before), so the diff is large.

Skills used: none beyond the repo conventions.
