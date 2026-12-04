import 'dart:async';
import 'dart:convert';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/home/banners.dart';
import 'package:irondost_customer/features/offers/promotions.dart';
import 'package:irondost_customer/features/startup/startup.dart';
import 'package:irondost_customer/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

/// Standard iPhone logical viewport used across customer golden tests.
const phoneSize = Size(390, 844);

/// Narrow/short phone viewport used with 1.3x text scaling on Home.
const compactPhoneSize = Size(320, 640);

/// Deterministic public config so screens reading [startupProvider] never touch the API.
const goldenPublicConfig = PublicConfigDto(
  appName: 'IronDost',
  supportPhone: '+917993434932',
  supportEmail: 'help@irondost.test',
  minOrderPaise: 0,
  deliveryFeePaise: 0,
  freeDeliveryAbovePaise: null,
  minTurnaroundHours: 20,
  maxAdvanceDays: 30,
  expressEnabled: false,
  expressTurnaroundHours: 24,
  expressSurchargePercent: 50,
  expressMinFeePaise: 3000,
  slots: [],
);

/// Override for [startupProvider] with deterministic version and support details.
Override goldenStartupOverride() => startupProvider.overrideWith(
  (ref) async =>
      const Startup(config: goldenPublicConfig, installedVersion: '2.4.0'),
);

/// Synchronous equivalent of [basketOverrides] once [prefs] has been initialized in `setUp`.
List<Override> goldenBasketOverrides(
  SharedPreferences prefs, {
  List<CatalogCategoryDto>? catalog,
  QuoteRepository? quotes,
  List<PromotionDto> promotions = const [],
  List<BannerDto> banners = const [],
  SessionController Function()? session,
}) => [
  sharedPreferencesProvider.overrideWithValue(prefs),
  catalogProvider.overrideWith((ref) => Future.value(catalog ?? testCatalog())),
  sessionProvider.overrideWith(session ?? SignedInSession.new),
  quoteRepositoryProvider.overrideWithValue(quotes ?? FakeQuoteRepository()),
  promotionsProvider.overrideWith((ref) async => promotions),
  bannersProvider.overrideWith((ref) async => banners),
  goldenStartupOverride(),
];

/// Four-service catalogue so Home shows the 2x2 service grid and four Popular prices items.
List<CatalogCategoryDto> goldenHomeCatalog() => [
  testCategory('wash-and-fold', 'Wash & Fold', [
    testItem(
      'wf-shirt',
      'Shirt / T-shirt / Kurta',
      2500,
      categoryId: 'wash-and-fold',
    ),
    testItem(
      'wf-pillow',
      'Pillow cover',
      1000,
      categoryId: 'wash-and-fold',
      sortOrder: 1,
    ),
  ], turnaroundHours: 48),
  testCategory(
    'dry-cleaning',
    'Dry Cleaning',
    [
      testItem('dc-shirt', 'Shirt / T-shirt', 9000, categoryId: 'dry-cleaning'),
      testItem(
        'dc-silk',
        'Saree, silk / pattu',
        25000,
        categoryId: 'dry-cleaning',
        sortOrder: 1,
      ),
    ],
    sortOrder: 1,
    turnaroundHours: 96,
  ),
  testCategory(
    'wash-and-iron',
    'Wash & Iron',
    [
      testItem(
        'wi-shirt',
        'Shirt / T-shirt',
        3500,
        categoryId: 'wash-and-iron',
      ),
      testItem(
        'wi-bedsheet',
        'Bedsheet (single)',
        5500,
        categoryId: 'wash-and-iron',
        sortOrder: 1,
      ),
    ],
    sortOrder: 2,
    turnaroundHours: 48,
  ),
  testCategory(
    'ironing',
    'Ironing',
    [
      testItem('shirt', 'Shirt / T-shirt', 1500),
      testItem('saree', 'Saree', 5000, sortOrder: 1),
    ],
    sortOrder: 3,
    turnaroundHours: 24,
  ),
];

/// Builds a [GoRouter] opened at [path] with `/` beneath it in the stack so `context.canPop()` is true.
GoRouter pushedGoldenRouter(String path, Widget Function() screen) => GoRouter(
  initialLocation: path,
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const SizedBox.shrink(),
      routes: [
        GoRoute(
          path: path.startsWith('/') ? path.substring(1) : path,
          builder: (_, _) => screen(),
        ),
      ],
    ),
  ],
);

/// Wraps [child] in a phone-sized [ProviderScope] + [MaterialApp] inside a [GoldenTestScenario].
GoldenTestScenario goldenScenario({
  required String name,
  required Widget child,
  List<Override> overrides = const [],
  Brightness brightness = Brightness.light,
  Locale locale = english,
  Size size = phoneSize,
  double textScale = 1,
}) => GoldenTestScenario(
  name: name,
  child: SizedBox(
    width: size.width,
    height: size.height,
    child: ClipRect(
      child: DefaultAssetBundle(
        bundle: flatImageBundle,
        child: ProviderScope(
          retry: noAutomaticRetry,
          overrides: overrides,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(brightness, font: plainFont),
            locale: locale,
            supportedLocales: supportedAppLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: _goldenAppBuilder(
              size: size,
              brightness: brightness,
              textScale: textScale,
            ),
            home: child,
          ),
        ),
      ),
    ),
  ),
);

