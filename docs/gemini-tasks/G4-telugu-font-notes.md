# Task G4 Notes: Bundle Noto Sans Telugu (`apps/customer`)

## Files changed

### 1. `apps/customer/pubspec.yaml`
- Added the `Noto Sans Telugu` family under `flutter: fonts:` immediately after `Geist Mono`, registering:
  - `assets/fonts/NotoSansTelugu-Regular.ttf` (`weight: 400`)
  - `assets/fonts/NotoSansTelugu-Medium.ttf` (`weight: 500`)
  - `assets/fonts/NotoSansTelugu-SemiBold.ttf` (`weight: 600`)
- Left all existing font families (`Junction`, `Figtree`, `Geist Mono`), assets, and dependencies untouched.

### 2. `apps/customer/lib/design/theme.dart`
- Added the public constant above `plainFont`:
  ```dart
  /// Fallback font for Telugu letters, since the app's Latin fonts (Figtree, Junction, Geist Mono) have none.
  const teluguFontFamily = 'Noto Sans Telugu'; // l10n-ignore: font name
  ```
- Updated `plainFont` so `fontFamilyFallback` is `const ['Figtree', teluguFontFamily]` (single line with `// l10n-ignore: font name` so `tool/hardcoded_strings.dart` continues to report 0), keeping `'Figtree'` first so `₹` and Latin glyphs in `Junction` headings still resolve from `Figtree` while Telugu glyphs resolve from `Noto Sans Telugu`.
- Updated the comment above `fontFamilyFallback` to describe both fallbacks. Left `fontFamily` and everything else in `buildTheme` untouched so English rendering is unchanged.

### 3. `apps/customer/test/design/telugu_font_test.dart` (new)
- **Test 1 (`IdTextStyles.of`)**: Checks every style on `IdTextStyles.of(colors, plainFont)` (plus `pageTitle` and `orderIdLg` from `IdTextStylesExtra`) in both `IdColors.light` and `IdColors.dark` to verify `fontFamilyFallback` contains `teluguFontFamily` with `'Figtree'` strictly before it.
- **Test 2 (`buildTheme` `textTheme`)**: Inspects `buildTheme(Brightness.light, font: plainFont).textTheme` and verifies all 12 styles configured with the app's bundled font families (`headlineLarge` through `labelSmall`) fall back to `teluguFontFamily`.
  - *Note on `display*` slots*: `buildTheme` leaves `displayLarge`, `displayMedium`, and `displaySmall` unset on `TextTheme(...)`, and Flutter's `ThemeData` merges `Typography.material2021` (`blackMountainView` / `blackCupertino`), which sets `fontFamily` to `'Roboto'` on Android or `'CupertinoSystemDisplay'` on macOS with `fontFamilyFallback: null`. Filtering to styles that set an `IdFont` family (`asserting hasLength(12)`) tests every app-configured `textTheme` style while keeping `buildTheme` untouched per spec.
- **Test 3 (`pubspec.yaml` and font files)**: Reads `pubspec.yaml` via `File('pubspec.yaml').readAsStringSync()`, asserts `family: Noto Sans Telugu` and all three `asset:` paths are present, and verifies each `.ttf` file exists on disk and is larger than 100 KB (`100 * 1024` bytes).

### 4. `docs/telugu-review.md`
- Updated line 29 to note that from 2.4 the app bundles Noto Sans Telugu (Regular, Medium, SemiBold) for Telugu glyphs and that bold Telugu shows as SemiBold.
- Left line 21 (the PDF receipt has no bundled Telugu font) untouched.

## What to check on a real phone

1. **700 → 600 weight pairing in mixed-script headings**: `display`, `headline`, and `titleLg` request `FontWeight.w700`. English numbers, `₹`, and brand words (`IronDost`) render at 700 in `Figtree` / `Junction`, while adjacent Telugu words render at 600 in `NotoSansTelugu-SemiBold`. Verify the optical weight balance looks natural on screen titles, Home promo banners, and order totals.
2. **Vertical clipping on stacked Telugu vowel signs and vattulu**: `IdTextStyles` sets explicit line heights (`spec.lineHeight / spec.size`) with `TextLeadingDistribution.even`. Telugu vowel signs above the headstroke and subscript vattulu (e.g., `త్తు`, `ష్ట్ర`, `ల్లీ`) reach higher/lower than Latin glyphs. Check single-line `maxLines: 1` elements—bottom navigation labels, chips, eyebrows, buttons, and app bar titles—at both 1.0× and 1.3× system font scale to confirm nothing clips at the top or bottom.
3. **Tight horizontal spots flagged in `docs/telugu-review.md`**: Noto Sans Telugu's glyph widths differ slightly from OEM Android / iOS system Telugu fonts. Re-check the Home `ఈ కోడ్\nవాడండి` chip stack, `ఇంటి దగ్గరే లాండ్రీ` banner, Orders segmented tabs (`నడుస్తున్నవి` / `పాతవి`), half-width checkout payment-method cards, slot tags, and Notifications `అన్నీ చదివినట్లు గుర్తించండి`.
4. **English and `₹` regression check**: Switch between English and తెలుగు in Account → Language and verify English screens look identical to 2.3.1, including `₹` in `Junction` headings (`headline`, `titleLg`) resolving from `Figtree`.
