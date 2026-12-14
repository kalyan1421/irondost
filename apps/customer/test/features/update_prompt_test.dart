import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/core/store_link.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/account/account_screen.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/analytics/analytics.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/home/banners.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/offers/promotions.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/startup/startup.dart';
import 'package:irondost_customer/features/startup/update_prompt.dart';
import 'package:irondost_customer/features/system/system_screens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

const _config = PublicConfigDto(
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

const _playUrl = 'https://play.google.com/store/apps/details?id=com.irondost.customer';

AppVersionDto _version({
  String min = '2.0.0',
  String latest = '2.5.0',
  String? storeUrl = _playUrl,
  String? message,
}) =>
    AppVersionDto(
      app: ClientApp.customer,
      platform: DevicePlatform.android,
      minVersion: min,
      latestVersion: latest,
      storeUrl: storeUrl,
      message: message,
    );

Startup _startup({
  String installed = '2.4.0',
  AppVersionDto? version,
}) =>
    Startup(
      config: _config,
      installedVersion: installed,
      version: version,
    );

void _expectEvents(
  RecordingAnalytics analytics,
  List<(String, Map<String, Object>)> expected,
) {
  expect(analytics.names, [for (final e in expected) e.$1]);
  expect(
    [for (final e in analytics.events) e.$2],
    [for (final e in expected) e.$2],
  );
}

void main() {
  group('shouldShowUpdateBanner', () {
    test('shows only when installed < latest, installed >= min, storeUrl is set, and version is not dismissed', () {
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0', version: _version(min: '2.0.0', latest: '2.5.0')),
          dismissedVersion: null,
        ),
        isTrue,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0', version: _version(min: '2.4.0', latest: '2.5.0')),
          dismissedVersion: null,
        ),
        isTrue,
        reason: 'installed == min is still supported',
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.5.0', version: _version(min: '2.0.0', latest: '2.5.0')),
          dismissedVersion: null,
        ),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.6.0', version: _version(min: '2.0.0', latest: '2.5.0')),
          dismissedVersion: null,
        ),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.3.0', version: _version(min: '2.4.0', latest: '2.5.0')),
          dismissedVersion: null,
        ),
        isFalse,
        reason: 'forced update screen handles builds below minVersion',
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0', version: _version(storeUrl: null)),
          dismissedVersion: null,
        ),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0', version: _version(storeUrl: '   ')),
          dismissedVersion: null,
        ),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0'),
          dismissedVersion: null,
        ),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(startup: null, dismissedVersion: null),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0')),
          dismissedVersion: '2.5.0',
        ),
        isFalse,
      );
      expect(
        shouldShowUpdateBanner(
          startup: _startup(installed: '2.4.0', version: _version(latest: '2.6.0')),
          dismissedVersion: '2.5.0',
        ),
        isTrue,
      );
    });
  });

  group('Home update banner', () {
    late RecordingAnalytics analytics;
    late List<Uri> launched;

    Future<SharedPreferences> pumpHome(
      WidgetTester tester, {
      required Startup startup,
      bool keepPrefs = false,
      Map<String, Object> saved = const {},
      Future<bool> Function(Uri)? onLaunch,
      Brightness brightness = Brightness.light,
      double textScale = 1,
      Locale locale = english,
      Size physicalSize = const Size(390 * 2, 1200 * 2),
      double devicePixelRatio = 2,
    }) async {
      await tester.pumpWidget(const SizedBox.shrink());
      tester.view
        ..physicalSize = physicalSize
        ..devicePixelRatio = devicePixelRatio;
      addTearDown(tester.view.reset);

      analytics = RecordingAnalytics();
      launched = <Uri>[];
      if (!keepPrefs) {
        SharedPreferences.setMockInitialValues(saved);
      }
      final prefs = await SharedPreferences.getInstance();

      final router = testRouter(
        {Routes.home: () => const HomeScreen()},
        initial: Routes.home,
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          brightness: brightness,
          textScale: textScale,
          locale: locale,
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            catalogProvider.overrideWith((ref) => Future.value(testCatalog())),
            sessionProvider.overrideWith(SignedInSession.new),
            quoteRepositoryProvider.overrideWithValue(FakeQuoteRepository()),
            promotionsProvider.overrideWith((ref) async => const []),
            bannersProvider.overrideWith((ref) async => const []),
            startupProvider.overrideWith((ref) async => startup),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()),
            orderRepositoryProvider.overrideWithValue(
              FakeOrderRepository()..listed.add(testOrder(status: OrderStatus.processing, deliveryDate: '2099-10-06')),
            ),
            analyticsSinkProvider.overrideWithValue(analytics),
            storeLinkLauncherProvider.overrideWithValue(
              onLaunch ??
                  (uri) async {
                    launched.add(uri);
                    return true;
                  },
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return prefs;
    }

    testWidgets('shows default copy when installed < latest and >= min, and logs update_prompt_shown', (tester) async {
      await pumpHome(
        tester,
        startup: _startup(installed: '2.4.0', version: _version(min: '2.4.0', latest: '2.5.0')),
      );

      expect(find.text('A new version is ready'), findsOneWidget);
      expect(find.text('Update IronDost for the latest fixes and features.'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);
      expect(find.byTooltip('Dismiss update notice'), findsOneWidget);
      _expectEvents(
        analytics,
        [(UpdateEvents.shown, {'latest_version': '2.5.0'})],
      );
    });

    testWidgets('uses server message when provided', (tester) async {
      await pumpHome(
        tester,
        startup: _startup(
          installed: '2.4.0',
          version: _version(latest: '2.5.0', message: 'Faster slot selection and Express fixes.'),
        ),
      );

      expect(find.text('A new version is ready'), findsOneWidget);
      expect(find.text('Faster slot selection and Express fixes.'), findsOneWidget);
      expect(find.text('Update IronDost for the latest fixes and features.'), findsNothing);
    });

    testWidgets('hidden when equal, newer, below minVersion, storeUrl is null, or version is null', (tester) async {
      final hiddenCases = <Startup>[
        _startup(installed: '2.5.0', version: _version(latest: '2.5.0')),
        _startup(installed: '2.6.0', version: _version(latest: '2.5.0')),
        _startup(installed: '2.3.0', version: _version(min: '2.4.0', latest: '2.5.0')),
        _startup(installed: '2.4.0', version: _version(latest: '2.5.0', storeUrl: null)),
        _startup(installed: '2.4.0'),
      ];

      for (final s in hiddenCases) {
        await pumpHome(tester, startup: s);
        expect(find.text('A new version is ready'), findsNothing);
        expect(analytics.events, isEmpty);
      }
    });

    testWidgets('dismiss hides the banner, survives a restart, and a higher latestVersion brings it back', (tester) async {
      final prefs = await pumpHome(
        tester,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0')),
      );
      expect(find.text('A new version is ready'), findsOneWidget);

      await tester.tap(find.byTooltip('Dismiss update notice'));
      await tester.pumpAndSettle();

      expect(find.text('A new version is ready'), findsNothing);
      expect(prefs.getString(UpdatePromptStore.key), '2.5.0');
      _expectEvents(
        analytics,
        [
          (UpdateEvents.shown, {'latest_version': '2.5.0'}),
          (UpdateEvents.dismissed, {'latest_version': '2.5.0'}),
        ],
      );

      // Simulate a cold restart with a new ProviderScope reading the same SharedPreferences.
      await pumpHome(
        tester,
        keepPrefs: true,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0')),
      );
      expect(find.text('A new version is ready'), findsNothing);
      expect(analytics.events, isEmpty);

      // API reports a higher latestVersion: banner returns.
      await pumpHome(
        tester,
        keepPrefs: true,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.6.0')),
      );
      expect(find.text('A new version is ready'), findsOneWidget);
      _expectEvents(
        analytics,
        [(UpdateEvents.shown, {'latest_version': '2.6.0'})],
      );
    });

    testWidgets('tapping Update opens storeUrl via the launcher and logs update_prompt_tapped', (tester) async {
      await pumpHome(
        tester,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0', storeUrl: _playUrl)),
      );

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      expect(launched, [Uri.parse(_playUrl)]);
      _expectEvents(
        analytics,
        [
          (UpdateEvents.shown, {'latest_version': '2.5.0'}),
          (UpdateEvents.tapped, {'latest_version': '2.5.0'}),
        ],
      );
    });

    testWidgets('shows a snackbar if the store link cannot be opened or throws', (tester) async {
      await pumpHome(
        tester,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0')),
        onLaunch: (_) async => false,
      );

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      expect(find.textContaining('open the update link'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpHome(
        tester,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0')),
        onLaunch: (_) => Future<bool>.error(Exception('missing store app')),
      );

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      expect(find.textContaining('open the update link'), findsOneWidget);
    });

    testWidgets('works without sharedPreferencesProvider override and on UpdateScreen', (tester) async {
      // UpdatePromptBanner degrades gracefully in tests that omit sharedPreferencesProvider.
      await tester.pumpWidget(
        themed(
          const Scaffold(body: UpdatePromptBanner()),
          overrides: [
            startupProvider.overrideWith(
              (ref) async => _startup(
                installed: '2.4.0',
                version: _version(min: '2.0.0', latest: '2.5.0', storeUrl: _playUrl),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('A new version is ready'), findsOneWidget);
      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();
      expect(find.text('A new version is ready'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      final opened = <Uri>[];
      await tester.pumpWidget(
        themed(
          const UpdateScreen(),
          overrides: [
            startupProvider.overrideWith(
              (ref) async => _startup(
                installed: '1.9.0',
                version: _version(min: '2.0.0', latest: '2.5.0', storeUrl: _playUrl),
              ),
            ),
            storeLinkLauncherProvider.overrideWithValue((uri) async {
              opened.add(uri);
              return true;
            }),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('A new version is ready'), findsNothing);
      expect(find.text('Update to continue'), findsOneWidget);
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse(_playUrl)]);
    });
  });

  group('Account app version row', () {
    late RecordingAnalytics analytics;
    late List<Uri> launched;

    Future<void> pumpAccount(
      WidgetTester tester, {
      required Startup startup,
      Map<String, Object> saved = const {},
      Brightness brightness = Brightness.light,
      double textScale = 1,
      Locale locale = english,
      Size physicalSize = const Size(390 * 3, 1400 * 3),
      double devicePixelRatio = 3,
    }) async {
      await tester.pumpWidget(const SizedBox.shrink());
      tester.view
        ..physicalSize = physicalSize
        ..devicePixelRatio = devicePixelRatio;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues(saved);
      final prefs = await SharedPreferences.getInstance();
      analytics = RecordingAnalytics();
      launched = <Uri>[];

      final router = testRouter(
        {Routes.account: () => const AccountScreen()},
        initial: Routes.account,
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          brightness: brightness,
          textScale: textScale,
          locale: locale,
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            sessionProvider.overrideWith(SignedInSession.new),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()),
            startupProvider.overrideWith((ref) async => startup),
            analyticsSinkProvider.overrideWithValue(analytics),
            storeLinkLauncherProvider.overrideWithValue((uri) async {
              launched.add(uri);
              return true;
            }),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows Update available only when an update exists, is never dismissed, and opens store on tap', (tester) async {
      await pumpAccount(
        tester,
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.4.0')),
      );
      expect(find.text('IronDost 2.4.0'), findsOneWidget);
      expect(find.text('Update available'), findsNothing);

      await pumpAccount(
        tester,
        startup: _startup(installed: '2.4.0'),
      );
      expect(find.text('IronDost 2.4.0'), findsOneWidget);
      expect(find.text('Update available'), findsNothing);

      await pumpAccount(
        tester,
        // Dismissed on Home, yet Account still shows Update available.
        saved: {UpdatePromptStore.key: '2.5.0'},
        startup: _startup(installed: '2.4.0', version: _version(latest: '2.5.0', storeUrl: _playUrl)),
      );
      expect(find.text('IronDost 2.4.0'), findsOneWidget);
      expect(find.text('Update available'), findsOneWidget);

      await tester.ensureVisible(find.text('Update available'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update available'));
      await tester.pumpAndSettle();

      expect(launched, [Uri.parse(_playUrl)]);
      _expectEvents(
        analytics,
        [(UpdateEvents.tapped, {'latest_version': '2.5.0'})],
      );
    });
  });

  group('Small screen, 1.3x text, dark theme, and Telugu locale', () {
    testWidgets('Home banner and Account row render in Telugu on a 320 px phone at 1.3x without overflow', (tester) async {
      final problems = <String>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        problems.add(details.exceptionAsString());
      };
      addTearDown(() => FlutterError.onError = originalOnError);

      tester.view
        ..physicalSize = const Size(320 * 3, 640 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final startup = _startup(
        installed: '2.4.0',
        version: _version(min: '2.0.0', latest: '2.5.0', storeUrl: _playUrl),
      );

      final homeRouter = testRouter(
        {Routes.home: () => const HomeScreen()},
        initial: Routes.home,
      );
      await tester.pumpWidget(
        themedRouter(
          homeRouter,
          locale: telugu,
          textScale: 1.3,
          brightness: Brightness.dark,
          overrides: [
            ...await basketOverrides(),
            startupProvider.overrideWith((ref) async => startup),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()),
            orderRepositoryProvider.overrideWithValue(
              FakeOrderRepository()..listed.add(testOrder(status: OrderStatus.processing, deliveryDate: '2099-10-06')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('కొత్త వెర్షన్ సిద్ధంగా ఉంది'), findsOneWidget);
      expect(find.text('అప్‌డేట్ చేయండి'), findsOneWidget);
      expect(find.byTooltip('అప్‌డేట్ సూచన మూసివేయండి'), findsOneWidget);
      expect(problems, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      final accountRouter = testRouter(
        {Routes.account: () => const AccountScreen()},
        initial: Routes.account,
      );
      await tester.pumpWidget(
        themedRouter(
          accountRouter,
          locale: telugu,
          textScale: 1.3,
          brightness: Brightness.dark,
          overrides: [
            sessionProvider.overrideWith(SignedInSession.new),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()),
            startupProvider.overrideWith((ref) async => startup),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('అప్‌డేట్ అందుబాటులో ఉంది'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('IronDost 2.4.0'), findsOneWidget);
      expect(find.text('అప్‌డేట్ అందుబాటులో ఉంది'), findsOneWidget);
      expect(problems, isEmpty);
    });
  });
}
