import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/design/widgets/empty_state.dart';
import 'package:irondost_admin/design/widgets/error_state.dart';
import 'package:irondost_admin/design/widgets/section_header.dart';
import 'package:irondost_admin/design/widgets/status_chip.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  void use360PxViewport(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(360 * 3, 800 * 3)
      ..devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  Finder navTab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  Future<List<String>> captureErrors(Future<void> Function() action) async {
    final problems = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      problems.add(details.exceptionAsString());
    };
    try {
      await action();
    } finally {
      FlutterError.onError = previous;
    }
    return problems;
  }

  FakeHttpClientAdapter emptyTodayAdapter() {
    return FakeHttpClientAdapter((options) {
      if (options.uri.path == '/v1/admin/dashboard') {
        return FakeHttpClientAdapter.json(testDashboardJson());
      }
      if (options.uri.path == '/v1/admin/orders') {
        return FakeHttpClientAdapter.json(
          testOrderPageJson(const <Map<String, Object?>>[]),
        );
      }
      return FakeHttpClientAdapter.json(null, statusCode: 404);
    });
  }

  testWidgets(
    'opens on Today tab with IronDost Admin title and English default',
    (tester) async {
      use360PxViewport(tester);
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            httpClientAdapterProvider.overrideWithValue(emptyTodayAdapter()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.title, 'IronDost Admin');
      expect(materialApp.locale, englishLocale);

      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
    },
  );

  testWidgets(
    'every tab and More list render in English at 360 px without overflow',
    (tester) async {
      use360PxViewport(tester);
      final auth = FakeAuthRepository.signedIn(
        user: testAdminUser(role: Role.superAdmin),
      );
      addTearDown(auth.dispose);

      final problems = await captureErrors(() async {
        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(emptyTodayAdapter()),
            ],
          ),
        );
        await tester.pumpAndSettle();

        for (final tab in AdminTab.values) {
          final label = tab.label(en);
          await tester.tap(navTab(label));
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(label),
            ),
            findsOneWidget,
          );

          if (tab == AdminTab.more) {
            for (final section in MoreSection.values) {
              await tester.scrollUntilVisible(
                find.byKey(ValueKey<String>('more-${section.slug}')),
                200,
                scrollable: find.byType(Scrollable).first,
              );
              await tester.pump();
            }
          } else if (tab == AdminTab.me) {
            expect(find.text('Asha Rao'), findsOneWidget);
            expect(find.text(en.roleSuperAdmin), findsOneWidget);
            expect(find.text(en.meSignOutButton), findsOneWidget);
          } else {
            expect(find.byType(EmptyState), findsOneWidget);
          }
        }
      });

      expect(problems, isEmpty);
    },
  );

  testWidgets('dark theme renders across tabs without overflow', (
    tester,
  ) async {
    use360PxViewport(tester);
    final auth = FakeAuthRepository.signedIn();
    addTearDown(auth.dispose);

    final problems = await captureErrors(() async {
      await tester.pumpWidget(
        buildAdminRoot(
          themeMode: ThemeMode.dark,
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            httpClientAdapterProvider.overrideWithValue(emptyTodayAdapter()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final scaffoldContext = tester.element(find.byType(TodayScreen));
      expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
      expect(scaffoldContext.colors.surface, IdColors.dark.surface);
      expect(scaffoldContext.colors.bg, IdColors.dark.bg);

      await tester.tap(navTab(en.tabMore));
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsOneWidget);

      await tester.tap(navTab(en.tabMe));
      await tester.pumpAndSettle();
      expect(find.byType(MeScreen), findsOneWidget);
    });

    expect(problems, isEmpty);
  });

  testWidgets('shared design widgets render and ErrorState triggers Retry', (
    tester,
  ) async {
    use360PxViewport(tester);
    var retried = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        locale: englishLocale,
        supportedLocales: supportedAppLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: ListView(
            children: [
              const SectionHeader(
                title: 'Status preview',
                trailing: StatusChip(label: 'Active', tone: StatusTone.success),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tone in StatusTone.values)
                    StatusChip(label: tone.name, tone: tone),
                ],
              ),
              ErrorState(
                body: 'Connection timed out',
                onRetry: () => retried++,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(en.errorDefaultTitle), findsOneWidget);
    expect(find.text(en.commonRetry), findsOneWidget);

    await tester.tap(find.text(en.commonRetry));
    await tester.pump();
    expect(retried, 1);
  });
}
