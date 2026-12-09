import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/design/widgets/empty_state.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  const expectedTabPaths = <String>[
    '/today',
    '/orders',
    '/new',
    '/more',
    '/me',
  ];

  const expectedTabLabels = <String>[
    'Today',
    'Orders',
    'New order',
    'More',
    'Me',
  ];

  const expectedMoreLabels = <String>[
    'Customers',
    'Payments',
    'Dues',
    'Issues',
    'Catalogue and prices',
    'Promotions',
    'Banners',
    'Campaigns',
    'Referrals',
    'Insights',
    'Outside area',
    'Notification log',
    'Settings',
    'Staff',
    'App versions',
    'Audit log',
  ];

  const forbiddenTerms = <String>[
    'delivery partners',
    'delivery-partners',
    'drivers',
    'cash handovers',
    'cash-handovers',
    'dispatch',
  ];

  group('Admin router configuration', () {
    test('defines exactly the five shell tabs in order', () {
      final router = buildAdminRouter();
      addTearDown(router.dispose);

      expect(AdminTab.values.map((t) => t.path).toList(), expectedTabPaths);
      expect(
        AdminTab.values.map((t) => t.label(en)).toList(),
        expectedTabLabels,
      );

      final shellRoutes = router.configuration.routes
          .whereType<StatefulShellRoute>()
          .toList();
      expect(shellRoutes, hasLength(1));

      final branches = shellRoutes.single.branches;
      expect(branches, hasLength(5));

      final branchRootPaths = branches
          .map((b) => (b.routes.single as GoRoute).path)
          .toList();
      expect(branchRootPaths, expectedTabPaths);
    });

    test('defines all 16 More sections and excludes partner/dispatch entries', () {
      final router = buildAdminRouter();
      addTearDown(router.dispose);

      expect(MoreSection.values, hasLength(16));
      expect(
        MoreSection.values.map((s) => s.label(en)).toList(),
        expectedMoreLabels,
      );

      final shell = router.configuration.routes
          .whereType<StatefulShellRoute>()
          .single;
      final moreRoot = shell.branches[3].routes.single as GoRoute;
      expect(moreRoot.path, '/more');

      final childSlugs = moreRoot.routes
          .whereType<GoRoute>()
          .map((r) => r.path)
          .toList();
      expect(childSlugs, hasLength(16));
      expect(childSlugs, MoreSection.values.map((s) => s.slug).toList());

      final allPathsAndLabels = <String>[
        for (final route in router.configuration.routes.whereType<GoRoute>())
          route.path,
        for (final tab in AdminTab.values) ...[
          tab.path,
          tab.label(en),
        ],
        for (final section in MoreSection.values) ...[
          section.slug,
          section.path,
          section.label(en),
        ],
      ].map((s) => s.toLowerCase()).toList();

      for (final forbidden in forbiddenTerms) {
        expect(
          allPathsAndLabels.where((item) => item.contains(forbidden)),
          isEmpty,
          reason: 'Router must not contain removed entry "$forbidden"',
        );
      }
    });

    test('includes an unwired /sign-in placeholder route', () {
      final router = buildAdminRouter();
      addTearDown(router.dispose);

      final topLevelPaths = router.configuration.routes
          .whereType<GoRoute>()
          .map((r) => r.path)
          .toList();
      expect(topLevelPaths, contains(AdminRoutes.signIn));
    });
  });

  group('Admin router widget navigation', () {
    testWidgets('opens every More section placeholder and omits removed sections', (
      tester,
    ) async {
      await tester.pumpWidget(buildAdminRoot());
      await tester.pumpAndSettle();

      // Starts on Today, not redirected to /sign-in yet.
      expect(find.byType(TodayScreen), findsOneWidget);

      // Switch to More tab.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(en.tabMore),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsOneWidget);

      for (final section in MoreSection.values) {
        final label = section.label(en);
        final rowKey = find.byKey(ValueKey<String>('more-${section.slug}'));
        await tester.scrollUntilVisible(
          rowKey,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(rowKey);
        await tester.pumpAndSettle();

        expect(find.text(label), findsOneWidget);
        expect(find.text('Delivery partners'), findsNothing);
        expect(find.text('Cash handovers'), findsNothing);
        expect(find.text('Dispatch'), findsNothing);

        await tester.tap(rowKey);
        await tester.pumpAndSettle();

        expect(find.byType(MoreSectionScreen), findsOneWidget);
        expect(find.byType(EmptyState), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(label),
          ),
          findsOneWidget,
        );

        // Tap More tab again to pop back to /more root.
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(en.tabMore),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MoreScreen), findsOneWidget);
      }
    });

    testWidgets('/sign-in placeholder route renders when navigated directly', (
      tester,
    ) async {
      final router = buildAdminRouter(initialLocation: AdminRoutes.signIn);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [routerProvider.overrideWithValue(router)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.text(en.signInEmptyTitle), findsOneWidget);
    });
  });
}
