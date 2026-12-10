import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/crash_log.dart';
import '../features/auth/auth_repository.dart';
import '../l10n/l10n.dart';
import 'screens/admin_screens.dart';
import 'shell.dart';

/// Named route paths for IronDost Admin.
abstract final class AdminRoutes {
  static const String splash = '/splash';
  static const String today = '/today';
  static const String orders = '/orders';
  static const String newOrder = '/new';
  static const String more = '/more';
  static const String me = '/me';
  static const String signIn = '/sign-in';
  static const String paymentsMix = '$more/payments/mix';

  static String orderDetail(String id) => '$orders/$id';
  static String customerDetail(String id) => '$more/customers/$id';
  static String issueDetail(String id) => '$more/issues/$id';
}

/// The five primary bottom-navigation destinations in display order.
enum AdminTab {
  today(
    path: AdminRoutes.today,
    icon: Icons.today_outlined,
    selectedIcon: Icons.today,
  ),
  orders(
    path: AdminRoutes.orders,
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
  ),
  newOrder(
    path: AdminRoutes.newOrder,
    icon: Icons.add_circle_outline,
    selectedIcon: Icons.add_circle,
  ),
  more(
    path: AdminRoutes.more,
    icon: Icons.apps_outlined,
    selectedIcon: Icons.apps,
  ),
  me(
    path: AdminRoutes.me,
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
  );

  const AdminTab({
    required this.path,
    required this.icon,
    required this.selectedIcon,
  });

  final String path;
  final IconData icon;
  final IconData selectedIcon;

  String label(AppLocalizations l10n) => switch (this) {
    AdminTab.today => l10n.tabToday,
    AdminTab.orders => l10n.tabOrders,
    AdminTab.newOrder => l10n.tabNewOrder,
    AdminTab.more => l10n.tabMore,
    AdminTab.me => l10n.tabMe,
  };
}

/// Visual groupings on the More tab, ordered so the 16 sections flow monotonically top to bottom.
enum MoreGroup {
  operations,
  storefront,
  monitoring,
  administration;

  String label(AppLocalizations l10n) => switch (this) {
    MoreGroup.operations => l10n.moreGroupOperations,
    MoreGroup.storefront => l10n.moreGroupStorefront,
    MoreGroup.monitoring => l10n.moreGroupMonitoring,
    MoreGroup.administration => l10n.moreGroupAdministration,
  };
}

/// The 16 admin sections reachable from the More tab (partner/dispatch entries excluded).
enum MoreSection {
  customers(
    slug: 'customers',
    group: MoreGroup.operations,
    icon: Icons.people_outline,
  ),
  payments(
    slug: 'payments',
    group: MoreGroup.operations,
    icon: Icons.payments_outlined,
  ),
  dues(
    slug: 'dues',
    group: MoreGroup.operations,
    icon: Icons.account_balance_wallet_outlined,
  ),
  issues(
    slug: 'issues',
    group: MoreGroup.operations,
    icon: Icons.report_outlined,
  ),
  catalogue(
    slug: 'catalogue',
    group: MoreGroup.storefront,
    icon: Icons.sell_outlined,
  ),
  promotions(
    slug: 'promotions',
    group: MoreGroup.storefront,
    icon: Icons.percent,
  ),
  banners(
    slug: 'banners',
    group: MoreGroup.storefront,
    icon: Icons.image_outlined,
  ),
  campaigns(
    slug: 'campaigns',
    group: MoreGroup.storefront,
    icon: Icons.campaign_outlined,
  ),
  referrals(
    slug: 'referrals',
    group: MoreGroup.storefront,
    icon: Icons.card_giftcard_outlined,
  ),
  insights(
    slug: 'insights',
    group: MoreGroup.monitoring,
    icon: Icons.bar_chart_outlined,
  ),
  outsideArea(
    slug: 'outside-area',
    group: MoreGroup.monitoring,
    icon: Icons.location_off_outlined,
  ),
  notificationLog(
    slug: 'notification-log',
    group: MoreGroup.monitoring,
    icon: Icons.notifications_outlined,
  ),
  settings(
    slug: 'settings',
    group: MoreGroup.administration,
    icon: Icons.settings_outlined,
  ),
  staff(
    slug: 'staff',
    group: MoreGroup.administration,
    icon: Icons.shield_outlined,
  ),
  appVersions(
    slug: 'app-versions',
    group: MoreGroup.administration,
    icon: Icons.smartphone_outlined,
  ),
  auditLog(
    slug: 'audit-log',
    group: MoreGroup.administration,
    icon: Icons.history,
  );

  const MoreSection({
    required this.slug,
    required this.group,
    required this.icon,
  });

  final String slug;
  final MoreGroup group;
  final IconData icon;

  String get path => '${AdminRoutes.more}/$slug';

  static List<MoreSection> forGroup(MoreGroup group) =>
      MoreSection.values.where((section) => section.group == group).toList();