/// Like [goldenScenario], using a fresh [GoRouter] for screens that read route state or navigation.
GoldenTestScenario goldenRouterScenario({
  required String name,
  required GoRouter router,
  List<Override> overrides = const [],
  Brightness brightness = Brightness.light,
  Locale locale = english,
  Size size = phoneSize,
  double textScale = 1,
}) => GoldenTestScenario(
  name: name,
  child: SizedBox(
    width: size.width,
    height: size.height,
    child: ClipRect(
      child: DefaultAssetBundle(
        bundle: flatImageBundle,
        child: ProviderScope(
          retry: noAutomaticRetry,
          overrides: overrides,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(brightness, font: plainFont),
            locale: locale,
            supportedLocales: supportedAppLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: _goldenAppBuilder(
              size: size,
              brightness: brightness,
              textScale: textScale,
            ),
            routerConfig: router,
          ),
        ),
      ),
    ),
  ),
);

TransitionBuilder _goldenAppBuilder({
  required Size size,
  required Brightness brightness,
  required double textScale,
}) =>
    (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: size,
        padding: EdgeInsets.zero,
        viewPadding: EdgeInsets.zero,
        viewInsets: EdgeInsets.zero,
        textScaler: TextScaler.linear(textScale),
        platformBrightness: brightness,
        disableAnimations: true,
      ),
      child: _GoldenLocaleBoundary(child: child ?? const SizedBox.shrink()),
    );

/// Marks the boundary of one scenario's [LocaleSync] so English and Telugu scenarios in the same
/// [GoldenTestGroup] can each rebuild in their own frame without colliding on global [appStrings].
class _GoldenLocaleBoundary extends StatelessWidget {
  const _GoldenLocaleBoundary({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LocaleSync(child: child);
}

void _markSubtreeNeedsBuild(Element root) {
  void visit(Element element) {
    element.markNeedsBuild();
    element.visitChildren(visit);
  }

  visit(root);
}

Future<void> _precacheSvgs(WidgetTester tester) async {
  final elements = find.byType(SvgPicture).evaluate().toList();
  if (elements.isEmpty) return;
  await tester.runAsync(() async {
    for (final element in elements) {
      final picture = element.widget as SvgPicture;
      final loader = picture.bytesLoader;
      await svg.cache.putIfAbsent(
        loader.cacheKey(element),
        () => loader.loadBytes(element),
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
}

/// Settles async providers, the basket quote debounce, raster/SVG images, and per-scenario locales.
Future<void> pumpGoldenScreen(WidgetTester tester) async {
  await tester.pump(quoteDebounce + const Duration(milliseconds: 50));
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  await precacheImages(tester);
  await _precacheSvgs(tester);
  await tester.pumpAndSettle();

  // Rebuild each scenario alone in its own frame last so LocaleSync syncs appStrings + Intl.defaultLocale
  // to that scenario's locale after all async providers, focus changes, and images have settled.
  final boundaries = find.byType(_GoldenLocaleBoundary).evaluate().toList();
  for (final element in boundaries) {
    _markSubtreeNeedsBuild(element);
    await tester.pump();
  }
}

/// Resets `Intl.defaultLocale` after a test that rendered Telugu scenarios.
void resetGoldenLocale() {
  Intl.defaultLocale = null;
}

/// Raster image assets (PNG, JPEG, WebP) drawn as one flat colour in goldens.
///
/// Down-scaling a photo gives slightly different pixels on different CI machines (CPU-specific resampling), which
/// made goldens flaky on GitHub's Linux runners. Goldens check layout, so each image keeps its place and size but is
/// drawn flat; SVGs, fonts and everything else come from the real bundle.
final AssetBundle flatImageBundle = _FlatImageBundle(rootBundle);

final Uint8List _flatPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGOYtXTjfwAGvQLwVSytjQAAAABJRU5ErkJggg==',
);

class _FlatImageBundle extends AssetBundle {
  _FlatImageBundle(this._parent);

  final AssetBundle _parent;

  static bool _isRaster(String key) =>
      RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false).hasMatch(key);

  @override
  Future<ByteData> load(String key) => _isRaster(key)
      ? Future.value(ByteData.sublistView(_flatPng))
      : _parent.load(key);

  @override
  Future<ImmutableBuffer> loadBuffer(String key) => _isRaster(key)
      ? ImmutableBuffer.fromUint8List(_flatPng)
      : _parent.loadBuffer(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      _parent.loadString(key, cache: cache);

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) => _parent.loadStructuredData(key, parser);

  @override
  Future<T> loadStructuredBinaryData<T>(
    String key,
    FutureOr<T> Function(ByteData data) parser,
  ) => _parent.loadStructuredBinaryData(key, parser);

  @override
  void evict(String key) => _parent.evict(key);

  @override
  void clear() => _parent.clear();
}
