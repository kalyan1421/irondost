import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.g.dart';

export 'tokens.g.dart';

/// Resolves the locally bundled font families; tests may supply their own resolver.
typedef FontResolver = TextStyle Function(String family, TextStyle style);

/// Fallback font for Telugu letters, since the app's Latin fonts (Figtree, Junction, Geist Mono) have none.
const teluguFontFamily = 'Noto Sans Telugu'; // l10n-ignore: font name

TextStyle plainFont(String family, TextStyle style) => style.copyWith(
  fontFamily: family,
  // Junction headings use Figtree for ₹ and other unsupported glyphs; Telugu letters fall back to Noto Sans Telugu.
  fontFamilyFallback: const ['Figtree', teluguFontFamily], // l10n-ignore: font name
);

/// The design system's named text styles, coloured for the current theme. Read with `context.text`.
@immutable
class IdTextStyles extends ThemeExtension<IdTextStyles> {
  const IdTextStyles({
    required this.display,
    required this.headline,
    required this.titleLg,
    required this.title,
    required this.bodyLg,
    required this.body,
    required this.label,
    required this.labelSm,
    required this.caption,
    required this.orderId,
  });

  final TextStyle display;
  final TextStyle headline;
  final TextStyle titleLg;
  final TextStyle title;
  final TextStyle bodyLg;
  final TextStyle body;
  final TextStyle label;
  final TextStyle labelSm;
  final TextStyle caption;
  final TextStyle orderId;

  factory IdTextStyles.of(IdColors c, FontResolver font) {
    TextStyle s(IdTypeSpec spec) => font(
      spec.family,
      TextStyle(
        fontSize: spec.size,
        height: spec.lineHeight / spec.size,
        fontWeight: spec.weight,
        letterSpacing: spec.letterSpacingEm * spec.size,
        color: c.text,
        leadingDistribution: TextLeadingDistribution.even,
      ),
    );
    return IdTextStyles(
      display: s(IdType.display),
      headline: s(IdType.headline),
      titleLg: s(IdType.titleLg),
      title: s(IdType.title),
      bodyLg: s(IdType.bodyLg),
      body: s(IdType.body),
      label: s(IdType.label),
      labelSm: s(IdType.labelSm),
      caption: s(IdType.caption),
      orderId: s(IdType.orderId),
    );
  }

  @override
  IdTextStyles copyWith() => this;

  @override
  IdTextStyles lerp(IdTextStyles? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return IdTextStyles(
      display: l(display, other.display),
      headline: l(headline, other.headline),
      titleLg: l(titleLg, other.titleLg),
      title: l(title, other.title),
      bodyLg: l(bodyLg, other.bodyLg),
      body: l(body, other.body),
      label: l(label, other.label),
      labelSm: l(labelSm, other.labelSm),
      caption: l(caption, other.caption),
      orderId: l(orderId, other.orderId),
    );
  }
}

/// Text styles the screens share that the token file doesn't name.
extension IdTextStylesExtra on IdTextStyles {
  /// The big title at the top of the Basket, Orders and Profile tabs.
  TextStyle get pageTitle => display.copyWith(fontSize: 32, height: 1.2);

  /// An order number used as a heading (pay due).
  TextStyle get orderIdLg => orderId.copyWith(fontSize: 18);

