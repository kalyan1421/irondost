import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/env.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/design/widgets/status_chip.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

FakeHttpClientAdapter _emptyAdminAdapter() {
  return FakeHttpClientAdapter((options) {
    if (options.uri.path == '/v1/admin/dashboard') {
      return FakeHttpClientAdapter.json(<String, Object?>{
        'openIssues': 0,
        'overdueIssues': 0,
        'pendingAdjustments': 0,
        'undeliveredAlerts': 0,
        'byStatus': <String, int>{},
        'pickupsToday': 0,
        'deliveriesToday': 0,
        'ordersToday': 0,
        'needsAttention': 0,
        'refundsDue': 0,
        'driversOnline': 0,
        'collectedTodayPaise': 0,
        'collectedLast7DaysPaise': 0,
        'collectedLast30DaysPaise': 0,
        'dailyOrders': <Object?>[],
      });
    }
    if (options.uri.path == '/v1/admin/orders') {
      return FakeHttpClientAdapter.json(<String, Object?>{
        'items': <Object?>[],
        'page': 1,
        'pageSize': 100,
        'total': 0,
      });
    }
    if (options.uri.path == '/v1/admin/catalog') {
      return FakeHttpClientAdapter.json(<Object?>[]);
    }
    return FakeHttpClientAdapter.json(null, statusCode: 404);
  });
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('Part A — Audit fixes', () {
    testWidgets(
      '1. bottom navigation area height equals IdSize.bottomNav + 34 without top safe-area band',
      (tester) async {
        // Simulate an iPhone viewport with top status-bar inset (64) and bottom home-indicator inset (34),
        // matching the audit device where 64 + 64 + 34 previously produced a 162 pt bottom bar.
        tester.view
          ..physicalSize = const Size(390, 844)
          ..devicePixelRatio = 1.0
          ..padding = const FakeViewPadding(top: 64, bottom: 34)
          ..viewPadding = const FakeViewPadding(top: 64, bottom: 34);
        addTearDown(tester.view.reset);

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            themeMode: ThemeMode.light,
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(_emptyAdminAdapter()),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final navBarFinder = find.byType(NavigationBar);
        expect(navBarFinder, findsOneWidget);
        expect(tester.getSize(navBarFinder).height, IdSize.bottomNav + 34);

        final decoratedNavFinder = find
            .ancestor(of: navBarFinder, matching: find.byType(DecoratedBox))
            .first;
        expect(
          tester.getSize(decoratedNavFinder).height,
          IdSize.bottomNav + 34,
        );
        final decoration =
            tester.widget<DecoratedBox>(decoratedNavFinder).decoration
                as BoxDecoration;
        expect(decoration.border, isNotNull);

        // Also verify with MediaQuery(padding: EdgeInsets.only(bottom: 34)) directly.
        tester.view
          ..padding = const FakeViewPadding(bottom: 34)
          ..viewPadding = const FakeViewPadding(bottom: 34);
        await tester.pumpAndSettle();
        expect(tester.getSize(navBarFinder).height, IdSize.bottomNav + 34);
      },
    );

    test('2. Connection refused and 5xx map to server failure, while unreachable and DNS lookup failure map to offline', () {
      final opts = RequestOptions(path: '/v1/auth/admin-login');

      final refused = DioException(
        requestOptions: opts,
        type: DioExceptionType.connectionError,
        message: 'Connection refused',
        error: const SocketException(
          'Connection refused',
          osError: OSError('Connection refused', 61),
        ),
      );
      expect(ApiFailure.from(refused).kind, ApiFailureKind.server);
      expect(signInErrorText(refused, en), en.signInErrorServer);

      final server503 = DioException(
        requestOptions: opts,
        type: DioExceptionType.badResponse,
        response: Response<Object?>(
          requestOptions: opts,
          statusCode: 503,
          data: <String, Object?>{
            'statusCode': 503,
            'message': 'Service unavailable',
          },
        ),
      );
      expect(ApiFailure.from(server503).kind, ApiFailureKind.server);
      expect(signInErrorText(server503, en), en.signInErrorServer);

      final unreachable = DioException(
        requestOptions: opts,
        type: DioExceptionType.connectionError,
        message: 'Network is unreachable',
        error: const SocketException(
          'Network is unreachable',
          osError: OSError('Network is unreachable', 51),
        ),
      );
      expect(ApiFailure.from(unreachable).kind, ApiFailureKind.offline);
      expect(signInErrorText(unreachable, en), en.signInErrorOffline);

      final dnsLookup = DioException(
        requestOptions: opts,
        type: DioExceptionType.connectionError,
        message: "Failed host lookup: 'api.irondost.in'",
        error: const SocketException("Failed host lookup: 'api.irondost.in'"),
      );
      expect(ApiFailure.from(dnsLookup).kind, ApiFailureKind.offline);
      expect(signInErrorText(dnsLookup, en), en.signInErrorOffline);
    });

    testWidgets(
      '3. MoreSectionScreen keeps unified coming-soon copy without "API" or "task" and /more/settings opens SettingsScreen',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MoreSectionScreen(section: MoreSection.settings),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MoreSectionScreen), findsOneWidget);
        expect(
          find.text('This screen is on its way. Use the web admin for now.'),
          findsOneWidget,
        );

        final visibleTexts = tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
            .toList();
        for (final value in visibleTexts) {
          expect(
            value.toLowerCase().contains('api'),
            isFalse,
            reason: 'Visible copy "$value" must not contain "API"',
          );
          expect(
            value.toLowerCase().contains('task'),
            isFalse,
            reason: 'Visible copy "$value" must not contain "task"',
          );
        }

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final router = buildAdminRouter(
          initialLocation: MoreSection.settings.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              routerProvider.overrideWithValue(router),
              httpClientAdapterProvider.overrideWithValue(_emptyAdminAdapter()),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SettingsScreen), findsOneWidget);
      },
    );

    testWidgets(
      '4a. More sub-page AppBar places title next to back arrow (titleSpacing: 0)',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(_emptyAdminAdapter()),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(en.tabMore),
          ),
        );
        await tester.pumpAndSettle();

        final customersRow = find.byKey(
          const ValueKey<String>('more-customers'),
        );
        await tester.tap(customersRow);
        await tester.pumpAndSettle();

        expect(find.byType(CustomersScreen), findsOneWidget);
        final customersAppBar = tester.widget<AppBar>(
          find.descendant(
            of: find.byType(CustomersScreen),
            matching: find.byType(AppBar),
          ),
        );
        expect(customersAppBar.titleSpacing, 0);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(en.tabMore),
          ),
        );
        await tester.pumpAndSettle();

        final catalogueRow = find.byKey(
          const ValueKey<String>('more-catalogue'),
        );
        await tester.ensureVisible(catalogueRow);
        await tester.tap(catalogueRow);
        await tester.pumpAndSettle();

        expect(find.byType(CatalogueScreen), findsOneWidget);
        final catalogueAppBar = tester.widget<AppBar>(
          find.descendant(
            of: find.byType(CatalogueScreen),
            matching: find.byType(AppBar),
          ),
        );
        expect(catalogueAppBar.titleSpacing, 0);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(en.tabMore),
          ),
        );
        await tester.pumpAndSettle();

        final insightsRow = find.byKey(const ValueKey<String>('more-insights'));
        await tester.scrollUntilVisible(
          insightsRow,
          200,
          scrollable: find.descendant(
            of: find.byType(MoreScreen),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.tap(insightsRow);
        await tester.pumpAndSettle();

        expect(find.byType(InsightsScreen), findsOneWidget);
        final insightsAppBar = tester.widget<AppBar>(
          find.descendant(
            of: find.byType(InsightsScreen),
            matching: find.byType(AppBar),
          ),
        );
        expect(insightsAppBar.titleSpacing, 0);
      },
    );

    testWidgets(
      '4b. Me screen removes duplicate version footer, shows live-updates status dot, and respects AppEnv.isProd',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final router = buildAdminRouter(
          initialLocation: AdminRoutes.me,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              routerProvider.overrideWithValue(router),
              httpClientAdapterProvider.overrideWithValue(_emptyAdminAdapter()),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MeScreen), findsOneWidget);
        expect(find.text(en.meVersionLabel), findsOneWidget);
        expect(find.textContaining('IronDost Admin ·'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('me-live-updates-dot')),
          findsOneWidget,
        );

        if (AppEnv.isProd) {
          expect(find.widgetWithText(StatusChip, 'prod'), findsNothing);
        } else {
          expect(
            find.widgetWithText(StatusChip, AppEnv.flavor),
            findsOneWidget,
          );
        }
      },
    );
  });
}
