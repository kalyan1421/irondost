import 'dart:async';
import 'dart:convert';

import 'package:alchemist/alchemist.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import '../test_helpers.dart';

/// Standard iPhone logical viewport used across admin golden tests.
const Size phoneSize = Size(390, 844);

/// Phone-width viewport tall enough to display all 16 sections on the More tab.
const Size moreFullPhoneSize = Size(390, 1260);

/// Fixed clock for golden tests: 10 Dec 2026 10:00 IST (`04:30 UTC`).
final DateTime goldenNowUtc = DateTime.utc(2026, 12, 10, 4, 30);

/// Signed-in `SUPER_ADMIN` staff account used by default in admin goldens.
UserDto goldenSuperAdmin() => testAdminUser(
  id: 'admin-super-1',
  name: 'Raghavendra Rao',
  email: 'raghav@irondost.in',
  phone: '+919849011223',
  role: Role.superAdmin,
);

/// Standard provider overrides for admin golden tests: fake HTTP adapter,
/// signed-in `SUPER_ADMIN` user, fixed IST clock, and no-op realtime socket.
List<Override> goldenAdminOverrides({
  FutureOr<ResponseBody> Function(RequestOptions options)? handler,
  AuthRepository? auth,
}) {
  final resolvedAuth =
      auth ?? FakeAuthRepository.signedIn(user: goldenSuperAdmin());
  if (auth == null) {
    addTearDown(resolvedAuth.dispose);
  }
  final adapter = FakeHttpClientAdapter(
    handler ??
        (options) => FakeHttpClientAdapter.json(
          <String, Object?>{'message': 'Unhandled ${options.uri}'},
          statusCode: 404,
        ),
  );
  return <Override>[
    authRepositoryProvider.overrideWithValue(resolvedAuth),
    httpClientAdapterProvider.overrideWithValue(adapter),
    istClockProvider.overrideWithValue(() => goldenNowUtc),
    realtimeSourceProvider.overrideWithValue(const NoopRealtimeSource()),
  ];
}

/// Builds a [GoRouter] opened directly at [path].
GoRouter singleRouteGoldenRouter(String path, Widget Function() screen) =>
    GoRouter(
      initialLocation: path,
      routes: <RouteBase>[
        GoRoute(
          path: path,
          builder: (_, _) => screen(),
        ),
      ],
    );

/// Builds a [GoRouter] opened at [path] with `/` beneath it in the stack so
/// `context.canPop()` is true and sub-screens render their leading back button.
GoRouter pushedGoldenRouter(String path, Widget Function() screen) => GoRouter(
  initialLocation: path,
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (_, _) => const SizedBox.shrink(),
      routes: <RouteBase>[
        GoRoute(
          path: path.startsWith('/') ? path.substring(1) : path,
          builder: (_, _) => screen(),
        ),
      ],
    ),
  ],
);

/// Wraps [child] in a phone-sized [ProviderScope] + [MaterialApp] inside a
/// [GoldenTestScenario].
GoldenTestScenario goldenScenario({
  required String name,
  required Widget child,
  List<Override> overrides = const <Override>[],
  Brightness brightness = Brightness.light,
  Locale locale = englishLocale,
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

/// Like [goldenScenario], using a [GoRouter] for screens that read route state
/// or navigation stack depth.
GoldenTestScenario goldenRouterScenario({
  required String name,
  required GoRouter router,
  List<Override> overrides = const <Override>[],
  Brightness brightness = Brightness.light,
  Locale locale = englishLocale,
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
      child: child ?? const SizedBox.shrink(),
    );

/// Settles async providers, focus state, and raster image assets before capture.
Future<void> pumpGoldenScreen(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  await precacheImages(tester);
  await tester.pumpAndSettle();
}

/// Raster image assets (PNG, JPEG, WebP) drawn as one flat colour in goldens.
///
/// Down-scaling a photo gives slightly different pixels on different CI
/// machines (CPU-specific resampling), which makes goldens flaky on Linux
/// runners. Goldens check layout, so each image keeps its place and size but
/// is drawn flat; fonts and everything else come from the real bundle.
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
      ? Future<ByteData>.value(ByteData.sublistView(_flatPng))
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