  /// An amount inside [base]: the body face's tabular figures, at [base]'s size and weight. The display face's
  /// numerals look out of place in money.
  TextStyle money(TextStyle base) => base.copyWith(
    fontFamily: body.fontFamily,
    fontFamilyFallback: body.fontFamilyFallback,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

extension IdThemeContext on BuildContext {
  IdColors get colors => Theme.of(this).extension<IdColors>()!;
  IdShadows get shadows => Theme.of(this).extension<IdShadows>()!;
  IdTextStyles get text => Theme.of(this).extension<IdTextStyles>()!;

  /// Dark theme on: for the few brand and illustration colours that stay the same in both themes.
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// The light cyan tile behind an icon. It stays bright in dark, so dark uses the soft surface instead.
  Color get foamTile => isDark ? colors.surfaceSoft : colors.illoFoam;

  /// The ground of a plain pushed screen with few or no cards (welcome, sign-in, legal text, edit profile, search,
  /// the system screens): white in light. In dark it is the plain background of the tab screens and the other
  /// pushed screens, so the page is never a lighter shade than the screen it came from.
  Color get plainPage => isDark ? colors.bg : colors.surface;
}

const double _appBarScrolledElevation = 1;

/// An app bar background for a page whose ground is [page]: see-through at rest, [page] once content scrolls
/// beneath it (when the theme's soft shadow appears too). The theme uses it with the default page ground; a
/// screen on another ground (plain white, the tab backdrop) passes its own.
WidgetStateColor appBarFill(Color page) => WidgetStateColor.resolveWith(
  (states) => states.contains(WidgetState.scrolledUnder)
      ? page
      : page.withValues(alpha: 0),
);

/// [appBarFill] for an app bar over the tab screens' [ScreenBackdrop]: when scrolled it fills with the top of that
/// ground (light: the gradient's first stop; dark: the plain app background).
WidgetStateColor backdropAppBarFill(BuildContext context) => appBarFill(
  context.colors.backdropTop,
);

/// Material theme for IronDost, following the platform mapping in the design system's README.
ThemeData buildTheme(Brightness brightness, {FontResolver font = plainFont}) {
  final dark = brightness == Brightness.dark;
  final c = dark ? IdColors.dark : IdColors.light;
  final text = IdTextStyles.of(c, font);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primarySoft,
    onPrimaryContainer: c.onPrimarySoft,
    secondary: c.accent,
    onSecondary: c.surface,
    tertiary: c.offer,
    onTertiary: c.onOffer,
    tertiaryContainer: c.offerSoft,
    onTertiaryContainer: c.text,
    error: c.danger,
    onError: c.surface,
    errorContainer: c.dangerSoft,
    onErrorContainer: c.danger,
    surface: c.surface,
    onSurface: c.text,
    onSurfaceVariant: c.textMuted,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surfaceSoft,
    surfaceContainerHighest: c.surfaceSoft,
    outline: c.borderStrong,
    outlineVariant: c.border,
    inverseSurface: c.surfaceInverse,
    onInverseSurface: c.textInverse,
    inversePrimary: c.inverseAccent,
    shadow: Colors.black,
    scrim: c.scrim,
  );

  final textTheme = TextTheme(
    headlineLarge: text.display,
    headlineMedium: text.headline,
    headlineSmall: text.headline,
    titleLarge: text.titleLg,
    titleMedium: text.title,
    titleSmall: text.label,
    bodyLarge: text.bodyLg,
    bodyMedium: text.body,
    bodySmall: text.caption.copyWith(color: c.textMuted),
    labelLarge: text.label,
    labelMedium: text.labelSm,
    labelSmall: text.caption,
  );

  // Filled and outlined buttons are pills, as in the app designs; text buttons keep a soft rectangle for their ripple.
  const buttonShape = StadiumBorder();
  const linkShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(IdRadius.md)),
  );
  const buttonSize = Size(IdSize.touchTarget, IdSize.buttonHeight);
  const buttonPadding = EdgeInsets.symmetric(horizontal: IdSpace.s5);
  OutlineInputBorder inputBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(IdRadius.md)),
        borderSide: BorderSide(color: color, width: width),
      );

  // Light screens sit on a soft sky ground so white cards read as cards. Dark pages use the same plain background as
  // the tab screens (their backdrop), so a pushed screen (Help, Offers, addresses) is not a lighter shade than the tab
  // it came from, and its cards still stand out from the page.
  final page = dark ? c.bg : c.page;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: page,
    canvasColor: c.bg,
    textTheme: textTheme,
    extensions: [c, dark ? IdShadows.dark : IdShadows.light, text],
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkRipple.splashFactory,
    // The header takes the page's own ground: see-through at rest, so it never shows as a band of another colour
    // (white pages, the tab backdrop). Once content scrolls beneath it, it fills with the page colour and lifts
    // with a soft hairline shadow, so the content reads as passing under it. A screen on a different ground
    // passes that ground as its app bar's backgroundColor (see [appBarFill]).
    appBarTheme: AppBarTheme(
      backgroundColor: appBarFill(page),
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: _appBarScrolledElevation,
      shadowColor: dark ? scheme.shadow : c.ink.withValues(alpha: 0.5),
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      // Actions sit off the screen edge, the way the leading back button does.
      actionsPadding: const EdgeInsetsDirectional.only(end: IdSpace.s4),
      centerTitle: false,
      toolbarHeight: IdSize.appBar,
      titleTextStyle: text.titleLg,
      iconTheme: IconThemeData(color: c.text, size: IdSize.iconLg),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        disabledBackgroundColor: c.primary.withValues(alpha: 0.38),
        disabledForegroundColor: c.onPrimary,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: text.label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.text,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        side: BorderSide(color: c.borderStrong),
        textStyle: text.label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        minimumSize: const Size(IdSize.touchTarget, IdSize.touchTarget),
        // No side padding: a link's label lines up with the page's text edge. The 48 dp tap target comes from minimumSize.
        padding: EdgeInsets.zero,
        shape: linkShape,
        textStyle: text.label,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.text,
        minimumSize: const Size(IdSize.touchTarget, IdSize.touchTarget),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: text.bodyLg.copyWith(color: c.textMuted),
      helperStyle: text.caption.copyWith(color: c.textMuted),
      errorStyle: text.caption.copyWith(color: c.danger),
      helperMaxLines: 3,
      errorMaxLines: 3,
      border: inputBorder(c.borderStrong, 1),
      enabledBorder: inputBorder(c.borderStrong, 1),
      focusedBorder: inputBorder(c.primary, 2),
      errorBorder: inputBorder(c.danger, 2),
      focusedErrorBorder: inputBorder(c.danger, 2),
      disabledBorder: inputBorder(c.border, 1),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: IdSize.bottomNav,
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primarySoft,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(IdRadius.md)),
      ),
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? c.primary
              : c.textMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: IdSize.iconLg,
          color: states.contains(WidgetState.selected)
              ? c.primary
              : c.textMuted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.surfaceInverse,
      contentTextStyle: text.body.copyWith(
        color: c.textInverse,
        fontWeight: FontWeight.w500,
      ),
      actionTextColor: c.inverseAccent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(IdRadius.md)),
      ),
      insetPadding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        0,
        IdSpace.s4,
        IdSpace.s4,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: c.scrim,
      showDragHandle: true,
      dragHandleColor: c.borderStrong,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(IdRadius.xl)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      barrierColor: c.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(IdRadius.xl)),
      ),
      titleTextStyle: text.titleLg,
      contentTextStyle: text.body.copyWith(color: c.textMuted),
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(IdRadius.lg)),
        side: dark ? BorderSide(color: c.border) : BorderSide.none,
      ),
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.surfaceSoft,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.textMuted,
      textColor: c.text,
      titleTextStyle: text.bodyLg.copyWith(fontWeight: FontWeight.w500),
      subtitleTextStyle: text.body.copyWith(color: c.textMuted),
      minVerticalPadding: IdSpace.s3,
      contentPadding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.selected)) {
          return s.contains(WidgetState.disabled)
              ? c.primary.withValues(alpha: 0.5)
              : c.primary;
        }
        return c.surfaceSoft;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Colors.transparent
            : c.borderStrong,
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primarySoft,
      selectionHandleColor: c.primary,
    ),
  );
}
