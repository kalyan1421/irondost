import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Application title.
  ///
  /// In en, this message translates to:
  /// **'IronDost Admin'**
  String get appTitle;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @errorDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorDefaultTitle;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get tabOrders;

  /// No description provided for @tabNewOrder.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get tabNewOrder;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @tabMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get tabMe;

  /// No description provided for @todayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled yet'**
  String get todayEmptyTitle;

  /// No description provided for @todayEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pickups, workshop counts and deliveries for today will show up here.'**
  String get todayEmptyBody;

  /// No description provided for @ordersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get ordersEmptyTitle;

  /// No description provided for @ordersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Search, filter and update every customer order from here.'**
  String get ordersEmptyBody;

  /// No description provided for @newOrderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Walk-in and phone orders'**
  String get newOrderEmptyTitle;

  /// No description provided for @newOrderEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an order on behalf of a customer in an upcoming update.'**
  String get newOrderEmptyBody;

  /// No description provided for @meEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin account'**
  String get meEmptyTitle;

  /// No description provided for @meEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Staff sign-in and session details will appear here once connected.'**
  String get meEmptyBody;

  /// No description provided for @environmentSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get environmentSectionTitle;

  /// No description provided for @environmentFlavorLabel.
  ///
  /// In en, this message translates to:
  /// **'Flavor'**
  String get environmentFlavorLabel;

  /// No description provided for @moreGroupOperations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get moreGroupOperations;

  /// No description provided for @moreGroupStorefront.
  ///
  /// In en, this message translates to:
  /// **'Storefront'**
  String get moreGroupStorefront;

  /// No description provided for @moreGroupMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Reports and logs'**
  String get moreGroupMonitoring;

  /// No description provided for @moreGroupAdministration.
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get moreGroupAdministration;

  /// No description provided for @moreCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get moreCustomers;

  /// No description provided for @morePayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get morePayments;

  /// No description provided for @moreDues.
  ///
  /// In en, this message translates to:
  /// **'Dues'**
  String get moreDues;

  /// No description provided for @moreIssues.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get moreIssues;

  /// No description provided for @moreCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue and prices'**
  String get moreCatalogue;

  /// No description provided for @morePromotions.
  ///
  /// In en, this message translates to:
  /// **'Promotions'**
  String get morePromotions;

  /// No description provided for @moreBanners.
  ///
  /// In en, this message translates to:
  /// **'Banners'**
  String get moreBanners;

  /// No description provided for @moreCampaigns.
  ///
  /// In en, this message translates to:
  /// **'Campaigns'**
  String get moreCampaigns;

  /// No description provided for @moreReferrals.
  ///
  /// In en, this message translates to:
  /// **'Referrals'**
  String get moreReferrals;

  /// No description provided for @moreInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get moreInsights;

  /// No description provided for @moreOutsideArea.
  ///
  /// In en, this message translates to:
  /// **'Outside area'**
  String get moreOutsideArea;

  /// No description provided for @moreNotificationLog.
  ///
  /// In en, this message translates to:
  /// **'Notification log'**
  String get moreNotificationLog;

  /// No description provided for @moreSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get moreSettings;

  /// No description provided for @moreStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get moreStaff;

  /// No description provided for @moreAppVersions.
  ///
  /// In en, this message translates to:
  /// **'App versions'**
  String get moreAppVersions;

  /// No description provided for @moreAuditLog.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get moreAuditLog;

  /// No description provided for @placeholderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get placeholderEmptyTitle;

  /// Body copy on a placeholder admin section screen.
  ///
  /// In en, this message translates to:
  /// **'{section} will be connected to the admin API in a follow-up task.'**
  String placeholderEmptyBody(String section);

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff sign-in'**
  String get signInEmptyTitle;

  /// No description provided for @signInEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Phone verification for IronDost admins arrives with authentication setup.'**
  String get signInEmptyBody;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your IronDost staff account.'**
  String get signInSubtitle;

  /// No description provided for @signInEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInEmailLabel;

  /// No description provided for @signInEmailHint.
  ///
  /// In en, this message translates to:
  /// **'name@irondost.in'**
  String get signInEmailHint;

  /// No description provided for @signInEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get signInEmailRequired;

  /// No description provided for @signInEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get signInEmailInvalid;

  /// No description provided for @signInPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPasswordLabel;

  /// No description provided for @signInPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get signInPasswordRequired;

  /// No description provided for @signInShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get signInShowPassword;

  /// No description provided for @signInHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get signInHidePassword;

  /// No description provided for @signInSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInSubmitButton;

  /// No description provided for @signInErrorStaffOnly.
  ///
  /// In en, this message translates to:
  /// **'This app is for IronDost staff only.'**
  String get signInErrorStaffOnly;

  /// No description provided for @signInErrorFirebaseDisabled.
  ///
  /// In en, this message translates to:
  /// **'Email sign-in needs Firebase, which is not set up in this build'**
  String get signInErrorFirebaseDisabled;

  /// No description provided for @signInErrorWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password.'**
  String get signInErrorWrongPassword;

  /// No description provided for @signInErrorTooManyTries.
  ///
  /// In en, this message translates to:
  /// **'Too many sign-in attempts. Wait a few minutes and try again.'**
  String get signInErrorTooManyTries;

  /// No description provided for @signInErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Check your internet connection and try again.'**
  String get signInErrorOffline;

  /// No description provided for @signInErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Try again.'**
  String get signInErrorTimeout;

  /// No description provided for @signInErrorAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This admin account has been disabled.'**
  String get signInErrorAccountDisabled;

  /// No description provided for @signInErrorNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'This account is not registered. Ask a super admin to add you.'**
  String get signInErrorNotRegistered;

  /// No description provided for @signInErrorServer.
  ///
  /// In en, this message translates to:
  /// **'Could not reach IronDost right now. Try again shortly.'**
  String get signInErrorServer;

  /// No description provided for @signInDevSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Dev sign-in'**
  String get signInDevSectionTitle;

  /// No description provided for @signInDevSectionBody.
  ///
  /// In en, this message translates to:
  /// **'Local API bypass (requires AUTH_DEV_BYPASS=true).'**
  String get signInDevSectionBody;

  /// No description provided for @signInDevPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin phone'**
  String get signInDevPhoneLabel;

  /// No description provided for @signInDevPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'+91 98765 43210'**
  String get signInDevPhoneHint;

  /// No description provided for @signInDevPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an Indian mobile number.'**
  String get signInDevPhoneRequired;

  /// No description provided for @signInDevPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit Indian mobile number.'**
  String get signInDevPhoneInvalid;

  /// No description provided for @signInDevSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in with dev token'**
  String get signInDevSubmitButton;

  /// No description provided for @splashRestoreFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not verify session'**
  String get splashRestoreFailedTitle;

  /// No description provided for @apiErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get apiErrorOffline;

  /// No description provided for @apiErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Try again.'**
  String get apiErrorTimeout;

  /// No description provided for @apiErrorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again.'**
  String get apiErrorUnauthorized;

  /// No description provided for @apiErrorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait a moment and try again.'**
  String get apiErrorTooManyRequests;

  /// No description provided for @apiErrorServer.
  ///
  /// In en, this message translates to:
  /// **'Server error. Try again shortly.'**
  String get apiErrorServer;

  /// No description provided for @apiErrorRejected.
  ///
  /// In en, this message translates to:
  /// **'Request could not be completed.'**
  String get apiErrorRejected;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super admin'**
  String get roleSuperAdmin;

  /// No description provided for @meUnnamedAdmin.
  ///
  /// In en, this message translates to:
  /// **'IronDost Staff'**
  String get meUnnamedAdmin;

  /// No description provided for @meVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get meVersionLabel;

  /// Installed version and build flavor on the Me screen.
  ///
  /// In en, this message translates to:
  /// **'{version} ({flavor})'**
  String meVersionFlavorValue(String version, String flavor);

  /// No description provided for @meLiveUpdatesConnected.
  ///
  /// In en, this message translates to:
  /// **'Live updates: connected'**
  String get meLiveUpdatesConnected;

  /// No description provided for @meLiveUpdatesDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Live updates: disconnected'**
  String get meLiveUpdatesDisconnected;

  /// No description provided for @meSignOutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get meSignOutButton;

  /// No description provided for @meSignOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get meSignOutConfirmTitle;

  /// No description provided for @meSignOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to manage orders.'**
  String get meSignOutConfirmBody;

  /// Title for the order detail placeholder screen.
  ///
  /// In en, this message translates to:
  /// **'Order {orderId}'**
  String orderDetailPlaceholderTitle(String orderId);

  /// Body copy on the order detail placeholder screen.
  ///
  /// In en, this message translates to:
  /// **'Full order details for {orderId} arrive in the next update.'**
  String orderDetailPlaceholderBody(String orderId);

  /// No description provided for @notificationChannelOrdersName.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get notificationChannelOrdersName;

  /// No description provided for @notificationChannelOrdersDescription.
  ///
  /// In en, this message translates to:
  /// **'New orders, payment alerts, and customer issues.'**
  String get notificationChannelOrdersDescription;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update IronDost Admin'**
  String get updateRequiredTitle;

  /// Default body on the blocking update screen.
  ///
  /// In en, this message translates to:
  /// **'This build ({installedVersion}) is below the minimum supported version ({minVersion}). Update to continue.'**
  String updateRequiredBody(String installedVersion, String minVersion);

  /// No description provided for @updateBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateBannerTitle;

  /// Default body on the optional update banner.
  ///
  /// In en, this message translates to:
  /// **'Version {latestVersion} of IronDost Admin is available.'**
  String updateBannerBody(String latestVersion);

  /// No description provided for @updateActionButton.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateActionButton;

  /// No description provided for @updateDismissTooltip.
  ///
  /// In en, this message translates to:
  /// **'Dismiss update notice'**
  String get updateDismissTooltip;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
