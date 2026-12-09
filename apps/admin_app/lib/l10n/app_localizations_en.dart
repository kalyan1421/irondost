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
  String get commonCancel => 'Cancel';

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

  @override
  String get signInSubtitle => 'Sign in with your IronDost staff account.';

  @override
  String get signInEmailLabel => 'Email';

  @override
  String get signInEmailHint => 'name@irondost.in';

  @override
  String get signInEmailRequired => 'Enter your email address.';

  @override
  String get signInEmailInvalid => 'Enter a valid email address.';

  @override
  String get signInPasswordLabel => 'Password';

  @override
  String get signInPasswordRequired => 'Enter your password.';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String get signInSubmitButton => 'Sign in';

  @override
  String get signInErrorStaffOnly => 'This app is for IronDost staff only.';

  @override
  String get signInErrorFirebaseDisabled =>
      'Email sign-in needs Firebase, which is not set up in this build';

  @override
  String get signInErrorWrongPassword => 'Incorrect email or password.';

  @override
  String get signInErrorTooManyTries =>
      'Too many sign-in attempts. Wait a few minutes and try again.';

  @override
  String get signInErrorOffline =>
      'You are offline. Check your internet connection and try again.';

  @override
  String get signInErrorTimeout =>
      'The server took too long to respond. Try again.';

  @override
  String get signInErrorAccountDisabled =>
      'This admin account has been disabled.';

  @override
  String get signInErrorNotRegistered =>
      'This account is not registered. Ask a super admin to add you.';

  @override
  String get signInErrorServer =>
      'Could not reach IronDost right now. Try again shortly.';

  @override
  String get signInDevSectionTitle => 'Dev sign-in';

  @override
  String get signInDevSectionBody =>
      'Local API bypass (requires AUTH_DEV_BYPASS=true).';

  @override
  String get signInDevPhoneLabel => 'Admin phone';

  @override
  String get signInDevPhoneHint => '+91 98765 43210';

  @override
  String get signInDevPhoneRequired => 'Enter an Indian mobile number.';

  @override
  String get signInDevPhoneInvalid =>
      'Enter a valid 10-digit Indian mobile number.';

  @override
  String get signInDevSubmitButton => 'Sign in with dev token';

  @override
  String get splashRestoreFailedTitle => 'Could not verify session';

  @override
  String get apiErrorOffline =>
      'No internet connection. Check your network and try again.';

  @override
  String get apiErrorTimeout => 'The request timed out. Try again.';

  @override
  String get apiErrorUnauthorized => 'Your session expired. Sign in again.';

  @override
  String get apiErrorTooManyRequests =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get apiErrorServer => 'Server error. Try again shortly.';

  @override
  String get apiErrorRejected => 'Request could not be completed.';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleSuperAdmin => 'Super admin';

  @override
  String get meUnnamedAdmin => 'IronDost Staff';

  @override
  String get meVersionLabel => 'App version';

  @override
  String meVersionFlavorValue(String version, String flavor) {
    return '$version ($flavor)';
  }

  @override
  String get meLiveUpdatesConnected => 'Live updates: connected';

  @override
  String get meLiveUpdatesDisconnected => 'Live updates: disconnected';

  @override
  String get meSignOutButton => 'Sign out';

  @override
  String get meSignOutConfirmTitle => 'Sign out?';

  @override
  String get meSignOutConfirmBody =>
      'You will need to sign in again to manage orders.';

  @override
  String orderDetailPlaceholderTitle(String orderId) {
    return 'Order $orderId';
  }

  @override
  String orderDetailPlaceholderBody(String orderId) {
    return 'Full order details for $orderId arrive in the next update.';
  }

  @override
  String get notificationChannelOrdersName => 'Orders';

  @override
  String get notificationChannelOrdersDescription =>
      'New orders, payment alerts, and customer issues.';

  @override
  String get updateRequiredTitle => 'Update IronDost Admin';

  @override
  String updateRequiredBody(String installedVersion, String minVersion) {
    return 'This build ($installedVersion) is below the minimum supported version ($minVersion). Update to continue.';
  }

  @override
  String get updateBannerTitle => 'Update available';

  @override
  String updateBannerBody(String latestVersion) {
    return 'Version $latestVersion of IronDost Admin is available.';
  }

  @override
  String get updateActionButton => 'Update';

  @override
  String get updateDismissTooltip => 'Dismiss update notice';
}
