# Task G4: bundle the Telugu font (`apps/customer`)

Branch `gemini/telugu-font`, worktree `Code/irondost-g4`. Coder: Gemini. Reviewer: Claude. Release owner: Kalyan. Ships in 2.4.

Why: the app's fonts (Figtree, Junction, Geist Mono) have no Telugu letters, so Telugu text today falls back to whatever font the phone has. It looks different on every phone, and some older Android phones draw it badly. Bundling Noto Sans Telugu makes Telugu look the same everywhere. English must not change at all.

## Rules (read carefully)
- Edit files ONLY inside this worktree, and only under `apps/customer/`, plus `docs/telugu-review.md` and your notes file in `docs/gemini-tasks/`. You cannot run shell commands; Claude runs `flutter analyze` and `flutter test` afterwards and sends you any failures.
- Flutter 3 / Dart 3.13. Follow the existing style: small changes, `///` doc comments that say *why*, no new packages.
- Keep every existing test passing (905). Add only the tests listed below.
- No user-facing strings are needed. A font family name written in Dart code needs the trailing comment `// l10n-ignore: font name` (see `lib/design/theme.dart` line 14), or the hard-coded string scanner fails.
- Brand name is "IronDost" only.

## Already done for you
Claude copied these files into `apps/customer/assets/fonts/` (Noto Sans Telugu 2.005, SIL Open Font License; do not edit them):
- `NotoSansTelugu-Regular.ttf` (weight 400)
- `NotoSansTelugu-Medium.ttf` (weight 500)
- `NotoSansTelugu-SemiBold.ttf` (weight 600)
- `notosanstelugu-LICENSE.txt`

There is no Bold file. Do not add one. Flutter picks the nearest weight, so 700 text uses SemiBold.

## Changes required

### 1. Register the family (`apps/customer/pubspec.yaml`)
Under `flutter: fonts:`, after the `Geist Mono` entry, add a family named exactly `Noto Sans Telugu` with the three files above and weights 400, 500 and 600, in the same format as the `Figtree` entry.

### 2. Use it as a fallback (`apps/customer/lib/design/theme.dart`)
Every app text style is built by `plainFont(family, style)`. Today it sets `fontFamilyFallback: const ['Figtree']`.
- Add one public constant above `plainFont`, with a `///` comment explaining that Telugu letters fall back to it because the Latin fonts have none:
  `const teluguFontFamily = 'Noto Sans Telugu'; // l10n-ignore: font name`
- Change the fallback to `const ['Figtree', teluguFontFamily]`. Figtree stays first, so ₹ and Latin letters in Junction headings still come from Figtree. Telugu letters, which neither font has, come from Noto Sans Telugu.
- Update the comment above that line to say both.
- Change nothing else in the theme. The primary `fontFamily` stays as it is, so English looks exactly the same.

### 3. Tests (new file `apps/customer/test/design/telugu_font_test.dart`)
1. Every style in `IdTextStyles.of(...)` built with `plainFont` (light and dark, using the same `IdColors` the existing design tests use; look at `test/design/widgets_test.dart` or `dark_contrast_test.dart` for how they get colours) has `fontFamilyFallback` containing `teluguFontFamily`, with `'Figtree'` before it.
2. `buildTheme(Brightness.light, font: plainFont).textTheme`: every non-null style that sets a `fontFamily` also falls back to `teluguFontFamily`.
3. Read `pubspec.yaml` as text (`File('pubspec.yaml').readAsStringSync()`, since tests run from `apps/customer`) and check that it has the `Noto Sans Telugu` family and lists the three asset paths. Then check that each of the three files exists on disk and is larger than 100 KB.

### 4. Docs
- `docs/telugu-review.md` line 29 says Telugu uses the phone's system font. Change it to say that the app bundles Noto Sans Telugu (Regular, Medium, SemiBold) from 2.4, and that bold Telugu shows as SemiBold. Leave line 21 (the PDF receipt has no Telugu font) as it is.
- Write `docs/gemini-tasks/G4-telugu-font-notes.md`: what you changed, file by file, and anything Claude should check on a real phone.

## Done when
`flutter analyze` is clean, all tests pass (905 plus the new ones), the hard-coded string scanner reports 0, and English screens look unchanged.