  String label(AppLocalizations l10n) => switch (this) {
    MoreSection.customers => l10n.moreCustomers,
    MoreSection.payments => l10n.morePayments,
    MoreSection.dues => l10n.moreDues,
    MoreSection.issues => l10n.moreIssues,
    MoreSection.catalogue => l10n.moreCatalogue,
    MoreSection.promotions => l10n.morePromotions,
    MoreSection.banners => l10n.moreBanners,
    MoreSection.campaigns => l10n.moreCampaigns,
    MoreSection.referrals => l10n.moreReferrals,
    MoreSection.insights => l10n.moreInsights,
    MoreSection.outsideArea => l10n.moreOutsideArea,
    MoreSection.notificationLog => l10n.moreNotificationLog,
    MoreSection.settings => l10n.moreSettings,
    MoreSection.staff => l10n.moreStaff,
    MoreSection.appVersions => l10n.moreAppVersions,
    MoreSection.auditLog => l10n.moreAuditLog,
  };
}

/// Pure route guard for IronDost Admin:
/// - Restoring session -> `/splash` (plain logo + spinner, avoiding a sign-in flash)
/// - Non-staff role -> schedules immediate sign-out with staff-only notice and redirects to `/sign-in`
/// - Signed out -> `/sign-in`
/// - Signed-in staff on `/sign-in` or `/splash` -> `/today`
String? adminRedirectFor({
  required AuthRepository auth,
  required String location,
}) {
  if (auth.isLoading) {
    return location == AdminRoutes.splash ? null : AdminRoutes.splash;
  }

  final user = auth.currentUser;
  if (user != null && !isStaffRole(user.role)) {
    unawaited(Future<void>.microtask(auth.rejectNonStaff));
    return location == AdminRoutes.signIn ? null : AdminRoutes.signIn;
  }

  if (!auth.isSignedIn) {
    return location == AdminRoutes.signIn ? null : AdminRoutes.signIn;
  }

  if (location == AdminRoutes.signIn || location == AdminRoutes.splash) {
    return AdminRoutes.today;
  }
  return null;
}

/// Builds the admin [GoRouter]. When [auth] is supplied, attaches auth redirects and refresh notifications.
GoRouter buildAdminRouter({
  String initialLocation = AdminRoutes.today,
  AuthRepository? auth,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    observers: <NavigatorObserver>[CrashLogObserver()],
    refreshListenable: auth,
    redirect: auth == null
        ? null
        : (_, state) =>
              adminRedirectFor(auth: auth, location: state.matchedLocation),
    routes: [
      GoRoute(
        path: AdminRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AdminRoutes.signIn,
        builder: (_, _) => const SignInScreen(),
      ),
      GoRoute(path: '/new-order', redirect: (_, _) => AdminRoutes.newOrder),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AdminRoutes.today,
                builder: (_, _) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AdminRoutes.orders,
                builder: (_, state) =>
                    OrdersScreen(queryParameters: state.uri.queryParameters),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) =>
                        OrderDetailScreen(orderId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AdminRoutes.newOrder,
                builder: (_, _) => const NewOrderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AdminRoutes.more,
                builder: (_, _) => const MoreScreen(),
                routes: [
                  for (final section in MoreSection.values)
                    switch (section) {
                      MoreSection.customers => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const CustomersScreen(),
                        routes: [
                          GoRoute(
                            path: ':id',
                            parentNavigatorKey: rootNavigatorKey,
                            builder: (_, state) => CustomerDetailScreen(
                              customerId: state.pathParameters['id']!,
                            ),
                          ),
                        ],
                      ),
                      MoreSection.payments => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const PaymentsScreen(),
                        routes: [
                          GoRoute(
                            path: 'mix',
                            parentNavigatorKey: rootNavigatorKey,
                            builder: (_, _) => const PaymentMixScreen(),
                          ),
                        ],
                      ),
                      MoreSection.dues => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const DuesScreen(),
                      ),
                      MoreSection.issues => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const IssuesScreen(),
                        routes: [
                          GoRoute(
                            path: ':id',
                            parentNavigatorKey: rootNavigatorKey,
                            builder: (_, state) => IssueDetailScreen(
                              issueId: state.pathParameters['id']!,
                            ),
                          ),
                        ],
                      ),
                      MoreSection.catalogue => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const CatalogueScreen(),
                      ),
                      MoreSection.promotions => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const PromotionsScreen(),
                      ),
                      MoreSection.banners => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const BannersScreen(),
                      ),
                      MoreSection.campaigns => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const CampaignsScreen(),
                      ),
                      MoreSection.referrals => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const ReferralsScreen(),
                      ),
                      MoreSection.insights => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const InsightsScreen(),
                      ),
                      MoreSection.outsideArea => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const OutsideAreaScreen(),
                      ),
                      MoreSection.notificationLog => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const NotificationLogScreen(),
                      ),
                      MoreSection.settings => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const SettingsScreen(),
                      ),
                      MoreSection.staff => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const StaffScreen(),
                      ),
                      MoreSection.appVersions => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const AppVersionsScreen(),
                      ),
                      MoreSection.auditLog => GoRoute(
                        path: section.slug,
                        builder: (_, _) => const AuditScreen(),
                      ),
                    },
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AdminRoutes.me,
                builder: (_, _) => const MeScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final router = buildAdminRouter(auth: auth);
  ref.onDispose(router.dispose);
  return router;
});
