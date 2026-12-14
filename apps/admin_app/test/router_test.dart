import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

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

    test(
      'defines all 16 More sections and excludes partner/dispatch entries',
      () {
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
          for (final tab in AdminTab.values) ...[tab.path, tab.label(en)],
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
      },
    );

    test('includes /sign-in and /splash top-level routes', () {
      final router = buildAdminRouter();
      addTearDown(router.dispose);

      final topLevelPaths = router.configuration.routes
          .whereType<GoRoute>()
          .map((r) => r.path)
          .toList();
      expect(topLevelPaths, contains(AdminRoutes.signIn));
      expect(topLevelPaths, contains(AdminRoutes.splash));
    });
  });

  group('Admin router widget navigation', () {
    testWidgets('opens every More section screen and omits removed sections', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TodayScreen), findsOneWidget);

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

        switch (section) {
          case MoreSection.customers:
            expect(find.byType(CustomersScreen), findsOneWidget);
          case MoreSection.payments:
            expect(find.byType(PaymentsScreen), findsOneWidget);
          case MoreSection.dues:
            expect(find.byType(DuesScreen), findsOneWidget);
          case MoreSection.issues:
            expect(find.byType(IssuesScreen), findsOneWidget);
          case MoreSection.catalogue:
            expect(find.byType(CatalogueScreen), findsOneWidget);
          case MoreSection.promotions:
            expect(find.byType(PromotionsScreen), findsOneWidget);
          case MoreSection.banners:
            expect(find.byType(BannersScreen), findsOneWidget);
          case MoreSection.campaigns:
            expect(find.byType(CampaignsScreen), findsOneWidget);
          case MoreSection.referrals:
            expect(find.byType(ReferralsScreen), findsOneWidget);
          case MoreSection.insights:
            expect(find.byType(InsightsScreen), findsOneWidget);
          case MoreSection.outsideArea:
            expect(find.byType(OutsideAreaScreen), findsOneWidget);
          case MoreSection.notificationLog:
            expect(find.byType(NotificationLogScreen), findsOneWidget);
          case MoreSection.settings:
            expect(find.byType(SettingsScreen), findsOneWidget);
          case MoreSection.staff:
            expect(find.byType(StaffScreen), findsOneWidget);
          case MoreSection.appVersions:
            expect(find.byType(AppVersionsScreen), findsOneWidget);
          case MoreSection.auditLog:
            expect(find.byType(AuditScreen), findsOneWidget);
        }
        expect(
          find.descendant(of: find.byType(AppBar), matching: find.text(label)),
          findsOneWidget,
        );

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

    testWidgets('/sign-in route renders sign-in form when signed out', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedOut();
      addTearDown(auth.dispose);

      final router = buildAdminRouter(
        initialLocation: AdminRoutes.signIn,
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            routerProvider.overrideWithValue(router),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.text(en.signInEmailLabel), findsOneWidget);
      expect(find.text(en.signInPasswordLabel), findsOneWidget);
    });
  });

  group('Admin router auth redirects', () {
    testWidgets(
      'shows plain splash while session is loading, without flashing sign-in',
      (tester) async {
        final auth = FakeAuthRepository.loading();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [authRepositoryProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pump();

        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(SignInScreen), findsNothing);

        auth.finishLoading(user: testAdminUser());
        await tester.pumpAndSettle();

        expect(find.byType(TodayScreen), findsOneWidget);
      },
    );

    testWidgets('redirects signed-out users from /today to /sign-in', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedOut();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(TodayScreen), findsNothing);
    });

    testWidgets('redirects signed-in admin on /sign-in to /today', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn(
        user: testAdminUser(role: Role.admin),
      );
      addTearDown(auth.dispose);

      final router = buildAdminRouter(
        initialLocation: AdminRoutes.signIn,
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            routerProvider.overrideWithValue(router),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byType(SignInScreen), findsNothing);
    });

    testWidgets(
      'signs out customer role immediately and shows staff-only message',
      (tester) async {
        final auth = FakeAuthRepository(
          user: testAdminUser(role: Role.customer),
          phase: AuthPhase.signedIn,
          activeToken: 'customer-token',
        );
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [authRepositoryProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SignInScreen), findsOneWidget);
        expect(find.byType(TodayScreen), findsNothing);
        expect(
          find.text('This app is for IronDost staff only.'),
          findsOneWidget,
        );
        expect(auth.isSignedIn, isFalse);
        expect(auth.signOutCalls, greaterThanOrEqualTo(1));
      },
    );

    testWidgets('Me tab Sign out asks confirmation and redirects to /sign-in', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn(
        user: testAdminUser(
          name: 'Kiran Verma',
          email: 'kiran@irondost.in',
          role: Role.superAdmin,
        ),
      );
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(en.tabMe),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kiran Verma'), findsOneWidget);
      expect(find.text('kiran@irondost.in'), findsOneWidget);
      expect(find.text(en.roleSuperAdmin), findsOneWidget);

      final signOutRow = find.byKey(const ValueKey<String>('me-sign-out'));
      await tester.ensureVisible(signOutRow);
      await tester.tap(signOutRow);
      await tester.pumpAndSettle();

      expect(find.text(en.meSignOutConfirmTitle), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('me-sign-out-confirm')),
      );
      await tester.pumpAndSettle();

      expect(auth.signOutCalls, 1);
      expect(find.byType(SignInScreen), findsOneWidget);
    });
  });
}
