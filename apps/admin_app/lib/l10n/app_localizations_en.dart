// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'IronDost Admin';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonLoading => 'Loading';

  @override
  String get errorDefaultTitle => 'Something went wrong';

  @override
  String get tabToday => 'Today';

  @override
  String get tabOrders => 'Orders';

  @override
  String get tabNewOrder => 'New order';

  @override
  String get tabMore => 'More';

  @override
  String get tabMe => 'Me';

  @override
  String get todayEmptyTitle => 'Nothing scheduled yet';

  @override
  String get todayEmptyBody =>
      'Pickups, workshop counts and deliveries for today will show up here.';

  @override
  String get ordersEmptyTitle => 'No orders yet';

  @override
  String get ordersEmptyBody =>
      'Search, filter and update every customer order from here.';

  @override
  String get newOrderEmptyTitle => 'Walk-in and phone orders';

  @override
  String get newOrderEmptyBody =>
      'Create an order on behalf of a customer in an upcoming update.';

  @override
  String get meEmptyTitle => 'Admin account';

  @override
  String get meEmptyBody =>
      'Staff sign-in and session details will appear here once connected.';

  @override
  String get environmentSectionTitle => 'Environment';

  @override
  String get environmentFlavorLabel => 'Flavor';

  @override
  String get moreGroupOperations => 'Operations';

  @override
  String get moreGroupStorefront => 'Storefront';

  @override
  String get moreGroupMonitoring => 'Reports and logs';

  @override
  String get moreGroupAdministration => 'Administration';

  @override
  String get moreCustomers => 'Customers';

  @override
  String get morePayments => 'Payments';

  @override
  String get moreDues => 'Dues';

  @override
  String get moreIssues => 'Issues';

  @override
  String get moreCatalogue => 'Catalogue and prices';

  @override
  String get morePromotions => 'Promotions';

  @override
  String get moreBanners => 'Banners';

  @override
  String get moreCampaigns => 'Campaigns';

  @override
  String get moreReferrals => 'Referrals';

  @override
  String get moreInsights => 'Insights';

  @override
  String get moreOutsideArea => 'Outside area';

  @override
  String get moreNotificationLog => 'Notification log';

  @override
  String get moreSettings => 'Settings';

  @override
  String get moreStaff => 'Staff';

  @override
  String get moreAppVersions => 'App versions';

  @override
  String get moreAuditLog => 'Audit log';

  @override
  String get placeholderEmptyTitle => 'Coming soon';

  @override
  String placeholderEmptyBody(String section) {
    return '$section will be connected to the admin API in a follow-up task.';
  }

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInEmptyTitle => 'Staff sign-in';

  @override
  String get signInEmptyBody =>
      'Phone verification for IronDost admins arrives with authentication setup.';
}
