# Task G14: Home refresh — service order, Dry Cleaning pictures, new bottom section and tab bar (`apps/customer`)

Branch `gemini/home-refresh`, worktree `Code/irondost-g14` (based on `feat/guest-browsing`, app 2.4.1+112). Coder: Gemini. Reviewer: Claude. Dart only, no native change, so it can ship as a Shorebird patch.

Owner request, 5 Dec 2026: put Dry Cleaning first, then Wash & Iron, then Wash & Fold, then Ironing; show a saree and a suit on the Dry Cleaning card; make the bottom of Home (How it works, `#FreshAtYourDoor`, "Made for Hyderabad homes", the tab bar) cleaner and more distinctive.

## Read first
- `lib/features/home/home_screen.dart`: `_ServiceTiles` (~857), `_Tile`, `_TileArt` (bottom of file), `_DoorstepBanner` (~1236), `_HowItWorksCard` (~1299), `_TagLine` + `_footerArt` (~1384), and the `ListView` children in `HomeScreen.build`.
- `lib/features/home/how_it_works.dart` (`showHowItWorks`), `lib/features/catalogue/booking_entry.dart` (`startBooking`).
- `lib/features/shell/app_shell.dart`: `PillNav`, `_PillTab`.
- Design tokens: `lib/design/theme.dart`, `lib/design/tokens.g.dart` (`IdSpace`, `IdRadius`, `IdSize`, `context.colors`, `context.text`, `context.shadows`). Assets: `assets/services/saree-3d.png`, `assets/services/dry-cleaning-3d.png`, `assets/brand/irondost-wordmark.png`, `assets/brand/irondost-wordmark-reverse.png`.
- Tests: `test/features/home_screen_test.dart`, `test/goldens/home_golden_test.dart`, `test/goldens/home_compact_golden_test.dart`, any test that finds the tab bar (`grep -rn PillNav test`).

## 1. Service order
Two columns, read left→right, top→bottom:
- Row 1 (tall tiles, `minHeight: 196`): **Dry Cleaning** (left) | **Wash & Iron** (right).
- Row 2 (`minHeight: 140`): **Wash & Fold** (left) | **Ironing** (right).
- The wide Home & Bulky tile stays under them, unchanged.
Keep each tile's eyebrow/title/detail and tap target as today (Wash & Fold keeps the "Offers on" eyebrow logic). Wash & Iron uses `assets/services/wash-and-iron-3d.png` at the bigger art size. Update the class doc comment ("Dry Cleaning and Wash & Iron lead (5 Dec 2026)…").

## 2. Dry Cleaning card: saree + suit
Show **two** renders on the Dry Cleaning tile: `saree-3d.png` and `dry-cleaning-3d.png` (the existing suit). Saree sits slightly behind and to the left, suit in front on the right, overlapping by about a third, both breaking out of the bottom-right corner like today (keep within `_Tile._bleed`). Give `_Tile` an optional `renders: List<String>` (and `_TileArt` a two-image variant); one-image tiles are unchanged. Both images decorative (`ExcludeSemantics`), `cacheWidth` set, same `errorBuilder` fallback. The eyebrow "Sarees & suits" stays. Text must never sit under the pictures: if the title/detail would collide at 200% text, the card grows (existing `minHeight` approach).

## 3. New bottom of Home (replaces `_DoorstepBanner`, `_HowItWorksCard`, `_TagLine`)
Remove those three widgets and `_footerArt`. Add two:

**`_PromiseCard`** — one dark card (`c.royalDeeper`, `IdRadius.banner`, no border, `context.shadows.soft`):
- Top: "Doorstep laundry" in `c.sun` (titleLg, w700) and under it "Price shown first" in white (existing l10n keys `homeScreenDoorstepLaundry`, `homeScreenPriceShownFirst`; no italic).
- Middle: a **route** — three stops on one horizontal dashed line (draw with a small `CustomPainter`, white at 35% alpha, dash 5/5). Each stop: a 36 px circle with a 2 px `c.sun` ring and the step number (1, 2, 3) in white, the existing Lucide icon (smartphone, truck, house) small under it, and the label under that (existing keys `homeScreenStepBook`, `homeScreenStepPickUp`, `homeScreenStepDelivered`) in white `labelSm` w600, centred, max 2 lines. The line runs through the circle centres, behind them.
- Bottom row: left a text button "How it works" + chevron (white, opens `showHowItWorks`), right a pill button "Book a pickup" (`c.sun` fill, `c.royalDeeper` text, `IdRadius.pill`, min height `IdSize.touchTarget`, calls `startBooking(context, ref)`). Add l10n key `homeScreenBookPickup` ("Book a pickup" / Telugu "పికప్ బుక్ చేయండి", mark `x-needs-review` the way other new Telugu keys are marked).
- Semantics: the card is not one big button any more; the two buttons are separate controls, the route is read as "1, Book in the app. 2, … 3, …".

**`_SignOff`** — calm footer, no line art, centred:
- The IronDost wordmark (`irondost-wordmark.png`, or `-reverse` in dark mode) at height 20, 60% opacity, `ExcludeSemantics`.
- `IdSpace.s3` gap, then one muted caption line with a `mapPin` icon: "Made for Hyderabad homes · Pickups around LB Nagar" built from the two existing keys joined with " · " (wrap to two lines on small screens, centred).
- `IdSpace.s3` gap, then a small chip `#FreshAtYourDoor` (`c.primarySoft` fill, `c.primary` text, `labelSm` w700, `IdRadius.pill`, padding 6×12), `ExcludeSemantics` (brand hashtag, keep the `// l10n-ignore` comment).
- Vertical padding `IdSpace.s6` top, `IdSpace.s4` bottom.
Home list ends: `… _PopularPrices(), _Spaced(_PromiseCard()), _Spaced(_SignOff())`.

## 4. Tab bar (`PillNav` / `_PillTab`)
Same size, same four tabs, same badge, same routing. New look:
- Bar: `c.surface`, `IdRadius.pill`, soft shadow as today, 1 px `c.border` hairline in dark mode.
- Selected tab: **solid `c.primary` pill**, white icon and white label (w700). Unselected: `c.textMuted` icon and label (w500), no fill.
- Animate the selected pill's colour with `AnimatedContainer` (200 ms, `Curves.easeOut`); respect `MediaQuery.disableAnimations` (duration zero).
- Keep the basket count badge readable on the solid pill (white badge with `c.primary` text when the Basket tab is selected; `c.primary` badge otherwise).
- Contrast: white on `c.primary` must pass 4.5:1 in light and dark (check `theme.dart` values; if dark `primary` is too light, use `c.royal` for the dark-mode pill).

## Rules
- Work only in this worktree. No new packages. Use tokens, not raw colours (the `// token-ignore:` escape is only for a real one-off, with a reason).
- Strings in both `lib/l10n/app_en.arb` and `lib/l10n/app_te.arb`; don't edit the generated `app_localizations*.dart` (Claude runs `flutter gen-l10n`).
- Keep Telugu and 200% text working: no fixed heights that clip text.
- Update tests: `home_screen_test.dart` (tile order: Dry Cleaning finder comes before Wash & Iron, which comes before Wash & Fold, then Ironing; Book a pickup calls the booking entry; How it works opens the sheet), and leave golden images to Claude (he regenerates them), but update golden test code if a finder changes.
- Write notes to `docs/gemini-tasks/G14-home-refresh-notes.md`: what you changed, anything you were unsure of, and a "Skills used" line.
