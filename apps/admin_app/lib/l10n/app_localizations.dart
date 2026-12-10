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

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get commonFree;

  /// No description provided for @commonUnnamedCustomer.
  ///
  /// In en, this message translates to:
  /// **'Unnamed customer'**
  String get commonUnnamedCustomer;

  /// No description provided for @commonNoNumberYet.
  ///
  /// In en, this message translates to:
  /// **'No number yet'**
  String get commonNoNumberYet;

  /// No description provided for @commonExpress.
  ///
  /// In en, this message translates to:
  /// **'Express'**
  String get commonExpress;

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
  /// **'Nothing scheduled today'**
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
  /// **'Orders placed in the app or by phone appear here.'**
  String get ordersEmptyBody;

  /// No description provided for @ordersFilteredEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No orders match these filters'**
  String get ordersFilteredEmptyTitle;

  /// No description provided for @ordersFilteredEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or clear the filters.'**
  String get ordersFilteredEmptyBody;

  /// No description provided for @ordersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Order number, phone or name'**
  String get ordersSearchHint;

  /// No description provided for @ordersSearchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get ordersSearchClearTooltip;

  /// No description provided for @ordersTabActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ordersTabActive;

  /// No description provided for @ordersTabPickups.
  ///
  /// In en, this message translates to:
  /// **'Pickups'**
  String get ordersTabPickups;

  /// No description provided for @ordersTabWorkshop.
  ///
  /// In en, this message translates to:
  /// **'At workshop'**
  String get ordersTabWorkshop;

  /// No description provided for @ordersTabDeliveries.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get ordersTabDeliveries;

  /// No description provided for @ordersTabDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get ordersTabDelivered;

  /// No description provided for @ordersTabCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get ordersTabCancelled;

  /// No description provided for @ordersTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ordersTabAll;

  /// No description provided for @ordersFilterRefundDue.
  ///
  /// In en, this message translates to:
  /// **'Refund due'**
  String get ordersFilterRefundDue;

  /// No description provided for @ordersFilterApprovalPending.
  ///
  /// In en, this message translates to:
  /// **'Price approval pending'**
  String get ordersFilterApprovalPending;

  /// No description provided for @ordersFilterBalanceDue.
  ///
  /// In en, this message translates to:
  /// **'Balance due'**
  String get ordersFilterBalanceDue;

  /// No description provided for @ordersFilterLateOrders.
  ///
  /// In en, this message translates to:
  /// **'Late orders'**
  String get ordersFilterLateOrders;

  /// No description provided for @ordersFilterLateAll.
  ///
  /// In en, this message translates to:
  /// **'All timings'**
  String get ordersFilterLateAll;

  /// No description provided for @ordersFilterPickupOverdue.
  ///
  /// In en, this message translates to:
  /// **'Pickup overdue'**
  String get ordersFilterPickupOverdue;

  /// No description provided for @ordersFilterReturnOverdue.
  ///
  /// In en, this message translates to:
  /// **'Return overdue'**
  String get ordersFilterReturnOverdue;

  /// No description provided for @ordersFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get ordersFilterStatus;

  /// No description provided for @ordersFilterAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'Any status'**
  String get ordersFilterAllStatuses;

  /// No description provided for @ordersFilterDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get ordersFilterDates;

  /// No description provided for @ordersDateTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Date type'**
  String get ordersDateTypeLabel;

  /// No description provided for @ordersDateTypePickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup date'**
  String get ordersDateTypePickup;

  /// No description provided for @ordersDateTypeDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery date'**
  String get ordersDateTypeDelivery;

  /// No description provided for @ordersDateTypeCreated.
  ///
  /// In en, this message translates to:
  /// **'Order placed'**
  String get ordersDateTypeCreated;

  /// No description provided for @ordersDateFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get ordersDateFromLabel;

  /// No description provided for @ordersDateToLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get ordersDateToLabel;

  /// No description provided for @ordersDateNotSet.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get ordersDateNotSet;

  /// No description provided for @ordersDateClearButton.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get ordersDateClearButton;

  /// No description provided for @ordersDateApplyButton.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get ordersDateApplyButton;

  /// No description provided for @ordersClearFiltersButton.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get ordersClearFiltersButton;

  /// No description provided for @ordersLoadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more orders'**
  String get ordersLoadMoreButton;

  /// No description provided for @ordersRowPickupSchedule.
  ///
  /// In en, this message translates to:
  /// **'Pickup {date} · {slot}'**
  String ordersRowPickupSchedule(String date, String slot);

  /// No description provided for @ordersRowDeliverySchedule.
  ///
  /// In en, this message translates to:
  /// **'Delivery {date} · {slot}'**
  String ordersRowDeliverySchedule(String date, String slot);

  /// No description provided for @ordersRowAmountDue.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String ordersRowAmountDue(String amount);

  /// No description provided for @ordersDateChipRange.
  ///
  /// In en, this message translates to:
  /// **'{type}: {range}'**
  String ordersDateChipRange(String type, String range);

  /// No description provided for @newOrderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Find or add a customer'**
  String get newOrderEmptyTitle;

  /// No description provided for @newOrderEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Search by phone or name, or create a new customer to start a phone order.'**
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

  /// No description provided for @placeholderEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This screen is on its way. Use the web admin for now.'**
  String get placeholderEmptyBody;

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

  /// No description provided for @meLiveUpdatesConnecting.
  ///
  /// In en, this message translates to:
  /// **'Live updates: connecting'**
  String get meLiveUpdatesConnecting;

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

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting pickup'**
  String get statusPending;

  /// No description provided for @statusPickupAssigned.
  ///
  /// In en, this message translates to:
  /// **'Pickup assigned'**
  String get statusPickupAssigned;

  /// No description provided for @statusPickedUp.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get statusPickedUp;

  /// No description provided for @statusProcessing.
  ///
  /// In en, this message translates to:
  /// **'At workshop'**
  String get statusProcessing;

  /// No description provided for @statusReadyForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Ready for delivery'**
  String get statusReadyForDelivery;

  /// No description provided for @statusDeliveryAssigned.
  ///
  /// In en, this message translates to:
  /// **'Delivery assigned'**
  String get statusDeliveryAssigned;

  /// No description provided for @statusOutForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get statusOutForDelivery;

  /// No description provided for @statusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get statusDelivered;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @paymentStatusUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get paymentStatusUnpaid;

  /// No description provided for @paymentStatusPartiallyPaid.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get paymentStatusPartiallyPaid;

  /// No description provided for @paymentStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentStatusPaid;

  /// No description provided for @paymentStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get paymentStatusRefunded;

  /// No description provided for @paymentMethodCod.
  ///
  /// In en, this message translates to:
  /// **'Cash on delivery'**
  String get paymentMethodCod;

  /// No description provided for @paymentMethodOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get paymentMethodOnline;

  /// No description provided for @paymentProviderCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentProviderCash;

  /// No description provided for @paymentProviderRazorpay.
  ///
  /// In en, this message translates to:
  /// **'Razorpay'**
  String get paymentProviderRazorpay;

  /// No description provided for @paymentProviderUpiShop.
  ///
  /// In en, this message translates to:
  /// **'UPI to the shop QR'**
  String get paymentProviderUpiShop;

  /// No description provided for @dueStatePayAtDelivery.
  ///
  /// In en, this message translates to:
  /// **'Pay at delivery'**
  String get dueStatePayAtDelivery;

  /// No description provided for @dueStateAfterDelivery.
  ///
  /// In en, this message translates to:
  /// **'Due after delivery'**
  String get dueStateAfterDelivery;

  /// No description provided for @todayNextUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get todayNextUpTitle;

  /// No description provided for @todayLegPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get todayLegPickup;

  /// No description provided for @todayLegDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get todayLegDelivery;

  /// No description provided for @todayNeedsAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get todayNeedsAttentionTitle;

  /// No description provided for @todayAttentionOpenIssues.
  ///
  /// In en, this message translates to:
  /// **'Open issues'**
  String get todayAttentionOpenIssues;

  /// No description provided for @todayAttentionPriceApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for price approval'**
  String get todayAttentionPriceApproval;

  /// No description provided for @todayAttentionRefundsDue.
  ///
  /// In en, this message translates to:
  /// **'Refunds due'**
  String get todayAttentionRefundsDue;

  /// No description provided for @todayAttentionUndeliveredAlerts.
  ///
  /// In en, this message translates to:
  /// **'Undelivered alerts'**
  String get todayAttentionUndeliveredAlerts;

  /// No description provided for @todaySectionPickups.
  ///
  /// In en, this message translates to:
  /// **'Pickups today'**
  String get todaySectionPickups;

  /// No description provided for @todaySectionWorkshop.
  ///
  /// In en, this message translates to:
  /// **'At the workshop'**
  String get todaySectionWorkshop;

  /// No description provided for @todaySectionDeliveries.
  ///
  /// In en, this message translates to:
  /// **'Deliveries today'**
  String get todaySectionDeliveries;

  /// No description provided for @todaySectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'None right now'**
  String get todaySectionEmpty;

  /// No description provided for @orderDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderDetailTitle;

  /// No description provided for @orderNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Order not found'**
  String get orderNotFoundTitle;

  /// No description provided for @orderNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This order could not be found. It may have been removed.'**
  String get orderNotFoundBody;

  /// No description provided for @orderPlacedByPhone.
  ///
  /// In en, this message translates to:
  /// **'Placed {when} by phone'**
  String orderPlacedByPhone(String when);

  /// No description provided for @orderPlacedInApp.
  ///
  /// In en, this message translates to:
  /// **'Placed {when} in the app'**
  String orderPlacedInApp(String when);

  /// No description provided for @orderTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get orderTotalLabel;

  /// No description provided for @orderPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderPaidLabel;

  /// No description provided for @orderDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get orderDueLabel;

  /// No description provided for @orderRefundedLabel.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get orderRefundedLabel;

  /// No description provided for @orderRefundDueBanner.
  ///
  /// In en, this message translates to:
  /// **'Paid {paid} but cancelled. Refund due ({due}).'**
  String orderRefundDueBanner(String paid, String due);

  /// No description provided for @orderDuesAfterDeliveryBanner.
  ///
  /// In en, this message translates to:
  /// **'{due} still due after delivery.'**
  String orderDuesAfterDeliveryBanner(String due);

  /// No description provided for @orderDuesWaivedBanner.
  ///
  /// In en, this message translates to:
  /// **'Dues waived on {when}'**
  String orderDuesWaivedBanner(String when);

  /// No description provided for @orderCustomerSection.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get orderCustomerSection;

  /// No description provided for @orderCustomerDeleted.
  ///
  /// In en, this message translates to:
  /// **'Customer account deleted'**
  String get orderCustomerDeleted;

  /// No description provided for @orderCallButton.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get orderCallButton;

  /// No description provided for @orderAddressSection.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get orderAddressSection;

  /// No description provided for @orderDirectionsButton.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get orderDirectionsButton;

  /// No description provided for @orderLandmarkPrefix.
  ///
  /// In en, this message translates to:
  /// **'Landmark: {landmark}'**
  String orderLandmarkPrefix(String landmark);

  /// No description provided for @orderSameAddressAsPickup.
  ///
  /// In en, this message translates to:
  /// **'Same address as pickup'**
  String get orderSameAddressAsPickup;

  /// No description provided for @orderScheduleSection.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get orderScheduleSection;

  /// No description provided for @orderTurnaroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Turnaround'**
  String get orderTurnaroundLabel;

  /// No description provided for @orderTurnaroundExpressValue.
  ///
  /// In en, this message translates to:
  /// **'{hours} h · Express, due back the next day'**
  String orderTurnaroundExpressValue(String hours);

  /// No description provided for @orderTurnaroundStandardValue.
  ///
  /// In en, this message translates to:
  /// **'{hours} h from pickup'**
  String orderTurnaroundStandardValue(String hours);

  /// No description provided for @orderDeliveryTooSoonWarning.
  ///
  /// In en, this message translates to:
  /// **'After item changes, the booked delivery is sooner than turnaround allows.'**
  String get orderDeliveryTooSoonWarning;

  /// No description provided for @orderInstructionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Pickup instructions'**
  String get orderInstructionsLabel;

  /// No description provided for @orderAreaOverrideLabel.
  ///
  /// In en, this message translates to:
  /// **'Booked outside the service area'**
  String get orderAreaOverrideLabel;

  /// No description provided for @orderCapacityOverrideLabel.
  ///
  /// In en, this message translates to:
  /// **'Booked into a full window'**
  String get orderCapacityOverrideLabel;

  /// No description provided for @orderCancelReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancellation reason'**
  String get orderCancelReasonLabel;

  /// No description provided for @orderItemsSection.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get orderItemsSection;

  /// No description provided for @orderSubtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get orderSubtotalLabel;

  /// No description provided for @orderDiscountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get orderDiscountLabel;

  /// No description provided for @orderDiscountWithPromoLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount ({code})'**
  String orderDiscountWithPromoLabel(String code);

  /// No description provided for @orderTravelChargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Travel charge'**
  String get orderTravelChargeLabel;

  /// No description provided for @orderTravelChargeKeptLabel.
  ///
  /// In en, this message translates to:
  /// **'Travel charge (kept)'**
  String get orderTravelChargeKeptLabel;

  /// No description provided for @orderExpressChargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Express charge'**
  String get orderExpressChargeLabel;

  /// No description provided for @orderPriceApprovalPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for customer approval'**
  String get orderPriceApprovalPending;

  /// No description provided for @orderPriceApprovalApproved.
  ///
  /// In en, this message translates to:
  /// **'Price request: Approved'**
  String get orderPriceApprovalApproved;

  /// No description provided for @orderPriceApprovalDeclined.
  ///
  /// In en, this message translates to:
  /// **'Price request: Declined'**
  String get orderPriceApprovalDeclined;

  /// No description provided for @orderPriceApprovalExpired.
  ///
  /// In en, this message translates to:
  /// **'Price request: Expired'**
  String get orderPriceApprovalExpired;

  /// No description provided for @orderCareNoteSection.
  ///
  /// In en, this message translates to:
  /// **'Care note'**
  String get orderCareNoteSection;

  /// No description provided for @orderCareNoteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From the customer, for the workshop.'**
  String get orderCareNoteSubtitle;

  /// No description provided for @orderIntakeSection.
  ///
  /// In en, this message translates to:
  /// **'Intake'**
  String get orderIntakeSection;

  /// No description provided for @orderIntakePiecesLabel.
  ///
  /// In en, this message translates to:
  /// **'Pieces'**
  String get orderIntakePiecesLabel;

  /// No description provided for @orderIntakeRecordedLabel.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get orderIntakeRecordedLabel;

  /// No description provided for @orderIntakeRecordedBy.
  ///
  /// In en, this message translates to:
  /// **'{when} by {staff}'**
  String orderIntakeRecordedBy(String when, String staff);

  /// No description provided for @orderIntakeNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get orderIntakeNoteLabel;

  /// No description provided for @orderPaymentsSection.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get orderPaymentsSection;

  /// No description provided for @orderPaymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get orderPaymentMethodLabel;

  /// No description provided for @orderPaymentStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get orderPaymentStatusLabel;

  /// No description provided for @orderRefundsHeading.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get orderRefundsHeading;

  /// No description provided for @orderRefundMethodBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer / UPI'**
  String get orderRefundMethodBankTransfer;

  /// No description provided for @orderRefundStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get orderRefundStatusPending;

  /// No description provided for @orderRefundStatusProcessed.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get orderRefundStatusProcessed;

  /// No description provided for @orderRefundStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get orderRefundStatusFailed;

  /// No description provided for @orderDeliveryCodeSection.
  ///
  /// In en, this message translates to:
  /// **'Delivery code'**
  String get orderDeliveryCodeSection;

  /// No description provided for @orderDeliveryCodeLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get orderDeliveryCodeLocked;

  /// No description provided for @orderDeliveryCodeLockedBody.
  ///
  /// In en, this message translates to:
  /// **'5 wrong codes were typed. Confirm with the customer before marking delivered.'**
  String get orderDeliveryCodeLockedBody;

  /// No description provided for @orderDeliveredWithoutCodeReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String orderDeliveredWithoutCodeReason(String reason);

  /// No description provided for @orderDeliveryPhotosSection.
  ///
  /// In en, this message translates to:
  /// **'Delivery photos'**
  String get orderDeliveryPhotosSection;

  /// No description provided for @orderTimelineSection.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get orderTimelineSection;

  /// No description provided for @orderTimelineEdited.
  ///
  /// In en, this message translates to:
  /// **'Order edited'**
  String get orderTimelineEdited;

  /// No description provided for @orderActorCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get orderActorCustomer;

  /// No description provided for @orderActorPartner.
  ///
  /// In en, this message translates to:
  /// **'Partner'**
  String get orderActorPartner;

  /// No description provided for @orderActorAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get orderActorAdmin;

  /// No description provided for @orderActorAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get orderActorAutomatic;

  /// No description provided for @orderActionMarkPickedUp.
  ///
  /// In en, this message translates to:
  /// **'Mark picked up'**
  String get orderActionMarkPickedUp;

  /// No description provided for @orderActionMarkAtWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Mark at workshop'**
  String get orderActionMarkAtWorkshop;

  /// No description provided for @orderActionMarkReady.
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get orderActionMarkReady;

  /// No description provided for @orderActionMarkOutForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Mark out for delivery'**
  String get orderActionMarkOutForDelivery;

  /// No description provided for @orderActionMarkDelivered.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered'**
  String get orderActionMarkDelivered;

  /// No description provided for @orderConfirmAtWorkshopTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark order {orderNumber} at workshop?'**
  String orderConfirmAtWorkshopTitle(String orderNumber);

  /// No description provided for @orderConfirmReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark order {orderNumber} ready?'**
  String orderConfirmReadyTitle(String orderNumber);

  /// No description provided for @orderConfirmOutForDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark order {orderNumber} out for delivery?'**
  String orderConfirmOutForDeliveryTitle(String orderNumber);

  /// No description provided for @orderConfirmStepBody.
  ///
  /// In en, this message translates to:
  /// **'The customer will see the updated status immediately.'**
  String get orderConfirmStepBody;

  /// No description provided for @photoTakeCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get photoTakeCamera;

  /// No description provided for @photoChooseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get photoChooseLibrary;

  /// No description provided for @photoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get photoUploading;

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t upload'**
  String get photoUploadFailed;

  /// No description provided for @photoRetryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Retry photo {number}'**
  String photoRetryTooltip(String number);

  /// No description provided for @photoRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove photo {number}'**
  String photoRemoveTooltip(String number);

  /// No description provided for @photoCountOfMax.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max}'**
  String photoCountOfMax(String count, String max);

  /// No description provided for @photoMaxCountNotice.
  ///
  /// In en, this message translates to:
  /// **'Maximum {max} photos.'**
  String photoMaxCountNotice(String max);

  /// No description provided for @photoTooLargeError.
  ///
  /// In en, this message translates to:
  /// **'Photo must be 8 MB or smaller.'**
  String get photoTooLargeError;

  /// No description provided for @photoPickFailedError.
  ///
  /// In en, this message translates to:
  /// **'Could not open camera or library. Check permissions and try again.'**
  String get photoPickFailedError;

  /// No description provided for @pickupScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Pickup · {orderNumber}'**
  String pickupScreenTitle(String orderNumber);

  /// No description provided for @pickupPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos of the clothes'**
  String get pickupPhotosTitle;

  /// No description provided for @pickupPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Take or choose 1 to 5 photos at the door. Each photo uploads right away.'**
  String get pickupPhotosHint;

  /// No description provided for @pickupPiecesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pieces counted'**
  String get pickupPiecesTitle;

  /// No description provided for @pickupPiecesBookedHint.
  ///
  /// In en, this message translates to:
  /// **'Booked: {count}'**
  String pickupPiecesBookedHint(String count);

  /// No description provided for @pickupPiecesDecreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'One piece fewer'**
  String get pickupPiecesDecreaseTooltip;

  /// No description provided for @pickupPiecesIncreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'One piece more'**
  String get pickupPiecesIncreaseTooltip;

  /// No description provided for @pickupNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get pickupNoteLabel;

  /// No description provided for @pickupNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1 shirt has a torn pocket'**
  String get pickupNoteHint;

  /// No description provided for @pickupItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get pickupItemsTitle;

  /// No description provided for @pickupItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Change quantities or add items if they differ from the booking.'**
  String get pickupItemsHint;

  /// No description provided for @pickupItemsFixedHint.
  ///
  /// In en, this message translates to:
  /// **'These items cannot be changed here.'**
  String get pickupItemsFixedHint;

  /// No description provided for @pickupItemDecreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'One less {name}'**
  String pickupItemDecreaseTooltip(String name);

  /// No description provided for @pickupItemIncreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'One more {name}'**
  String pickupItemIncreaseTooltip(String name);

  /// No description provided for @pickupItemRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String pickupItemRemoveTooltip(String name);

  /// No description provided for @pickupAddItemButton.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get pickupAddItemButton;

  /// No description provided for @pickupAddItemSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get pickupAddItemSheetTitle;

  /// No description provided for @pickupCatalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active catalogue items available.'**
  String get pickupCatalogEmpty;

  /// No description provided for @pickupCheckingTotal.
  ///
  /// In en, this message translates to:
  /// **'Checking new total…'**
  String get pickupCheckingTotal;

  /// No description provided for @pickupNewTotalLine.
  ///
  /// In en, this message translates to:
  /// **'New total: {newTotal} (was {oldTotal})'**
  String pickupNewTotalLine(String newTotal, String oldTotal);

  /// No description provided for @pickupHigherTotalApproval.
  ///
  /// In en, this message translates to:
  /// **'The total goes up from {oldTotal} to {newTotal}. The customer must approve it in the app before pickup.'**
  String pickupHigherTotalApproval(String oldTotal, String newTotal);

  /// No description provided for @pickupRequestApprovalButton.
  ///
  /// In en, this message translates to:
  /// **'Send for customer\'s OK'**
  String get pickupRequestApprovalButton;

  /// No description provided for @pickupUndoChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Undo changes'**
  String get pickupUndoChangesButton;

  /// No description provided for @pickupWaitingApprovalTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer\'s OK'**
  String get pickupWaitingApprovalTitle;

  /// No description provided for @pickupWaitingApprovalBody.
  ///
  /// In en, this message translates to:
  /// **'Proposed total {newTotal} (was {oldTotal}). Updates automatically once the customer decides.'**
  String pickupWaitingApprovalBody(String newTotal, String oldTotal);

  /// No description provided for @pickupApprovalApprovedNotice.
  ///
  /// In en, this message translates to:
  /// **'The customer approved the new total.'**
  String get pickupApprovalApprovedNotice;

  /// No description provided for @pickupApprovalDeclinedNotice.
  ///
  /// In en, this message translates to:
  /// **'The customer kept the original items.'**
  String get pickupApprovalDeclinedNotice;

  /// No description provided for @pickupBlockedUploading.
  ///
  /// In en, this message translates to:
  /// **'Wait for photos to finish uploading'**
  String get pickupBlockedUploading;

  /// No description provided for @pickupBlockedNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo of the clothes first'**
  String get pickupBlockedNoPhoto;

  /// No description provided for @pickupBlockedPiecesZero.
  ///
  /// In en, this message translates to:
  /// **'Count at least 1 piece'**
  String get pickupBlockedPiecesZero;

  /// No description provided for @pickupBlockedApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer\'s OK'**
  String get pickupBlockedApproval;

  /// No description provided for @pickupBlockedCheckingQuote.
  ///
  /// In en, this message translates to:
  /// **'Checking the new total…'**
  String get pickupBlockedCheckingQuote;

  /// No description provided for @pickupBlockedQuoteError.
  ///
  /// In en, this message translates to:
  /// **'Check the new total or undo item changes first'**
  String get pickupBlockedQuoteError;

  /// No description provided for @pickupBlockedSendApprovalFirst.
  ///
  /// In en, this message translates to:
  /// **'Send the higher total for the customer\'s OK, or undo item changes first'**
  String get pickupBlockedSendApprovalFirst;

  /// No description provided for @pickupConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get pickupConfirmButton;

  /// No description provided for @pickupStepFailedItems.
  ///
  /// In en, this message translates to:
  /// **'Could not save items: {message}'**
  String pickupStepFailedItems(String message);

  /// No description provided for @pickupStepFailedIntake.
  ///
  /// In en, this message translates to:
  /// **'Could not save pickup count and photos: {message}'**
  String pickupStepFailedIntake(String message);

  /// No description provided for @pickupStepFailedStatus.
  ///
  /// In en, this message translates to:
  /// **'Pickup count and photos saved, but could not mark picked up: {message}'**
  String pickupStepFailedStatus(String message);

  /// No description provided for @pickupSuccessSnack.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber} marked picked up'**
  String pickupSuccessSnack(String orderNumber);

  /// No description provided for @deliveryScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Deliver · {orderNumber}'**
  String deliveryScreenTitle(String orderNumber);

  /// No description provided for @deliveryCodeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer\'s delivery code'**
  String get deliveryCodeSectionTitle;

  /// No description provided for @deliveryCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask the customer for the 4-digit code in their IronDost app or SMS.'**
  String get deliveryCodeHelp;

  /// No description provided for @deliveryCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'4-digit delivery code'**
  String get deliveryCodeLabel;

  /// No description provided for @deliveryNoCodeToggle.
  ///
  /// In en, this message translates to:
  /// **'Customer has no code'**
  String get deliveryNoCodeToggle;

  /// No description provided for @deliveryNoCodeReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Deliver without code: reason'**
  String get deliveryNoCodeReasonLabel;

  /// No description provided for @deliveryNoCodeReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Customer could not find the code; confirmed by phone'**
  String get deliveryNoCodeReasonHint;

  /// No description provided for @deliveryReasonHelper.
  ///
  /// In en, this message translates to:
  /// **'3 to 300 characters. It stays on the order and in the audit log.'**
  String get deliveryReasonHelper;

  /// No description provided for @deliveryCodeLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get deliveryCodeLockedTitle;

  /// No description provided for @deliveryCodeLockedBody.
  ///
  /// In en, this message translates to:
  /// **'5 wrong codes were entered, so code entry is locked. Confirm with the customer and give a reason below to finish this delivery.'**
  String get deliveryCodeLockedBody;

  /// No description provided for @deliveryPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Proof photo'**
  String get deliveryPhotosTitle;

  /// No description provided for @deliveryPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Optional (up to 3). Taking a handover photo is encouraged — the customer sees it in their app.'**
  String get deliveryPhotosHint;

  /// No description provided for @deliveryPhotosNotSavedWithDuesHint.
  ///
  /// In en, this message translates to:
  /// **'Handover photos are not attached when delivering with unpaid dues.'**
  String get deliveryPhotosNotSavedWithDuesHint;

  /// No description provided for @deliveryPaymentSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get deliveryPaymentSectionTitle;

  /// No description provided for @deliveryAmountDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get deliveryAmountDueLabel;

  /// No description provided for @deliveryNothingDueBody.
  ///
  /// In en, this message translates to:
  /// **'Paid in full — nothing to collect at the door.'**
  String get deliveryNothingDueBody;

  /// No description provided for @deliveryPayCashOption.
  ///
  /// In en, this message translates to:
  /// **'Collected in cash'**
  String get deliveryPayCashOption;

  /// No description provided for @deliveryPayCashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record {amount} received in cash'**
  String deliveryPayCashSubtitle(String amount);

  /// No description provided for @deliveryPayUpiOption.
  ///
  /// In en, this message translates to:
  /// **'Paid by UPI'**
  String get deliveryPayUpiOption;

  /// No description provided for @deliveryPayUpiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record {amount} paid by UPI'**
  String deliveryPayUpiSubtitle(String amount);

  /// No description provided for @deliveryPayUnpaidOption.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet'**
  String get deliveryPayUnpaidOption;

  /// No description provided for @deliveryPayUnpaidSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deliver with {amount} still owed'**
  String deliveryPayUnpaidSubtitle(String amount);

  /// No description provided for @deliveryUpiReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'UPI reference (optional)'**
  String get deliveryUpiReferenceLabel;

  /// No description provided for @deliveryUpiReferenceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 432198765012'**
  String get deliveryUpiReferenceHint;

  /// No description provided for @deliveryUpiReferenceHelper.
  ///
  /// In en, this message translates to:
  /// **'4 to 40 letters, digits, - or _.'**
  String get deliveryUpiReferenceHelper;

  /// No description provided for @deliveryUpiReferenceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 4 to 40 letters, digits, - or _.'**
  String get deliveryUpiReferenceInvalid;

  /// No description provided for @deliveryDuesWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Deliver with {amount} due?'**
  String deliveryDuesWarningTitle(String amount);

  /// No description provided for @deliveryDuesWarningBody.
  ///
  /// In en, this message translates to:
  /// **'The order is marked delivered and the money stays owed. The customer is reminded to pay and cannot book again until it is paid or waived.'**
  String get deliveryDuesWarningBody;

  /// No description provided for @deliveryDuesReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Why is money still due?'**
  String get deliveryDuesReasonLabel;

  /// No description provided for @deliveryDuesReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Customer will pay at the shop on Friday'**
  String get deliveryDuesReasonHint;

  /// No description provided for @deliveryBlockedUploading.
  ///
  /// In en, this message translates to:
  /// **'Wait for photos to finish uploading'**
  String get deliveryBlockedUploading;

  /// No description provided for @deliveryBlockedNeedCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 4-digit delivery code'**
  String get deliveryBlockedNeedCode;

  /// No description provided for @deliveryBlockedNeedNoCodeReason.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason for delivering without the code (at least 3 characters)'**
  String get deliveryBlockedNeedNoCodeReason;

  /// No description provided for @deliveryBlockedNeedPaymentChoice.
  ///
  /// In en, this message translates to:
  /// **'Choose how payment was handled at the door'**
  String get deliveryBlockedNeedPaymentChoice;

  /// No description provided for @deliveryBlockedNeedDuesReason.
  ///
  /// In en, this message translates to:
  /// **'Enter why money is still due (at least 3 characters)'**
  String get deliveryBlockedNeedDuesReason;

  /// No description provided for @deliveryConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered'**
  String get deliveryConfirmButton;

  /// No description provided for @deliveryConfirmWithDuesButton.
  ///
  /// In en, this message translates to:
  /// **'Deliver with dues'**
  String get deliveryConfirmWithDuesButton;

  /// No description provided for @deliverySuccessSnack.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber} marked delivered'**
  String deliverySuccessSnack(String orderNumber);

  /// No description provided for @deliverySuccessWithDuesSnack.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber} delivered with {amount} due'**
  String deliverySuccessWithDuesSnack(String orderNumber, String amount);

  /// No description provided for @unitItemSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} item'**
  String unitItemSingular(String count);

  /// No description provided for @unitItemPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String unitItemPlural(String count);

  /// No description provided for @unitPairSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} pair'**
  String unitPairSingular(String count);

  /// No description provided for @unitPairPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} pairs'**
  String unitPairPlural(String count);

  /// No description provided for @unitSetSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} set'**
  String unitSetSingular(String count);

  /// No description provided for @unitSetPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} sets'**
  String unitSetPlural(String count);

  /// No description provided for @unitKg.
  ///
  /// In en, this message translates to:
  /// **'{count} kg'**
  String unitKg(String count);

  /// No description provided for @orderMoreActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get orderMoreActionsTooltip;

  /// No description provided for @orderMoreActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get orderMoreActionsTitle;

  /// No description provided for @orderMoreActionsNone.
  ///
  /// In en, this message translates to:
  /// **'No other actions are available for this order.'**
  String get orderMoreActionsNone;

  /// No description provided for @orderActionMoveToStatus.
  ///
  /// In en, this message translates to:
  /// **'Set status: {status}'**
  String orderActionMoveToStatus(String status);

  /// No description provided for @orderActionSetStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Move order {orderNumber} to {status}?'**
  String orderActionSetStatusTitle(String orderNumber, String status);

  /// No description provided for @orderActionSetStatusConfirm.
  ///
  /// In en, this message translates to:
  /// **'Update status'**
  String get orderActionSetStatusConfirm;

  /// No description provided for @orderActionStatusUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber} updated'**
  String orderActionStatusUpdatedSnack(String orderNumber);

  /// No description provided for @orderActionDeliverWithDues.
  ///
  /// In en, this message translates to:
  /// **'Deliver with dues'**
  String get orderActionDeliverWithDues;

  /// No description provided for @orderActionRecordCash.
  ///
  /// In en, this message translates to:
  /// **'Record cash'**
  String get orderActionRecordCash;

  /// No description provided for @orderActionRecordUpi.
  ///
  /// In en, this message translates to:
  /// **'Record UPI'**
  String get orderActionRecordUpi;

  /// No description provided for @orderActionRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get orderActionRefund;

  /// No description provided for @orderActionWaiveDues.
  ///
  /// In en, this message translates to:
  /// **'Waive dues'**
  String get orderActionWaiveDues;

  /// No description provided for @orderActionCancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get orderActionCancelOrder;

  /// No description provided for @orderCancelDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel order {orderNumber}?'**
  String orderCancelDialogTitle(String orderNumber);

  /// No description provided for @orderCancelDialogBody.
  ///
  /// In en, this message translates to:
  /// **'The customer is notified. This cannot be undone.'**
  String get orderCancelDialogBody;

  /// No description provided for @orderCancelReasonFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get orderCancelReasonFieldLabel;

  /// No description provided for @orderCancelReasonFieldHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Customer called to cancel'**
  String get orderCancelReasonFieldHint;

  /// No description provided for @orderCancelKeepOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get orderCancelKeepOrderButton;

  /// No description provided for @orderCancelKeepTravelTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep travel charge ({amount})'**
  String orderCancelKeepTravelTitle(String amount);

  /// No description provided for @orderCancelKeepTravelOnHint.
  ///
  /// In en, this message translates to:
  /// **'{amount} stays with us and is left out of the refund.'**
  String orderCancelKeepTravelOnHint(String amount);

  /// No description provided for @orderCancelKeepTravelOffHint.
  ///
  /// In en, this message translates to:
  /// **'Leave off to refund everything paid, including the {amount} travel charge.'**
  String orderCancelKeepTravelOffHint(String amount);

  /// No description provided for @orderCancelledSnack.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber} cancelled'**
  String orderCancelledSnack(String orderNumber);

  /// No description provided for @orderRefundDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund {orderNumber}'**
  String orderRefundDialogTitle(String orderNumber);

  /// No description provided for @orderRefundDialogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{paid} paid · up to {refundable} can be refunded'**
  String orderRefundDialogSubtitle(String paid, String refundable);

  /// No description provided for @orderRefundAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get orderRefundAmountLabel;

  /// No description provided for @orderRefundAmountLimitError.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount up to {max}.'**
  String orderRefundAmountLimitError(String max);

  /// No description provided for @orderRefundOnlineLimitError.
  ///
  /// In en, this message translates to:
  /// **'Only {online} was paid online. Refund the rest by cash or bank transfer.'**
  String orderRefundOnlineLimitError(String online);

  /// No description provided for @orderRefundMethodHeading.
  ///
  /// In en, this message translates to:
  /// **'Refund by'**
  String get orderRefundMethodHeading;

  /// No description provided for @orderRefundMethodRazorpayTitle.
  ///
  /// In en, this message translates to:
  /// **'Razorpay (back to card or UPI)'**
  String get orderRefundMethodRazorpayTitle;

  /// No description provided for @orderRefundMethodRazorpayHint.
  ///
  /// In en, this message translates to:
  /// **'Reaches the customer in 7–14 business days.'**
  String get orderRefundMethodRazorpayHint;

  /// No description provided for @orderRefundMethodCashTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash returned'**
  String get orderRefundMethodCashTitle;

  /// No description provided for @orderRefundMethodCashHint.
  ///
  /// In en, this message translates to:
  /// **'You have already handed the cash back. This records it.'**
  String get orderRefundMethodCashHint;

  /// No description provided for @orderRefundMethodBankTitle.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer / UPI sent manually'**
  String get orderRefundMethodBankTitle;

  /// No description provided for @orderRefundMethodBankHint.
  ///
  /// In en, this message translates to:
  /// **'You have already sent the money. This records it.'**
  String get orderRefundMethodBankHint;

  /// No description provided for @orderRefundNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note to the customer'**
  String get orderRefundNoteLabel;

  /// No description provided for @orderRefundNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sorry we couldn\'t pick up your clothes. Your payment is on its way back.'**
  String get orderRefundNoteHint;

  /// No description provided for @orderRefundNoteHelper.
  ///
  /// In en, this message translates to:
  /// **'3 to 500 characters. Shown to the customer in the app and notification.'**
  String get orderRefundNoteHelper;

  /// No description provided for @orderRefundSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Refund {amount}'**
  String orderRefundSubmitButton(String amount);

  /// No description provided for @orderRefundSuccessSnack.
  ///
  /// In en, this message translates to:
  /// **'Refund of {amount} recorded'**
  String orderRefundSuccessSnack(String amount);

  /// No description provided for @orderCashDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Record cash payment'**
  String get orderCashDialogTitle;

  /// No description provided for @orderCashDialogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{orderNumber} · {due} due'**
  String orderCashDialogSubtitle(String orderNumber, String due);

  /// No description provided for @orderCashAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount received (₹)'**
  String get orderCashAmountLabel;

  /// No description provided for @orderCashAmountError.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount up to {due}.'**
  String orderCashAmountError(String due);

  /// No description provided for @orderCashSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Record cash'**
  String get orderCashSubmitButton;

  /// No description provided for @orderCashRecordedSnack.
  ///
  /// In en, this message translates to:
  /// **'Cash payment recorded'**
  String get orderCashRecordedSnack;

  /// No description provided for @orderUpiDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Record UPI payment'**
  String get orderUpiDialogTitle;

  /// No description provided for @orderUpiDialogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Records {due} received by UPI for {orderNumber}.'**
  String orderUpiDialogSubtitle(String due, String orderNumber);

  /// No description provided for @orderUpiSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Record {due} UPI'**
  String orderUpiSubmitButton(String due);

  /// No description provided for @orderUpiRecordedSnack.
  ///
  /// In en, this message translates to:
  /// **'UPI payment recorded'**
  String get orderUpiRecordedSnack;

  /// No description provided for @orderWaiveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Waive {due} on {orderNumber}?'**
  String orderWaiveDialogTitle(String due, String orderNumber);

  /// No description provided for @orderWaiveDialogBody.
  ///
  /// In en, this message translates to:
  /// **'The customer no longer owes this money and can book again. You cannot undo it.'**
  String get orderWaiveDialogBody;

  /// No description provided for @orderWaiveReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for waiving'**
  String get orderWaiveReasonLabel;

  /// No description provided for @orderWaiveReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Paid the shop by phone transfer, confirmed on call'**
  String get orderWaiveReasonHint;

  /// No description provided for @orderWaiveSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Waive dues'**
  String get orderWaiveSubmitButton;

  /// No description provided for @orderWaiveSuccessSnack.
  ///
  /// In en, this message translates to:
  /// **'Waived {due} on {orderNumber}'**
  String orderWaiveSuccessSnack(String due, String orderNumber);

  /// No description provided for @newOrderStepCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get newOrderStepCustomer;

  /// No description provided for @newOrderStepAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get newOrderStepAddress;

  /// No description provided for @newOrderStepItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get newOrderStepItems;

  /// No description provided for @newOrderStepSlots.
  ///
  /// In en, this message translates to:
  /// **'Slots'**
  String get newOrderStepSlots;

  /// No description provided for @newOrderStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get newOrderStepReview;

  /// No description provided for @newOrderBackButton.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get newOrderBackButton;

  /// No description provided for @newOrderNextButton.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get newOrderNextButton;

  /// No description provided for @newOrderPlaceButton.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get newOrderPlaceButton;

  /// No description provided for @newOrderResetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get newOrderResetTooltip;

  /// No description provided for @newOrderCustomerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by 10-digit phone or name'**
  String get newOrderCustomerSearchHint;

  /// No description provided for @newOrderAddCustomerButton.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get newOrderAddCustomerButton;

  /// No description provided for @newOrderCustomerNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No customers matched this search.'**
  String get newOrderCustomerNoMatches;

  /// No description provided for @newOrderCustomerSelectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected customer'**
  String get newOrderCustomerSelectedLabel;

  /// No description provided for @newOrderCustomerChangeButton.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get newOrderCustomerChangeButton;

  /// No description provided for @newOrderCustomerInactiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get newOrderCustomerInactiveBadge;

  /// No description provided for @newOrderCustomerInactiveWarning.
  ///
  /// In en, this message translates to:
  /// **'This customer account is suspended. Reactivate it before placing an order.'**
  String get newOrderCustomerInactiveWarning;

  /// No description provided for @newCustomerDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get newCustomerDialogTitle;

  /// No description provided for @newCustomerPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number (+91)'**
  String get newCustomerPhoneLabel;

  /// No description provided for @newCustomerPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'98765 43210'**
  String get newCustomerPhoneHint;

  /// No description provided for @newCustomerPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit Indian mobile number.'**
  String get newCustomerPhoneInvalid;

  /// No description provided for @newCustomerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get newCustomerNameLabel;

  /// No description provided for @newCustomerNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ramesh Rao'**
  String get newCustomerNameHint;

  /// No description provided for @newCustomerEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get newCustomerEmailLabel;

  /// No description provided for @newCustomerEmailHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. ramesh@example.com'**
  String get newCustomerEmailHint;

  /// No description provided for @newCustomerSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Create customer'**
  String get newCustomerSaveButton;

  /// No description provided for @newOrderAddressHeading.
  ///
  /// In en, this message translates to:
  /// **'Pickup and delivery address'**
  String get newOrderAddressHeading;

  /// No description provided for @newOrderAddAddressButton.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get newOrderAddAddressButton;

  /// No description provided for @newOrderNoAddressesTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses yet'**
  String get newOrderNoAddressesTitle;

  /// No description provided for @newOrderNoAddressesBody.
  ///
  /// In en, this message translates to:
  /// **'Add an address to check the service area and continue.'**
  String get newOrderNoAddressesBody;

  /// No description provided for @newOrderPrimaryBadge.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get newOrderPrimaryBadge;

  /// No description provided for @newOrderAreaChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking service area…'**
  String get newOrderAreaChecking;

  /// No description provided for @newOrderAreaInside.
  ///
  /// In en, this message translates to:
  /// **'Inside the service area'**
  String get newOrderAreaInside;

  /// No description provided for @newOrderAreaInsideWithKm.
  ///
  /// In en, this message translates to:
  /// **'Inside the service area ({km} km)'**
  String newOrderAreaInsideWithKm(String km);

  /// No description provided for @newOrderAreaNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'This address needs map coordinates or a served PIN code before booking.'**
  String get newOrderAreaNeedsLocation;

  /// No description provided for @newOrderAreaOutsidePincode.
  ///
  /// In en, this message translates to:
  /// **'PIN code is outside the regular service area.'**
  String get newOrderAreaOutsidePincode;

  /// No description provided for @newOrderAreaOutsideRadius.
  ///
  /// In en, this message translates to:
  /// **'Outside the service radius ({km} km away).'**
  String newOrderAreaOutsideRadius(String km);

  /// No description provided for @newOrderOutsideReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Outside-area override reason'**
  String get newOrderOutsideReasonLabel;

  /// No description provided for @newOrderOutsideReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Regular customer near the boundary, approved by manager'**
  String get newOrderOutsideReasonHint;

  /// No description provided for @newOrderOverrideReasonHelper.
  ///
  /// In en, this message translates to:
  /// **'At least 5 characters. Saved on the order and audit log.'**
  String get newOrderOverrideReasonHelper;

  /// No description provided for @newAddressDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get newAddressDialogTitle;

  /// No description provided for @newAddressLabelHeading.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get newAddressLabelHeading;

  /// No description provided for @newAddressLabelHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get newAddressLabelHome;

  /// No description provided for @newAddressLabelWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get newAddressLabelWork;

  /// No description provided for @newAddressLabelOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get newAddressLabelOther;

  /// No description provided for @newAddressHouseLabel.
  ///
  /// In en, this message translates to:
  /// **'House / flat number'**
  String get newAddressHouseLabel;

  /// No description provided for @newAddressBuildingLabel.
  ///
  /// In en, this message translates to:
  /// **'Building / apartment (optional)'**
  String get newAddressBuildingLabel;

  /// No description provided for @newAddressStreetLabel.
  ///
  /// In en, this message translates to:
  /// **'Street / road'**
  String get newAddressStreetLabel;

  /// No description provided for @newAddressAreaLabel.
  ///
  /// In en, this message translates to:
  /// **'Area / locality (optional)'**
  String get newAddressAreaLabel;

  /// No description provided for @newAddressLandmarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Landmark (optional)'**
  String get newAddressLandmarkLabel;

  /// No description provided for @newAddressCityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get newAddressCityLabel;

  /// No description provided for @newAddressStateLabel.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get newAddressStateLabel;

  /// No description provided for @newAddressPincodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit PIN code'**
  String get newAddressPincodeLabel;

  /// No description provided for @newAddressPincodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 6-digit PIN code.'**
  String get newAddressPincodeInvalid;

  /// No description provided for @newAddressCoordsLabel.
  ///
  /// In en, this message translates to:
  /// **'Map coordinates lat, lng (optional)'**
  String get newAddressCoordsLabel;

  /// No description provided for @newAddressCoordsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 17.4126, 78.4482'**
  String get newAddressCoordsHint;

  /// No description provided for @newAddressCoordsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter latitude and longitude separated by a comma.'**
  String get newAddressCoordsInvalid;

  /// No description provided for @newAddressSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get newAddressSaveButton;

  /// No description provided for @newOrderCatalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active catalogue items available.'**
  String get newOrderCatalogEmpty;

  /// No description provided for @newOrderExpressTitle.
  ///
  /// In en, this message translates to:
  /// **'Express turnaround'**
  String get newOrderExpressTitle;

  /// No description provided for @newOrderExpressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Faster delivery with an Express surcharge'**
  String get newOrderExpressSubtitle;

  /// No description provided for @newOrderExpressUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Express is unavailable for one or more selected categories.'**
  String get newOrderExpressUnavailableHint;

  /// No description provided for @newOrderPromoLabel.
  ///
  /// In en, this message translates to:
  /// **'Promo code (optional)'**
  String get newOrderPromoLabel;

  /// No description provided for @newOrderPromoHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. FIRST50'**
  String get newOrderPromoHint;

  /// No description provided for @newOrderPromoNotFound.
  ///
  /// In en, this message translates to:
  /// **'Promo code was not found.'**
  String get newOrderPromoNotFound;

  /// No description provided for @newOrderPromoExpired.
  ///
  /// In en, this message translates to:
  /// **'This promo code has expired.'**
  String get newOrderPromoExpired;

  /// No description provided for @newOrderPromoLimitReached.
  ///
  /// In en, this message translates to:
  /// **'This promo code has reached its usage limit.'**
  String get newOrderPromoLimitReached;

  /// No description provided for @newOrderPromoMinOrder.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more to use this promo code.'**
  String newOrderPromoMinOrder(String amount);

  /// No description provided for @newOrderQuoteHeading.
  ///
  /// In en, this message translates to:
  /// **'Quote summary'**
  String get newOrderQuoteHeading;

  /// No description provided for @newOrderQuoteUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating quote…'**
  String get newOrderQuoteUpdating;

  /// No description provided for @newOrderSubtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Items subtotal'**
  String get newOrderSubtotalLabel;

  /// No description provided for @newOrderDiscountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get newOrderDiscountLabel;

  /// No description provided for @newOrderTravelChargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Travel charge'**
  String get newOrderTravelChargeLabel;

  /// No description provided for @newOrderFreeTravelHint.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more in items for free travel.'**
  String newOrderFreeTravelHint(String amount);

  /// No description provided for @newOrderExpressChargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Express charge'**
  String get newOrderExpressChargeLabel;

  /// No description provided for @newOrderTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get newOrderTotalLabel;

  /// No description provided for @newOrderMinOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more to reach the minimum order.'**
  String newOrderMinOrderHint(String amount);

  /// No description provided for @newOrderPickupSlotHeading.
  ///
  /// In en, this message translates to:
  /// **'Pickup window'**
  String get newOrderPickupSlotHeading;

  /// No description provided for @newOrderDeliverySlotHeading.
  ///
  /// In en, this message translates to:
  /// **'Delivery window'**
  String get newOrderDeliverySlotHeading;

  /// No description provided for @newOrderPickPickupFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a pickup window to see available delivery windows.'**
  String get newOrderPickPickupFirst;

  /// No description provided for @newOrderNoSlotsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No windows available in the next 7 days.'**
  String get newOrderNoSlotsAvailable;

  /// No description provided for @newOrderSlotFullBadge.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get newOrderSlotFullBadge;

  /// No description provided for @newOrderAllowFullSlotTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow full pickup window'**
  String get newOrderAllowFullSlotTitle;

  /// No description provided for @newOrderAllowFullSlotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Book a full pickup window with an audit reason'**
  String get newOrderAllowFullSlotSubtitle;

  /// No description provided for @newOrderCapacityReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Full-window override reason'**
  String get newOrderCapacityReasonLabel;

  /// No description provided for @newOrderCapacityReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Urgent request approved by workshop lead'**
  String get newOrderCapacityReasonHint;

  /// No description provided for @newOrderReviewCustomerHeading.
  ///
  /// In en, this message translates to:
  /// **'Customer & address'**
  String get newOrderReviewCustomerHeading;

  /// No description provided for @newOrderReviewScheduleHeading.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get newOrderReviewScheduleHeading;

  /// No description provided for @newOrderPaymentHeading.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get newOrderPaymentHeading;

  /// No description provided for @newOrderPaymentCodTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay on delivery (cash or UPI)'**
  String get newOrderPaymentCodTitle;

  /// No description provided for @newOrderPaymentCodHint.
  ///
  /// In en, this message translates to:
  /// **'Collect cash or UPI when clothes are returned'**
  String get newOrderPaymentCodHint;

  /// No description provided for @newOrderPaymentOnlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay online in customer app'**
  String get newOrderPaymentOnlineTitle;

  /// No description provided for @newOrderPaymentOnlineHint.
  ///
  /// In en, this message translates to:
  /// **'Customer pays from their IronDost app'**
  String get newOrderPaymentOnlineHint;

  /// No description provided for @newOrderInstructionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Pickup instructions (optional)'**
  String get newOrderInstructionsLabel;

  /// No description provided for @newOrderInstructionsHint.
  ///
  /// In en, this message translates to:
  /// **'Gate code, floor, landmark notes for pickup'**
  String get newOrderInstructionsHint;

  /// No description provided for @newOrderCareNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Workshop care note (optional)'**
  String get newOrderCareNoteLabel;

  /// No description provided for @newOrderCareNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Stains, delicate fabric, starch preference'**
  String get newOrderCareNoteHint;

  /// No description provided for @newOrderDuesWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Unpaid dues on a delivered order'**
  String get newOrderDuesWarningTitle;

  /// No description provided for @newOrderDuesOverrideToggle.
  ///
  /// In en, this message translates to:
  /// **'Book anyway with an override'**
  String get newOrderDuesOverrideToggle;

  /// No description provided for @newOrderDuesReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for overriding dues'**
  String get newOrderDuesReasonLabel;

  /// No description provided for @newOrderDuesReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Customer promised to clear both bills at pickup'**
  String get newOrderDuesReasonHint;

  /// No description provided for @newOrderPlacedSnack.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber} placed'**
  String newOrderPlacedSnack(String orderNumber);

  /// No description provided for @paymentsMixButton.
  ///
  /// In en, this message translates to:
  /// **'Payment mix'**
  String get paymentsMixButton;

  /// No description provided for @paymentsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Order number or phone'**
  String get paymentsSearchHint;

  /// No description provided for @paymentsFilterNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get paymentsFilterNeedsAttention;

  /// No description provided for @paymentsFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get paymentsFilterType;

  /// No description provided for @paymentsFilterAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get paymentsFilterAllTypes;

  /// No description provided for @paymentsKindPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentsKindPayments;

  /// No description provided for @paymentsKindRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get paymentsKindRefunds;

  /// No description provided for @paymentsKindPaymentRow.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentsKindPaymentRow;

  /// No description provided for @paymentsKindRefundRow.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get paymentsKindRefundRow;

  /// No description provided for @paymentsFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get paymentsFilterStatus;

  /// No description provided for @paymentsFilterAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get paymentsFilterAllStatuses;

  /// No description provided for @paymentsStatusPendingRefunds.
  ///
  /// In en, this message translates to:
  /// **'Pending refunds'**
  String get paymentsStatusPendingRefunds;

  /// No description provided for @paymentsStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get paymentsStatusFailed;

  /// No description provided for @paymentsStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentsStatusPaid;

  /// No description provided for @paymentsStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get paymentsStatusRefunded;

  /// No description provided for @paymentsStatusCheckoutStarted.
  ///
  /// In en, this message translates to:
  /// **'Checkout started'**
  String get paymentsStatusCheckoutStarted;

  /// No description provided for @paymentsBadgeStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get paymentsBadgeStarted;

  /// No description provided for @paymentsFilterMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get paymentsFilterMethod;

  /// No description provided for @paymentsFilterAllMethods.
  ///
  /// In en, this message translates to:
  /// **'All methods'**
  String get paymentsFilterAllMethods;

  /// No description provided for @paymentsFilterDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get paymentsFilterDates;

  /// No description provided for @paymentsDateRangeChip.
  ///
  /// In en, this message translates to:
  /// **'Dates: {range}'**
  String paymentsDateRangeChip(String range);

  /// No description provided for @paymentsPresetLastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String paymentsPresetLastDays(String days);

  /// No description provided for @paymentsTotalCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get paymentsTotalCollected;

  /// No description provided for @paymentsTotalRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get paymentsTotalRefunded;

  /// No description provided for @paymentsTotalRefundPending.
  ///
  /// In en, this message translates to:
  /// **'Refund pending'**
  String get paymentsTotalRefundPending;

  /// No description provided for @paymentsTotalFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get paymentsTotalFailed;

  /// No description provided for @paymentsCountPaymentSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} payment'**
  String paymentsCountPaymentSingular(String count);

  /// No description provided for @paymentsCountPaymentPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} payments'**
  String paymentsCountPaymentPlural(String count);

  /// No description provided for @paymentsCountRefundSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} refund'**
  String paymentsCountRefundSingular(String count);

  /// No description provided for @paymentsCountRefundPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} refunds'**
  String paymentsCountRefundPlural(String count);

  /// No description provided for @paymentsCountEntrySingular.
  ///
  /// In en, this message translates to:
  /// **'{count} entry'**
  String paymentsCountEntrySingular(String count);

  /// No description provided for @paymentsCountEntryPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String paymentsCountEntryPlural(String count);

  /// No description provided for @paymentsTotalsCaption.
  ///
  /// In en, this message translates to:
  /// **'Totals cover all {entries} that match, not only this page.'**
  String paymentsTotalsCaption(String entries);

  /// No description provided for @paymentsEmptyAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs attention'**
  String get paymentsEmptyAttentionTitle;

  /// No description provided for @paymentsEmptyAttentionBody.
  ///
  /// In en, this message translates to:
  /// **'No payment or refund is pending or failed for these filters.'**
  String get paymentsEmptyAttentionBody;

  /// No description provided for @paymentsEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No payments or refunds match these filters'**
  String get paymentsEmptyFilteredTitle;

  /// No description provided for @paymentsEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search, or clear the filters.'**
  String get paymentsEmptyFilteredBody;

  /// No description provided for @paymentsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No payments yet'**
  String get paymentsEmptyTitle;

  /// No description provided for @paymentsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Payments and refunds appear here as customers pay and staff refund.'**
  String get paymentsEmptyBody;

  /// No description provided for @paymentsLoadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more entries'**
  String get paymentsLoadMoreButton;

  /// No description provided for @paymentMixTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment mix'**
  String get paymentMixTitle;

  /// No description provided for @paymentMixSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How orders got paid over IST calendar days.'**
  String get paymentMixSubtitle;

  /// No description provided for @paymentMixRangeSummary.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String paymentMixRangeSummary(String from, String to);

  /// No description provided for @paymentMixMoneyReceived.
  ///
  /// In en, this message translates to:
  /// **'Money received'**
  String get paymentMixMoneyReceived;

  /// No description provided for @paymentMixPaymentsCountSub.
  ///
  /// In en, this message translates to:
  /// **'{payments}, waived left out'**
  String paymentMixPaymentsCountSub(String payments);

  /// No description provided for @paymentMixAvgDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Average days to collect'**
  String get paymentMixAvgDaysLabel;

  /// No description provided for @paymentMixAvgDaysNoneSub.
  ///
  /// In en, this message translates to:
  /// **'No order was paid after delivery in this range'**
  String get paymentMixAvgDaysNoneSub;

  /// No description provided for @paymentMixAvgDaysSub.
  ///
  /// In en, this message translates to:
  /// **'From delivery to the payment that completed the order'**
  String get paymentMixAvgDaysSub;

  /// No description provided for @paymentMixHowPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'How orders were paid'**
  String get paymentMixHowPaidTitle;

  /// No description provided for @paymentMixHowPaidSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Payments are counted on the day they were confirmed.'**
  String get paymentMixHowPaidSubtitle;

  /// No description provided for @paymentMixOrdersCountSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} order'**
  String paymentMixOrdersCountSingular(String count);

  /// No description provided for @paymentMixOrdersCountPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} orders'**
  String paymentMixOrdersCountPlural(String count);

  /// No description provided for @paymentMixBucketOnlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Online before arrival'**
  String get paymentMixBucketOnlineLabel;

  /// No description provided for @paymentMixBucketOnlineHint.
  ///
  /// In en, this message translates to:
  /// **'Paid in the app before pickup'**
  String get paymentMixBucketOnlineHint;

  /// No description provided for @paymentMixBucketUpiDoorLabel.
  ///
  /// In en, this message translates to:
  /// **'UPI at the door'**
  String get paymentMixBucketUpiDoorLabel;

  /// No description provided for @paymentMixBucketUpiDoorHint.
  ///
  /// In en, this message translates to:
  /// **'Paid in the app after pickup, usually at the door'**
  String get paymentMixBucketUpiDoorHint;

  /// No description provided for @paymentMixBucketUpiShopLabel.
  ///
  /// In en, this message translates to:
  /// **'UPI to the shop QR'**
  String get paymentMixBucketUpiShopLabel;

  /// No description provided for @paymentMixBucketUpiShopHint.
  ///
  /// In en, this message translates to:
  /// **'Paid via the shop UPI QR, confirmed by staff'**
  String get paymentMixBucketUpiShopHint;

  /// No description provided for @paymentMixBucketCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentMixBucketCashLabel;

  /// No description provided for @paymentMixBucketCashHint.
  ///
  /// In en, this message translates to:
  /// **'Cash collected at delivery or at the shop'**
  String get paymentMixBucketCashHint;

  /// No description provided for @paymentMixBucketWaivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Waived'**
  String get paymentMixBucketWaivedLabel;

  /// No description provided for @paymentMixBucketWaivedHint.
  ///
  /// In en, this message translates to:
  /// **'Money staff let go, at the amount still due'**
  String get paymentMixBucketWaivedHint;

  /// No description provided for @paymentMixRangeTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Choose at most 180 days.'**
  String get paymentMixRangeTooLongError;

  /// No description provided for @paymentMixRangeOrderError.
  ///
  /// In en, this message translates to:
  /// **'The start date is after the end date.'**
  String get paymentMixRangeOrderError;

  /// No description provided for @upiPendingBadge.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to confirm'**
  String get upiPendingBadge;

  /// No description provided for @upiRejectedBadge.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get upiRejectedBadge;

  /// No description provided for @upiRefPrefix.
  ///
  /// In en, this message translates to:
  /// **'Ref {reference}'**
  String upiRefPrefix(String reference);

  /// No description provided for @upiRejectedReasonLine.
  ///
  /// In en, this message translates to:
  /// **'Rejected: {reason}'**
  String upiRejectedReasonLine(String reason);

  /// No description provided for @upiPendingHint.
  ///
  /// In en, this message translates to:
  /// **'Check the shop UPI account before confirming.'**
  String get upiPendingHint;

  /// No description provided for @upiConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm UPI'**
  String get upiConfirmButton;

  /// No description provided for @upiRejectButton.
  ///
  /// In en, this message translates to:
  /// **'Reject UPI'**
  String get upiRejectButton;

  /// No description provided for @upiConfirmDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm {amount} UPI on {orderNumber}?'**
  String upiConfirmDialogTitle(String amount, String orderNumber);

  /// No description provided for @upiConfirmDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Only confirm after checking that the money arrived in the shop UPI account. A receipt will be sent to the customer.'**
  String get upiConfirmDialogBody;

  /// No description provided for @upiConfirmSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment'**
  String get upiConfirmSubmitButton;

  /// No description provided for @upiConfirmedSnack.
  ///
  /// In en, this message translates to:
  /// **'Confirmed {amount} UPI on {orderNumber}'**
  String upiConfirmedSnack(String amount, String orderNumber);

  /// No description provided for @upiRejectDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject the UPI payment on {orderNumber}?'**
  String upiRejectDialogTitle(String orderNumber);

  /// No description provided for @upiRejectDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Use this when the money did not arrive in the shop account. The order stays in dues.'**
  String get upiRejectDialogBody;

  /// No description provided for @upiRejectReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for rejecting'**
  String get upiRejectReasonLabel;

  /// No description provided for @upiRejectReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Nothing arrived in the shop account'**
  String get upiRejectReasonHint;

  /// No description provided for @upiRejectSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Reject payment'**
  String get upiRejectSubmitButton;

  /// No description provided for @upiRejectedSnack.
  ///
  /// In en, this message translates to:
  /// **'UPI payment on {orderNumber} rejected'**
  String upiRejectedSnack(String orderNumber);

  /// No description provided for @duesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Customer name or phone'**
  String get duesSearchHint;

  /// No description provided for @duesTotalDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Total due'**
  String get duesTotalDueLabel;

  /// No description provided for @duesTotalDueSub.
  ///
  /// In en, this message translates to:
  /// **'Waived orders left out'**
  String get duesTotalDueSub;

  /// No description provided for @duesOrdersCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Orders in dues'**
  String get duesOrdersCountLabel;

  /// No description provided for @duesOldestLabel.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get duesOldestLabel;

  /// No description provided for @duesOldestSub.
  ///
  /// In en, this message translates to:
  /// **'Since delivery'**
  String get duesOldestSub;

  /// No description provided for @duesDaysSingular.
  ///
  /// In en, this message translates to:
  /// **'{days} day'**
  String duesDaysSingular(String days);

  /// No description provided for @duesDaysPlural.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String duesDaysPlural(String days);

  /// No description provided for @duesFilterOverdueAny.
  ///
  /// In en, this message translates to:
  /// **'Overdue: any'**
  String get duesFilterOverdueAny;

  /// No description provided for @duesFilterOverdueAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Overdue ≥ {days}d'**
  String duesFilterOverdueAtLeast(String days);

  /// No description provided for @duesOverdueSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Overdue at least (days)'**
  String get duesOverdueSheetTitle;

  /// No description provided for @duesOverdueAnyOption.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get duesOverdueAnyOption;

  /// No description provided for @duesFilterIncludeWaived.
  ///
  /// In en, this message translates to:
  /// **'Include waived'**
  String get duesFilterIncludeWaived;

  /// No description provided for @duesViewSummary.
  ///
  /// In en, this message translates to:
  /// **'{orders} · {amount} due'**
  String duesViewSummary(String orders, String amount);

  /// No description provided for @duesUpiWaitingBadge.
  ///
  /// In en, this message translates to:
  /// **'UPI waiting for you'**
  String get duesUpiWaitingBadge;

  /// No description provided for @duesWaivedBadge.
  ///
  /// In en, this message translates to:
  /// **'Waived'**
  String get duesWaivedBadge;

  /// No description provided for @duesDeliveredLine.
  ///
  /// In en, this message translates to:
  /// **'Delivered {date} · {days} overdue'**
  String duesDeliveredLine(String date, String days);

  /// No description provided for @duesRemindersLine.
  ///
  /// In en, this message translates to:
  /// **'24 h: {r24} · 72 h: {r72}'**
  String duesRemindersLine(String r24, String r72);

  /// No description provided for @duesReminderSent.
  ///
  /// In en, this message translates to:
  /// **'sent'**
  String get duesReminderSent;

  /// No description provided for @duesReminderNotYet.
  ///
  /// In en, this message translates to:
  /// **'not yet'**
  String get duesReminderNotYet;

  /// No description provided for @duesOpenOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Open order {orderNumber}'**
  String duesOpenOrderButton(String orderNumber);

  /// No description provided for @duesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due'**
  String get duesEmptyTitle;

  /// No description provided for @duesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Every delivered order is paid. Orders delivered with money still owed show here.'**
  String get duesEmptyBody;

  /// No description provided for @duesEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No dues match'**
  String get duesEmptyFilteredTitle;

  /// No description provided for @duesEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or clear the filters.'**
  String get duesEmptyFilteredBody;

  /// No description provided for @duesLoadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more dues'**
  String get duesLoadMoreButton;

  /// No description provided for @issuesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search order number'**
  String get issuesSearchHint;

  /// No description provided for @issuesStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get issuesStatusNew;

  /// No description provided for @issuesStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get issuesStatusInProgress;

  /// No description provided for @issuesStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get issuesStatusResolved;

  /// No description provided for @issuesStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Closed with an explanation'**
  String get issuesStatusRejected;

  /// No description provided for @issuesStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get issuesStatusAll;

  /// No description provided for @issuesFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Response overdue'**
  String get issuesFilterOverdue;

  /// No description provided for @issuesFilterMine.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get issuesFilterMine;

  /// No description provided for @issuesCategoryLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get issuesCategoryLate;

  /// No description provided for @issuesCategoryMissedPickup.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup'**
  String get issuesCategoryMissedPickup;

  /// No description provided for @issuesCategoryDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get issuesCategoryDamaged;

  /// No description provided for @issuesCategoryMissingItem.
  ///
  /// In en, this message translates to:
  /// **'Missing item'**
  String get issuesCategoryMissingItem;

  /// No description provided for @issuesCategoryQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get issuesCategoryQuality;

  /// No description provided for @issuesCategoryBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get issuesCategoryBilling;

  /// No description provided for @issuesCategoryRider.
  ///
  /// In en, this message translates to:
  /// **'Delivery visit'**
  String get issuesCategoryRider;

  /// No description provided for @issuesCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get issuesCategoryOther;

  /// No description provided for @issuesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reports match these filters'**
  String get issuesEmptyTitle;

  /// No description provided for @issuesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another status or clear the assignment and overdue filters.'**
  String get issuesEmptyBody;

  /// No description provided for @issuesLoadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more issues'**
  String get issuesLoadMoreButton;

  /// No description provided for @issuesSeenAt.
  ///
  /// In en, this message translates to:
  /// **'Seen {when}'**
  String issuesSeenAt(String when);

  /// No description provided for @issuesTargetDueAt.
  ///
  /// In en, this message translates to:
  /// **'Target {when}'**
  String issuesTargetDueAt(String when);

  /// No description provided for @issuesNoPublicDeadline.
  ///
  /// In en, this message translates to:
  /// **'No public deadline'**
  String get issuesNoPublicDeadline;

  /// No description provided for @issueDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Issue'**
  String get issueDetailTitle;

  /// No description provided for @issueDetailOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Issue · {orderNumber}'**
  String issueDetailOrderTitle(String orderNumber);

  /// No description provided for @issueNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Issue not found'**
  String get issueNotFoundTitle;

  /// No description provided for @issueNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This customer report could not be found.'**
  String get issueNotFoundBody;

  /// No description provided for @issueOpenOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Open order'**
  String get issueOpenOrderButton;

  /// No description provided for @issueReceivedAt.
  ///
  /// In en, this message translates to:
  /// **'Received {when}'**
  String issueReceivedAt(String when);

  /// No description provided for @issueAssignedToYou.
  ///
  /// In en, this message translates to:
  /// **'Assigned to you'**
  String get issueAssignedToYou;

  /// No description provided for @issueAssignedToOther.
  ///
  /// In en, this message translates to:
  /// **'Assigned to another staff member'**
  String get issueAssignedToOther;

  /// No description provided for @issueUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get issueUnassigned;

  /// No description provided for @issueAssignToMeButton.
  ///
  /// In en, this message translates to:
  /// **'Assign to me'**
  String get issueAssignToMeButton;

  /// No description provided for @issueAssignedSnack.
  ///
  /// In en, this message translates to:
  /// **'Assigned to you'**
  String get issueAssignedSnack;

  /// No description provided for @issueConversationSection.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get issueConversationSection;

  /// No description provided for @issueNoRepliesYet.
  ///
  /// In en, this message translates to:
  /// **'No replies yet.'**
  String get issueNoRepliesYet;

  /// No description provided for @issueAuthorStaff.
  ///
  /// In en, this message translates to:
  /// **'IronDost team'**
  String get issueAuthorStaff;

  /// No description provided for @issueAuthorCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get issueAuthorCustomer;

  /// No description provided for @issueReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Reply to the customer'**
  String get issueReplyLabel;

  /// No description provided for @issueReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a reply…'**
  String get issueReplyHint;

  /// No description provided for @issueReplySendButton.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get issueReplySendButton;

  /// No description provided for @issueReplySentSnack.
  ///
  /// In en, this message translates to:
  /// **'Reply sent'**
  String get issueReplySentSnack;

  /// No description provided for @issueConversationClosedNotice.
  ///
  /// In en, this message translates to:
  /// **'Conversation closed. Reopen the report below to continue.'**
  String get issueConversationClosedNotice;

  /// No description provided for @issueStatusSection.
  ///
  /// In en, this message translates to:
  /// **'Status and resolution'**
  String get issueStatusSection;

  /// No description provided for @issueRecordedResolution.
  ///
  /// In en, this message translates to:
  /// **'Recorded resolution: {note}'**
  String issueRecordedResolution(String note);

  /// No description provided for @issueAgreedRemedySummary.
  ///
  /// In en, this message translates to:
  /// **'Agreed remedy: {amount}'**
  String issueAgreedRemedySummary(String amount);

  /// No description provided for @issueAgreedRemedyNone.
  ///
  /// In en, this message translates to:
  /// **'no payout'**
  String get issueAgreedRemedyNone;

  /// No description provided for @issueResolutionLabelRequired.
  ///
  /// In en, this message translates to:
  /// **'Resolution shown to the customer (required)'**
  String get issueResolutionLabelRequired;

  /// No description provided for @issueResolutionLabelOptional.
  ///
  /// In en, this message translates to:
  /// **'Resolution shown to the customer (when closing)'**
  String get issueResolutionLabelOptional;

  /// No description provided for @issueResolutionHint.
  ///
  /// In en, this message translates to:
  /// **'Explain what was checked and the agreed remedy.'**
  String get issueResolutionHint;

  /// No description provided for @issueRemedyLabel.
  ///
  /// In en, this message translates to:
  /// **'Agreed remedy in rupees (optional)'**
  String get issueRemedyLabel;

  /// No description provided for @issueRemedyHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 50'**
  String get issueRemedyHint;

  /// No description provided for @issueRemedyRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount from 0 to 1,00,000.'**
  String get issueRemedyRangeError;

  /// No description provided for @issueRefundLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Refund that pays it'**
  String get issueRefundLinkLabel;

  /// No description provided for @issueRefundLinkNone.
  ///
  /// In en, this message translates to:
  /// **'No refund linked'**
  String get issueRefundLinkNone;

  /// No description provided for @issueRemedyTooSmallError.
  ///
  /// In en, this message translates to:
  /// **'The linked refund ({refundAmount}) is larger than the agreed remedy.'**
  String issueRemedyTooSmallError(String refundAmount);

  /// No description provided for @issueSaveStatusButton.
  ///
  /// In en, this message translates to:
  /// **'Save status'**
  String get issueSaveStatusButton;

  /// No description provided for @issueUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Issue updated'**
  String get issueUpdatedSnack;

  /// No description provided for @customersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Phone number or name'**
  String get customersSearchHint;

  /// No description provided for @customersAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get customersAddButton;

  /// No description provided for @customersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get customersEmptyTitle;

  /// No description provided for @customersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Customers who sign up in the app or are added here for phone orders appear in this list.'**
  String get customersEmptyBody;

  /// No description provided for @customersEmptySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'No customers match this search'**
  String get customersEmptySearchTitle;

  /// No description provided for @customersEmptySearchBody.
  ///
  /// In en, this message translates to:
  /// **'Check the number or name. If they are new, add them as a customer.'**
  String get customersEmptySearchBody;

  /// No description provided for @customersNoOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get customersNoOrdersYet;

  /// No description provided for @customersJoinedOn.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String customersJoinedOn(String date);

  /// No description provided for @customersLastOrderOn.
  ///
  /// In en, this message translates to:
  /// **'Last order {date}'**
  String customersLastOrderOn(String date);

  /// No description provided for @customersActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get customersActiveBadge;

  /// No description provided for @customersTestBadge.
  ///
  /// In en, this message translates to:
  /// **'Test account'**
  String get customersTestBadge;

  /// No description provided for @customersLoadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more customers'**
  String get customersLoadMoreButton;

  /// No description provided for @customerDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerDetailTitle;

  /// No description provided for @customerNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer not found'**
  String get customerNotFoundTitle;

  /// No description provided for @customerNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This customer account could not be found.'**
  String get customerNotFoundBody;

  /// No description provided for @customerProfileSection.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get customerProfileSection;

  /// No description provided for @customerEditProfileButton.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get customerEditProfileButton;

  /// No description provided for @customerDeleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get customerDeleteAccountButton;

  /// No description provided for @customerFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get customerFieldName;

  /// No description provided for @customerFieldMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get customerFieldMobile;

  /// No description provided for @customerFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get customerFieldEmail;

  /// No description provided for @customerFieldSince.
  ///
  /// In en, this message translates to:
  /// **'Customer since'**
  String get customerFieldSince;

  /// No description provided for @customerFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get customerFieldStatus;

  /// No description provided for @customerFieldReferredBy.
  ///
  /// In en, this message translates to:
  /// **'Referred by'**
  String get customerFieldReferredBy;

  /// No description provided for @customerNotGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get customerNotGiven;

  /// No description provided for @customerReferredNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get customerReferredNobody;

  /// No description provided for @customerReferralPending.
  ///
  /// In en, this message translates to:
  /// **'first order not delivered yet'**
  String get customerReferralPending;

  /// No description provided for @customerReferralQualified.
  ///
  /// In en, this message translates to:
  /// **'first order delivered'**
  String get customerReferralQualified;

  /// No description provided for @customerReferralRewarded.
  ///
  /// In en, this message translates to:
  /// **'referrer rewarded'**
  String get customerReferralRewarded;

  /// No description provided for @customerReferralVoid.
  ///
  /// In en, this message translates to:
  /// **'voided'**
  String get customerReferralVoid;

  /// No description provided for @customerStatusActiveDetail.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get customerStatusActiveDetail;

  /// No description provided for @customerStatusInactiveDetail.
  ///
  /// In en, this message translates to:
  /// **'Inactive: cannot sign in or get new orders'**
  String get customerStatusInactiveDetail;

  /// No description provided for @customerTestAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Test account'**
  String get customerTestAccountTitle;

  /// No description provided for @customerTestAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Staff and test accounts are left out of Insights. Their orders still work as normal.'**
  String get customerTestAccountSubtitle;

  /// No description provided for @customerEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get customerEditDialogTitle;

  /// No description provided for @customerEditPhoneChangedWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing the number signs this customer out of the app. They sign in again with an OTP sent to the new number.'**
  String get customerEditPhoneChangedWarning;

  /// No description provided for @customerEditEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get customerEditEmailInvalid;

  /// No description provided for @customerEditActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get customerEditActiveTitle;

  /// No description provided for @customerEditActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Inactive customers cannot sign in to the app, and new orders cannot be placed for them.'**
  String get customerEditActiveSubtitle;

  /// No description provided for @customerEditSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get customerEditSaveButton;

  /// No description provided for @customerProfileUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get customerProfileUpdatedSnack;

  /// No description provided for @customerDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this customer\'s account?'**
  String get customerDeleteConfirmTitle;

  /// No description provided for @customerDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Use this when the customer has asked us to delete their account and cannot do it in the app. Their name, number, email, addresses and notifications are erased and they are signed out. Past orders stay in the records without their details. This cannot be undone.'**
  String get customerDeleteConfirmBody;

  /// No description provided for @customerDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Customer account deleted'**
  String get customerDeletedSnack;

  /// No description provided for @customerDuesSection.
  ///
  /// In en, this message translates to:
  /// **'Dues'**
  String get customerDuesSection;

  /// No description provided for @customerDuesNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing due — all delivered orders are paid.'**
  String get customerDuesNoneBody;

  /// No description provided for @customerAddressesSection.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get customerAddressesSection;

  /// No description provided for @customerAddressesMaxHint.
  ///
  /// In en, this message translates to:
  /// **'A customer can have up to 10 addresses. Delete one to add another.'**
  String get customerAddressesMaxHint;

  /// No description provided for @customerAddressesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses yet.'**
  String get customerAddressesEmptyBody;

  /// No description provided for @customerOutsideAreaBadge.
  ///
  /// In en, this message translates to:
  /// **'Outside service area'**
  String get customerOutsideAreaBadge;

  /// No description provided for @customerEditAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get customerEditAddressTitle;

  /// No description provided for @customerEditAddressTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit {label} address'**
  String customerEditAddressTooltip(String label);

  /// No description provided for @customerDeleteAddressTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete {label} address'**
  String customerDeleteAddressTooltip(String label);

  /// No description provided for @customerAddressMakePrimaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Make this the primary address'**
  String get customerAddressMakePrimaryLabel;

  /// No description provided for @customerDeleteAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the {label} address?'**
  String customerDeleteAddressTitle(String label);

  /// No description provided for @customerDeleteAddressBody.
  ///
  /// In en, this message translates to:
  /// **'Orders already placed keep their copy of this address.'**
  String get customerDeleteAddressBody;

  /// No description provided for @customerDeleteAddressConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete address'**
  String get customerDeleteAddressConfirm;

  /// No description provided for @customerAddressSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Address saved'**
  String get customerAddressSavedSnack;

  /// No description provided for @customerAddressDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Address deleted'**
  String get customerAddressDeletedSnack;

  /// No description provided for @customerOrdersSection.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get customerOrdersSection;

  /// No description provided for @customerOrdersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No orders yet.'**
  String get customerOrdersEmptyBody;

  /// No description provided for @storefrontImageChooseButton.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get storefrontImageChooseButton;

  /// No description provided for @storefrontImageCameraButton.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get storefrontImageCameraButton;

  /// No description provided for @storefrontImageReplaceButton.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get storefrontImageReplaceButton;

  /// No description provided for @storefrontImageRemoveButton.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get storefrontImageRemoveButton;

  /// No description provided for @storefrontImagePasteLinkToggle.
  ///
  /// In en, this message translates to:
  /// **'Paste a link instead'**
  String get storefrontImagePasteLinkToggle;

  /// No description provided for @storefrontImageHideLinkToggle.
  ///
  /// In en, this message translates to:
  /// **'Hide link field'**
  String get storefrontImageHideLinkToggle;

  /// No description provided for @storefrontImageLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Image link (https://)'**
  String get storefrontImageLinkLabel;

  /// No description provided for @storefrontImageLinkHint.
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get storefrontImageLinkHint;

  /// No description provided for @storefrontImageUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading image…'**
  String get storefrontImageUploading;

  /// No description provided for @storefrontImageHint.
  ///
  /// In en, this message translates to:
  /// **'JPEG, PNG, WebP, GIF or AVIF, up to 8 MB.'**
  String get storefrontImageHint;

  /// No description provided for @storefrontImageInvalidTypeError.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, WebP, GIF or AVIF image.'**
  String get storefrontImageInvalidTypeError;

  /// No description provided for @storefrontImageTooLargeError.
  ///
  /// In en, this message translates to:
  /// **'That image is over 8 MB. Resize it and try again.'**
  String get storefrontImageTooLargeError;

  /// No description provided for @storefrontImageInvalidUrlError.
  ///
  /// In en, this message translates to:
  /// **'Upload an image, or paste a link that starts with https://'**
  String get storefrontImageInvalidUrlError;

  /// No description provided for @storefrontImageRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Upload an image first.'**
  String get storefrontImageRequiredError;

  /// No description provided for @catalogueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Services and garment prices shown in the customer app.'**
  String get catalogueSubtitle;

  /// No description provided for @catalogueAddCategoryButton.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get catalogueAddCategoryButton;

  /// No description provided for @catalogueAddItemButton.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get catalogueAddItemButton;

  /// No description provided for @catalogueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No catalogue categories yet'**
  String get catalogueEmptyTitle;

  /// No description provided for @catalogueEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a category first, then add items and prices under it.'**
  String get catalogueEmptyBody;

  /// No description provided for @catalogueCategoryEmptyItems.
  ///
  /// In en, this message translates to:
  /// **'No items in this category yet.'**
  String get catalogueCategoryEmptyItems;

  /// No description provided for @catalogueExpressAllowedBadge.
  ///
  /// In en, this message translates to:
  /// **'Express'**
  String get catalogueExpressAllowedBadge;

  /// No description provided for @catalogueStandardOnlyBadge.
  ///
  /// In en, this message translates to:
  /// **'Standard only'**
  String get catalogueStandardOnlyBadge;

  /// No description provided for @catalogueHiddenBadge.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get catalogueHiddenBadge;

  /// No description provided for @catalogueTurnaroundChip.
  ///
  /// In en, this message translates to:
  /// **'{hours}h turnaround'**
  String catalogueTurnaroundChip(String hours);

  /// No description provided for @catalogueSortChip.
  ///
  /// In en, this message translates to:
  /// **'Order {order}'**
  String catalogueSortChip(String order);

  /// No description provided for @catalogueUnitPerPiece.
  ///
  /// In en, this message translates to:
  /// **'per piece'**
  String get catalogueUnitPerPiece;

  /// No description provided for @catalogueUnitPerPair.
  ///
  /// In en, this message translates to:
  /// **'per pair'**
  String get catalogueUnitPerPair;

  /// No description provided for @catalogueUnitPerSet.
  ///
  /// In en, this message translates to:
  /// **'per set'**
  String get catalogueUnitPerSet;

  /// No description provided for @catalogueUnitPerKg.
  ///
  /// In en, this message translates to:
  /// **'per kg'**
  String get catalogueUnitPerKg;

  /// No description provided for @catalogueUnitPieceLabel.
  ///
  /// In en, this message translates to:
  /// **'Piece'**
  String get catalogueUnitPieceLabel;

  /// No description provided for @catalogueUnitPairLabel.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get catalogueUnitPairLabel;

  /// No description provided for @catalogueUnitSetLabel.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get catalogueUnitSetLabel;

  /// No description provided for @catalogueUnitKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Kilogram (kg)'**
  String get catalogueUnitKgLabel;

  /// No description provided for @catalogueEditCategoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String catalogueEditCategoryTooltip(String name);

  /// No description provided for @catalogueDeleteCategoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String catalogueDeleteCategoryTooltip(String name);

  /// No description provided for @catalogueEditItemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String catalogueEditItemTooltip(String name);

  /// No description provided for @catalogueDeleteItemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String catalogueDeleteItemTooltip(String name);

  /// No description provided for @catalogueToggleItemActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Update {name} visibility?'**
  String catalogueToggleItemActiveTitle(String name);

  /// No description provided for @catalogueToggleItemShowBody.
  ///
  /// In en, this message translates to:
  /// **'Customers will immediately see {name} in the booking catalogue.'**
  String catalogueToggleItemShowBody(String name);

  /// No description provided for @catalogueToggleItemHideBody.
  ///
  /// In en, this message translates to:
  /// **'Customers will no longer see {name} for new bookings. Existing orders keep their price.'**
  String catalogueToggleItemHideBody(String name);

  /// No description provided for @catalogueConfirmSaveCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Save category changes?'**
  String get catalogueConfirmSaveCategoryTitle;

  /// No description provided for @catalogueConfirmSaveCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Customers will see updated category names, turnaround, and visibility right away.'**
  String get catalogueConfirmSaveCategoryBody;

  /// No description provided for @catalogueConfirmSaveItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Save item and price?'**
  String get catalogueConfirmSaveItemTitle;

  /// No description provided for @catalogueConfirmSaveItemBody.
  ///
  /// In en, this message translates to:
  /// **'Customers will see {name} at {price} in the app right away.'**
  String catalogueConfirmSaveItemBody(String name, String price);

  /// No description provided for @catalogueConfirmUpdateButton.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get catalogueConfirmUpdateButton;

  /// No description provided for @catalogueDeleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String catalogueDeleteCategoryTitle(String name);

  /// No description provided for @catalogueDeleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Empty categories are permanently removed. Categories with items must have their items moved or removed first.'**
  String get catalogueDeleteCategoryBody;

  /// No description provided for @catalogueDeleteCategoryHasItemsNotice.
  ///
  /// In en, this message translates to:
  /// **'Move or delete the items inside {name} before deleting this category.'**
  String catalogueDeleteCategoryHasItemsNotice(String name);

  /// No description provided for @catalogueDeleteItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String catalogueDeleteItemTitle(String name);

  /// No description provided for @catalogueDeleteItemBody.
  ///
  /// In en, this message translates to:
  /// **'If past orders reference {name}, it is hidden from new orders instead of erased. This affects the live catalogue immediately.'**
  String catalogueDeleteItemBody(String name);

  /// No description provided for @catalogueDeleteConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get catalogueDeleteConfirmButton;

  /// No description provided for @catalogueCategoryNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get catalogueCategoryNewTitle;

  /// No description provided for @catalogueCategoryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get catalogueCategoryEditTitle;

  /// No description provided for @catalogueCategoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get catalogueCategoryNameLabel;

  /// No description provided for @catalogueCategoryNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Steam Ironing'**
  String get catalogueCategoryNameHint;

  /// No description provided for @catalogueCategoryNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a category name of 2 to 60 characters.'**
  String get catalogueCategoryNameError;

  /// No description provided for @catalogueCategorySlugLabel.
  ///
  /// In en, this message translates to:
  /// **'URL slug'**
  String get catalogueCategorySlugLabel;

  /// No description provided for @catalogueCategorySlugHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. steam-ironing'**
  String get catalogueCategorySlugHint;

  /// No description provided for @catalogueCategorySlugHelper.
  ///
  /// In en, this message translates to:
  /// **'Lowercase letters, numbers, and hyphens.'**
  String get catalogueCategorySlugHelper;

  /// No description provided for @catalogueCategorySlugError.
  ///
  /// In en, this message translates to:
  /// **'Use 2 to 60 lowercase letters, digits, or single hyphens.'**
  String get catalogueCategorySlugError;

  /// No description provided for @catalogueCategoryImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Category image (optional)'**
  String get catalogueCategoryImageLabel;

  /// No description provided for @catalogueCategoryTurnaroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Turnaround hours (optional)'**
  String get catalogueCategoryTurnaroundLabel;

  /// No description provided for @catalogueCategoryTurnaroundDefaultHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the business default ({hours} hours).'**
  String catalogueCategoryTurnaroundDefaultHelper(String hours);

  /// No description provided for @catalogueCategoryTurnaroundFallbackHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the business default turnaround.'**
  String get catalogueCategoryTurnaroundFallbackHelper;

  /// No description provided for @catalogueCategoryTurnaroundError.
  ///
  /// In en, this message translates to:
  /// **'Enter hours between 1 and 720, or leave empty.'**
  String get catalogueCategoryTurnaroundError;

  /// No description provided for @catalogueCategorySortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort order'**
  String get catalogueCategorySortLabel;

  /// No description provided for @catalogueCategorySortHelper.
  ///
  /// In en, this message translates to:
  /// **'Lower numbers appear first.'**
  String get catalogueCategorySortHelper;

  /// No description provided for @catalogueCategorySortError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 0 or more.'**
  String get catalogueCategorySortError;

  /// No description provided for @catalogueCategoryExpressTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow Express bookings'**
  String get catalogueCategoryExpressTitle;

  /// No description provided for @catalogueCategoryExpressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers can pick Express turnaround when every category in the basket allows it.'**
  String get catalogueCategoryExpressSubtitle;

  /// No description provided for @catalogueCategoryActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Visible to customers'**
  String get catalogueCategoryActiveTitle;

  /// No description provided for @catalogueCategoryActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hidden categories and their items do not appear in the customer app.'**
  String get catalogueCategoryActiveSubtitle;

  /// No description provided for @catalogueCategorySaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save category'**
  String get catalogueCategorySaveButton;

  /// No description provided for @catalogueCategorySavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Category saved'**
  String get catalogueCategorySavedSnack;

  /// No description provided for @catalogueCategoryDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Category deleted'**
  String get catalogueCategoryDeletedSnack;

  /// No description provided for @catalogueItemNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get catalogueItemNewTitle;

  /// No description provided for @catalogueItemEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get catalogueItemEditTitle;

  /// No description provided for @catalogueItemCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get catalogueItemCategoryLabel;

  /// No description provided for @catalogueItemCategoryError.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get catalogueItemCategoryError;

  /// No description provided for @catalogueItemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get catalogueItemNameLabel;

  /// No description provided for @catalogueItemNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Cotton Shirt'**
  String get catalogueItemNameHint;

  /// No description provided for @catalogueItemNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter an item name of 2 to 80 characters.'**
  String get catalogueItemNameError;

  /// No description provided for @catalogueItemDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get catalogueItemDescriptionLabel;

  /// No description provided for @catalogueItemDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Crisp steam press on hanger or folded'**
  String get catalogueItemDescriptionHint;

  /// No description provided for @catalogueItemDescriptionError.
  ///
  /// In en, this message translates to:
  /// **'Keep the description to 300 characters or fewer.'**
  String get catalogueItemDescriptionError;

  /// No description provided for @catalogueItemUnitHeading.
  ///
  /// In en, this message translates to:
  /// **'Pricing unit'**
  String get catalogueItemUnitHeading;

  /// No description provided for @catalogueItemPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Regular price (₹)'**
  String get catalogueItemPriceLabel;

  /// No description provided for @catalogueItemPriceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 25 or 25.50'**
  String get catalogueItemPriceHint;

  /// No description provided for @catalogueItemPriceError.
  ///
  /// In en, this message translates to:
  /// **'Enter a price in rupees above ₹0.'**
  String get catalogueItemPriceError;

  /// No description provided for @catalogueItemOfferPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Offer price in ₹ (optional)'**
  String get catalogueItemOfferPriceLabel;

  /// No description provided for @catalogueItemOfferPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no offer'**
  String get catalogueItemOfferPriceHint;

  /// No description provided for @catalogueItemOfferPriceHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown with the regular price crossed out. Must be lower than the regular price.'**
  String get catalogueItemOfferPriceHelper;

  /// No description provided for @catalogueItemOfferPriceError.
  ///
  /// In en, this message translates to:
  /// **'Enter an offer price above ₹0 and lower than the regular price, or leave empty.'**
  String get catalogueItemOfferPriceError;

  /// No description provided for @catalogueItemImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Item photo (optional)'**
  String get catalogueItemImageLabel;

  /// No description provided for @catalogueItemActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Visible to customers'**
  String get catalogueItemActiveTitle;

  /// No description provided for @catalogueItemActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off to hide this item without losing past order history.'**
  String get catalogueItemActiveSubtitle;

  /// No description provided for @catalogueItemSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save item'**
  String get catalogueItemSaveButton;

  /// No description provided for @catalogueItemSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Item saved'**
  String get catalogueItemSavedSnack;

  /// No description provided for @catalogueItemDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Item deleted'**
  String get catalogueItemDeletedSnack;

  /// No description provided for @catalogueItemDeactivatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Item is on past orders, so it was hidden instead of deleted'**
  String get catalogueItemDeactivatedSnack;

  /// No description provided for @promoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discount codes and referral rules shown in the customer app.'**
  String get promoSubtitle;

  /// No description provided for @promoAddButton.
  ///
  /// In en, this message translates to:
  /// **'New promotion'**
  String get promoAddButton;

  /// No description provided for @promoIncludeRewardsFilter.
  ///
  /// In en, this message translates to:
  /// **'Include referral reward codes'**
  String get promoIncludeRewardsFilter;

  /// No description provided for @promoEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No promotions yet'**
  String get promoEmptyTitle;

  /// No description provided for @promoEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a public coupon code for seasonal offers or first-order discounts.'**
  String get promoEmptyBody;

  /// No description provided for @promoKindSystemBadge.
  ///
  /// In en, this message translates to:
  /// **'System rule'**
  String get promoKindSystemBadge;

  /// No description provided for @promoKindPersonalBadge.
  ///
  /// In en, this message translates to:
  /// **'Personal reward'**
  String get promoKindPersonalBadge;

  /// No description provided for @promoStateLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get promoStateLive;

  /// No description provided for @promoStateScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get promoStateScheduled;

  /// No description provided for @promoStateExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get promoStateExpired;

  /// No description provided for @promoStateDepleted.
  ///
  /// In en, this message translates to:
  /// **'Limit reached'**
  String get promoStateDepleted;

  /// No description provided for @promoStateOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get promoStateOff;

  /// No description provided for @promoDiscountPercentSummary.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off'**
  String promoDiscountPercentSummary(String percent);

  /// No description provided for @promoDiscountPercentCappedSummary.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off up to {cap}'**
  String promoDiscountPercentCappedSummary(String percent, String cap);

  /// No description provided for @promoDiscountFlatSummary.
  ///
  /// In en, this message translates to:
  /// **'{amount} off'**
  String promoDiscountFlatSummary(String amount);

  /// No description provided for @promoMinOrderSummary.
  ///
  /// In en, this message translates to:
  /// **'Min order {amount}'**
  String promoMinOrderSummary(String amount);

  /// No description provided for @promoNoMinOrderSummary.
  ///
  /// In en, this message translates to:
  /// **'No minimum order'**
  String get promoNoMinOrderSummary;

  /// No description provided for @promoRedemptionsUnlimited.
  ///
  /// In en, this message translates to:
  /// **'{used} used'**
  String promoRedemptionsUnlimited(String used);

  /// No description provided for @promoRedemptionsCapped.
  ///
  /// In en, this message translates to:
  /// **'{used} / {max} used'**
  String promoRedemptionsCapped(String used, String max);

  /// No description provided for @promoPerCustomerSummary.
  ///
  /// In en, this message translates to:
  /// **'{limit} per customer'**
  String promoPerCustomerSummary(String limit);

  /// No description provided for @promoValidityWindow.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to} IST'**
  String promoValidityWindow(String from, String to);

  /// No description provided for @promoSystemLockedHint.
  ///
  /// In en, this message translates to:
  /// **'System referral promotion — switch on or off here.'**
  String get promoSystemLockedHint;

  /// No description provided for @promoNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New promotion'**
  String get promoNewTitle;

  /// No description provided for @promoEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit promotion'**
  String get promoEditTitle;

  /// No description provided for @promoEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get promoEditButton;

  /// No description provided for @promoCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoCodeLabel;

  /// No description provided for @promoCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. WELCOME20'**
  String get promoCodeHint;

  /// No description provided for @promoCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'3 to 20 uppercase letters or digits.'**
  String get promoCodeHelper;

  /// No description provided for @promoTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get promoTitleLabel;

  /// No description provided for @promoTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 20% off your first wash'**
  String get promoTitleHint;

  /// No description provided for @promoDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get promoDescriptionLabel;

  /// No description provided for @promoDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Shown on the Offers screen in the customer app'**
  String get promoDescriptionHint;

  /// No description provided for @promoTypeHeading.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get promoTypeHeading;

  /// No description provided for @promoTypePercentLabel.
  ///
  /// In en, this message translates to:
  /// **'Percentage (%)'**
  String get promoTypePercentLabel;

  /// No description provided for @promoTypeFlatLabel.
  ///
  /// In en, this message translates to:
  /// **'Flat amount (₹)'**
  String get promoTypeFlatLabel;

  /// No description provided for @promoValuePercentLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount percentage (%)'**
  String get promoValuePercentLabel;

  /// No description provided for @promoValuePercentHint.
  ///
  /// In en, this message translates to:
  /// **'1 to 100'**
  String get promoValuePercentHint;

  /// No description provided for @promoValueFlatLabel.
  ///
  /// In en, this message translates to:
  /// **'Flat discount (₹)'**
  String get promoValueFlatLabel;

  /// No description provided for @promoValueFlatHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 50'**
  String get promoValueFlatHint;

  /// No description provided for @promoMinOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum order in ₹ (optional)'**
  String get promoMinOrderLabel;

  /// No description provided for @promoMinOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no minimum'**
  String get promoMinOrderHint;

  /// No description provided for @promoMaxDiscountLabel.
  ///
  /// In en, this message translates to:
  /// **'Maximum discount cap in ₹ (optional)'**
  String get promoMaxDiscountLabel;

  /// No description provided for @promoMaxDiscountHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no cap'**
  String get promoMaxDiscountHint;

  /// No description provided for @promoPerCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Uses per customer (optional)'**
  String get promoPerCustomerLabel;

  /// No description provided for @promoPerCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1 (leave empty for unlimited)'**
  String get promoPerCustomerHint;

  /// No description provided for @promoMaxRedemptionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Total redemptions cap (optional)'**
  String get promoMaxRedemptionsLabel;

  /// No description provided for @promoMaxRedemptionsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 200 (leave empty for unlimited)'**
  String get promoMaxRedemptionsHint;

  /// No description provided for @promoValidFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts (IST, YYYY-MM-DD HH:mm)'**
  String get promoValidFromLabel;

  /// No description provided for @promoValidToLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends (IST, YYYY-MM-DD HH:mm)'**
  String get promoValidToLabel;

  /// No description provided for @promoPickDateTimeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick date and time'**
  String get promoPickDateTimeTooltip;

  /// No description provided for @promoImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Offer banner image (optional)'**
  String get promoImageLabel;

  /// No description provided for @promoActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get promoActiveTitle;

  /// No description provided for @promoActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers can apply this promotion during its valid dates.'**
  String get promoActiveSubtitle;

  /// No description provided for @promoSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save promotion'**
  String get promoSaveButton;

  /// No description provided for @promoErrorCode.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 20 letters or digits, with no spaces.'**
  String get promoErrorCode;

  /// No description provided for @promoErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a title of 3 to 80 characters.'**
  String get promoErrorTitle;

  /// No description provided for @promoErrorDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep the description to 500 characters or fewer.'**
  String get promoErrorDescription;

  /// No description provided for @promoErrorPercentValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 100.'**
  String get promoErrorPercentValue;

  /// No description provided for @promoErrorFlatValue.
  ///
  /// In en, this message translates to:
  /// **'Enter the discount in rupees, such as 50.'**
  String get promoErrorFlatValue;

  /// No description provided for @promoErrorMinOrder.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount in rupees, or leave it empty for no minimum.'**
  String get promoErrorMinOrder;

  /// No description provided for @promoErrorMaxDiscount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount in rupees, or leave it empty for no cap.'**
  String get promoErrorMaxDiscount;

  /// No description provided for @promoErrorPerCustomer.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 1 or more, or leave it empty for no limit.'**
  String get promoErrorPerCustomer;

  /// No description provided for @promoErrorMaxRedemptions.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 1 or more, or leave it empty for no cap.'**
  String get promoErrorMaxRedemptions;

  /// No description provided for @promoErrorValidFrom.
  ///
  /// In en, this message translates to:
  /// **'Choose the start date and time.'**
  String get promoErrorValidFrom;

  /// No description provided for @promoErrorValidTo.
  ///
  /// In en, this message translates to:
  /// **'Choose the end date and time.'**
  String get promoErrorValidTo;

  /// No description provided for @promoErrorEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end must be after the start.'**
  String get promoErrorEndBeforeStart;

  /// No description provided for @promoConfirmSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save promotion?'**
  String get promoConfirmSaveTitle;

  /// No description provided for @promoConfirmSaveBody.
  ///
  /// In en, this message translates to:
  /// **'Customers will immediately see updated terms for code {code}.'**
  String promoConfirmSaveBody(String code);

  /// No description provided for @promoConfirmToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch {code} {state}?'**
  String promoConfirmToggleTitle(String code, String state);

  /// No description provided for @promoConfirmToggleOnWord.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get promoConfirmToggleOnWord;

  /// No description provided for @promoConfirmToggleOffWord.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get promoConfirmToggleOffWord;

  /// No description provided for @promoConfirmToggleBody.
  ///
  /// In en, this message translates to:
  /// **'This takes effect immediately for customers at checkout.'**
  String get promoConfirmToggleBody;

  /// No description provided for @promoConfirmActionButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get promoConfirmActionButton;

  /// No description provided for @promoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {code}?'**
  String promoDeleteTitle(String code);

  /// No description provided for @promoDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Unused promotions are deleted permanently. Promotions already redeemed on orders are switched off instead.'**
  String get promoDeleteBody;

  /// No description provided for @promoDeleteConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete promotion'**
  String get promoDeleteConfirmButton;

  /// No description provided for @promoSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Promotion saved'**
  String get promoSavedSnack;

  /// No description provided for @promoDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Promotion deleted'**
  String get promoDeletedSnack;

  /// No description provided for @promoDeactivatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Promotion was used before, so it was switched off instead'**
  String get promoDeactivatedSnack;

  /// No description provided for @bannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Home carousel banners shown at the top of the customer app.'**
  String get bannerSubtitle;

  /// No description provided for @bannerAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add banner'**
  String get bannerAddButton;

  /// No description provided for @bannerEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No banners yet'**
  String get bannerEmptyTitle;

  /// No description provided for @bannerEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Upload a wide 16:9 banner to highlight seasonal offers or pickup reminders.'**
  String get bannerEmptyBody;

  /// No description provided for @bannerUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled banner'**
  String get bannerUntitled;

  /// No description provided for @bannerSortOrderBadge.
  ///
  /// In en, this message translates to:
  /// **'Sort order {order}'**
  String bannerSortOrderBadge(String order);

  /// No description provided for @bannerActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get bannerActiveBadge;

  /// No description provided for @bannerHiddenBadge.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get bannerHiddenBadge;

  /// No description provided for @bannerLinkLine.
  ///
  /// In en, this message translates to:
  /// **'Opens {link}'**
  String bannerLinkLine(String link);

  /// No description provided for @bannerNoLinkLine.
  ///
  /// In en, this message translates to:
  /// **'No tap link'**
  String get bannerNoLinkLine;

  /// No description provided for @bannerNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New banner'**
  String get bannerNewTitle;

  /// No description provided for @bannerEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit banner'**
  String get bannerEditTitle;

  /// No description provided for @bannerImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Banner image (16:9 recommended)'**
  String get bannerImageLabel;

  /// No description provided for @bannerTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Caption / title (optional)'**
  String get bannerTitleLabel;

  /// No description provided for @bannerTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Free pickup above ₹300'**
  String get bannerTitleHint;

  /// No description provided for @bannerTitleError.
  ///
  /// In en, this message translates to:
  /// **'Keep the title to 120 characters or fewer.'**
  String get bannerTitleError;

  /// No description provided for @bannerLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Tap target (optional)'**
  String get bannerLinkLabel;

  /// No description provided for @bannerLinkHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. /offers or https://irondost.in'**
  String get bannerLinkHint;

  /// No description provided for @bannerLinkHelper.
  ///
  /// In en, this message translates to:
  /// **'App screen starting with / or web link starting with https://'**
  String get bannerLinkHelper;

  /// No description provided for @bannerLinkError.
  ///
  /// In en, this message translates to:
  /// **'Enter an app path like /offers or an https:// link, or leave empty.'**
  String get bannerLinkError;

  /// No description provided for @bannerSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort order'**
  String get bannerSortLabel;

  /// No description provided for @bannerSortHelper.
  ///
  /// In en, this message translates to:
  /// **'0 shows first, then ascending.'**
  String get bannerSortHelper;

  /// No description provided for @bannerSortError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 0 or more.'**
  String get bannerSortError;

  /// No description provided for @bannerActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Show on customer Home'**
  String get bannerActiveTitle;

  /// No description provided for @bannerActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Inactive banners stay saved here without showing to customers.'**
  String get bannerActiveSubtitle;

  /// No description provided for @bannerSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save banner'**
  String get bannerSaveButton;

  /// No description provided for @bannerConfirmSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save banner?'**
  String get bannerConfirmSaveTitle;

  /// No description provided for @bannerConfirmSaveBody.
  ///
  /// In en, this message translates to:
  /// **'Active banners update on the customer app Home screen right away.'**
  String get bannerConfirmSaveBody;

  /// No description provided for @bannerConfirmToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Update banner visibility?'**
  String get bannerConfirmToggleTitle;

  /// No description provided for @bannerConfirmToggleBody.
  ///
  /// In en, this message translates to:
  /// **'This immediately changes what customers see on their Home carousel.'**
  String get bannerConfirmToggleBody;

  /// No description provided for @bannerConfirmActionButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get bannerConfirmActionButton;

  /// No description provided for @bannerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this banner?'**
  String get bannerDeleteTitle;

  /// No description provided for @bannerDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the banner from the list and the customer Home screen. This cannot be undone.'**
  String get bannerDeleteBody;

  /// No description provided for @bannerDeleteConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete banner'**
  String get bannerDeleteConfirmButton;

  /// No description provided for @bannerSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Banner saved'**
  String get bannerSavedSnack;

  /// No description provided for @bannerDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Banner deleted'**
  String get bannerDeletedSnack;

  /// No description provided for @campaignComposeHeading.
  ///
  /// In en, this message translates to:
  /// **'New notification'**
  String get campaignComposeHeading;

  /// No description provided for @campaignComposeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Goes to customers’ phones as a push and into the Notifications inbox in the app.'**
  String get campaignComposeSubtitle;

  /// No description provided for @campaignPreviewHeading.
  ///
  /// In en, this message translates to:
  /// **'Lock-screen preview'**
  String get campaignPreviewHeading;

  /// No description provided for @campaignPreviewClock.
  ///
  /// In en, this message translates to:
  /// **'9:41'**
  String get campaignPreviewClock;

  /// No description provided for @campaignPreviewAppLine.
  ///
  /// In en, this message translates to:
  /// **'IronDost · now'**
  String get campaignPreviewAppLine;

  /// No description provided for @campaignPreviewPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification title'**
  String get campaignPreviewPlaceholderTitle;

  /// No description provided for @campaignPreviewPlaceholderBody.
  ///
  /// In en, this message translates to:
  /// **'Your message appears here.'**
  String get campaignPreviewPlaceholderBody;

  /// No description provided for @campaignTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get campaignTitleLabel;

  /// No description provided for @campaignTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Free pickup & delivery this week'**
  String get campaignTitleHint;

  /// No description provided for @campaignTitleCounter.
  ///
  /// In en, this message translates to:
  /// **'{count}/65. Short and specific works best.'**
  String campaignTitleCounter(String count);

  /// No description provided for @campaignTitleRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Add a short title.'**
  String get campaignTitleRequiredError;

  /// No description provided for @campaignTitleTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Keep it to 65 characters so it isn’t cut off.'**
  String get campaignTitleTooLongError;

  /// No description provided for @campaignBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get campaignBodyLabel;

  /// No description provided for @campaignBodyHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Book in 2 taps for next-day steam press.'**
  String get campaignBodyHint;

  /// No description provided for @campaignBodyCounter.
  ///
  /// In en, this message translates to:
  /// **'{count}/240'**
  String campaignBodyCounter(String count);

  /// No description provided for @campaignBodyRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Write the message.'**
  String get campaignBodyRequiredError;

  /// No description provided for @campaignBodyTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Keep it to 240 characters.'**
  String get campaignBodyTooLongError;

  /// No description provided for @campaignImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Image (optional)'**
  String get campaignImageLabel;

  /// No description provided for @campaignImageHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown large on Android and as an attachment on iPhone. Wide 2:1 images look best.'**
  String get campaignImageHelper;

  /// No description provided for @campaignLinkHeading.
  ///
  /// In en, this message translates to:
  /// **'When tapped, open'**
  String get campaignLinkHeading;

  /// No description provided for @campaignLinkPresetNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing (just open app)'**
  String get campaignLinkPresetNone;

  /// No description provided for @campaignLinkPresetCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Book a pickup'**
  String get campaignLinkPresetCatalogue;

  /// No description provided for @campaignLinkPresetOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get campaignLinkPresetOffers;

  /// No description provided for @campaignLinkPresetBasket.
  ///
  /// In en, this message translates to:
  /// **'Basket'**
  String get campaignLinkPresetBasket;

  /// No description provided for @campaignLinkPresetOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get campaignLinkPresetOrders;

  /// No description provided for @campaignLinkPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom link…'**
  String get campaignLinkPresetCustom;

  /// No description provided for @campaignCustomLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'App screen or https:// link'**
  String get campaignCustomLinkLabel;

  /// No description provided for @campaignCustomLinkHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. /offers or https://irondost.in/get'**
  String get campaignCustomLinkHint;

  /// No description provided for @campaignCustomLinkError.
  ///
  /// In en, this message translates to:
  /// **'Enter an app screen such as /offers, or a link starting with https://'**
  String get campaignCustomLinkError;

  /// No description provided for @campaignAudienceHeading.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get campaignAudienceHeading;

  /// No description provided for @campaignAudienceAllLabel.
  ///
  /// In en, this message translates to:
  /// **'All customers'**
  String get campaignAudienceAllLabel;

  /// No description provided for @campaignAudienceAllHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone who has the app.'**
  String get campaignAudienceAllHint;

  /// No description provided for @campaignAudienceAreaLabel.
  ///
  /// In en, this message translates to:
  /// **'By area (PIN code)'**
  String get campaignAudienceAreaLabel;

  /// No description provided for @campaignAudienceAreaHint.
  ///
  /// In en, this message translates to:
  /// **'Customers with a saved address in these PIN codes.'**
  String get campaignAudienceAreaHint;

  /// No description provided for @campaignAudienceInactiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Haven’t ordered lately'**
  String get campaignAudienceInactiveLabel;

  /// No description provided for @campaignAudienceInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Ordered before, but not in the last N days.'**
  String get campaignAudienceInactiveHint;

  /// No description provided for @campaignAudienceNeverLabel.
  ///
  /// In en, this message translates to:
  /// **'Never ordered'**
  String get campaignAudienceNeverLabel;

  /// No description provided for @campaignAudienceNeverHint.
  ///
  /// In en, this message translates to:
  /// **'Signed up, but never placed an order.'**
  String get campaignAudienceNeverHint;

  /// No description provided for @campaignPincodesLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit PIN codes'**
  String get campaignPincodesLabel;

  /// No description provided for @campaignPincodesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 500074, 500070, 500035'**
  String get campaignPincodesHint;

  /// No description provided for @campaignPincodesError.
  ///
  /// In en, this message translates to:
  /// **'Enter one or more 6-digit PIN codes, separated by commas.'**
  String get campaignPincodesError;

  /// No description provided for @campaignInactiveDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'No order in the last … days'**
  String get campaignInactiveDaysLabel;

  /// No description provided for @campaignInactiveDaysError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number of days, 1 or more.'**
  String get campaignInactiveDaysError;

  /// No description provided for @campaignAudienceIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Finish the audience details to see who it reaches.'**
  String get campaignAudienceIncomplete;

  /// No description provided for @campaignAudienceCounting.
  ///
  /// In en, this message translates to:
  /// **'Counting audience…'**
  String get campaignAudienceCounting;

  /// No description provided for @campaignAudienceCountError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t count the audience.'**
  String get campaignAudienceCountError;

  /// No description provided for @campaignAudienceCountSummary.
  ///
  /// In en, this message translates to:
  /// **'{reachable} of {customers} matching customers will get the push.'**
  String campaignAudienceCountSummary(String reachable, String customers);

  /// No description provided for @campaignAudienceInboxRestNote.
  ///
  /// In en, this message translates to:
  /// **'The rest see it in their app inbox when they open IronDost.'**
  String get campaignAudienceInboxRestNote;

  /// No description provided for @campaignWhenHeading.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get campaignWhenHeading;

  /// No description provided for @campaignWhenNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get campaignWhenNow;

  /// No description provided for @campaignWhenLater.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get campaignWhenLater;

  /// No description provided for @campaignScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Send at (IST, YYYY-MM-DD HH:mm)'**
  String get campaignScheduleLabel;

  /// No description provided for @campaignScheduleHelper.
  ///
  /// In en, this message translates to:
  /// **'Customers respond best between 7–9 AM and 6–8 PM IST.'**
  String get campaignScheduleHelper;

  /// No description provided for @campaignScheduleInvalidError.
  ///
  /// In en, this message translates to:
  /// **'Pick a date and time.'**
  String get campaignScheduleInvalidError;

  /// No description provided for @campaignScheduleTooEarlyError.
  ///
  /// In en, this message translates to:
  /// **'Pick a time at least a minute from now.'**
  String get campaignScheduleTooEarlyError;

  /// No description provided for @campaignTestHeading.
  ///
  /// In en, this message translates to:
  /// **'Send a test first (recommended)'**
  String get campaignTestHeading;

  /// No description provided for @campaignTestPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer mobile number'**
  String get campaignTestPhoneLabel;

  /// No description provided for @campaignTestPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'+91 98765 43210'**
  String get campaignTestPhoneHint;

  /// No description provided for @campaignTestSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send test'**
  String get campaignTestSendButton;

  /// No description provided for @campaignTestHelper.
  ///
  /// In en, this message translates to:
  /// **'Must belong to a customer account with the IronDost app. Only that phone gets it.'**
  String get campaignTestHelper;

  /// No description provided for @campaignTestDeliveredSnack.
  ///
  /// In en, this message translates to:
  /// **'Test sent. Check that phone.'**
  String get campaignTestDeliveredSnack;

  /// No description provided for @campaignTestNoDevicesSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved to their inbox, but that phone hasn’t turned on notifications.'**
  String get campaignTestNoDevicesSnack;

  /// No description provided for @campaignTestRefusedSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved to their inbox, but the push was refused by their phone.'**
  String get campaignTestRefusedSnack;

  /// No description provided for @campaignMaybeSentWarning.
  ///
  /// In en, this message translates to:
  /// **'The connection dropped before the server answered, so this notification may already be going out. Check Sent and scheduled below. Sending again unchanged will not send twice.'**
  String get campaignMaybeSentWarning;

  /// No description provided for @campaignSubmitSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send notification'**
  String get campaignSubmitSendButton;

  /// No description provided for @campaignSubmitScheduleButton.
  ///
  /// In en, this message translates to:
  /// **'Schedule notification'**
  String get campaignSubmitScheduleButton;

  /// No description provided for @campaignFixFieldsHint.
  ///
  /// In en, this message translates to:
  /// **'Fix the highlighted fields first.'**
  String get campaignFixFieldsHint;

  /// No description provided for @campaignConfirmSendNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Send this notification now?'**
  String get campaignConfirmSendNowTitle;

  /// No description provided for @campaignConfirmScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule this notification?'**
  String get campaignConfirmScheduleTitle;

  /// No description provided for @campaignConfirmSendBodyWithReach.
  ///
  /// In en, this message translates to:
  /// **'“{title}” goes to {audience} ({reachable} with notifications on, {customers} total). A sent notification cannot be taken back.'**
  String campaignConfirmSendBodyWithReach(
    String title,
    String audience,
    String reachable,
    String customers,
  );

  /// No description provided for @campaignConfirmSendBodyNoReach.
  ///
  /// In en, this message translates to:
  /// **'“{title}” goes to {audience}. A sent notification cannot be taken back.'**
  String campaignConfirmSendBodyNoReach(String title, String audience);

  /// No description provided for @campaignConfirmScheduleBodyWithReach.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will go to {audience} (~{reachable} with notifications on) at {when} IST.'**
  String campaignConfirmScheduleBodyWithReach(
    String title,
    String audience,
    String reachable,
    String when,
  );

  /// No description provided for @campaignConfirmScheduleBodyNoReach.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will go to {audience} at {when} IST.'**
  String campaignConfirmScheduleBodyNoReach(
    String title,
    String audience,
    String when,
  );

  /// No description provided for @campaignConfirmSendButtonWithCount.
  ///
  /// In en, this message translates to:
  /// **'Send to {reachable}'**
  String campaignConfirmSendButtonWithCount(String reachable);

  /// No description provided for @campaignConfirmSendButtonPlain.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get campaignConfirmSendButtonPlain;

  /// No description provided for @campaignConfirmScheduleButton.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get campaignConfirmScheduleButton;

  /// No description provided for @campaignSentNowSnack.
  ///
  /// In en, this message translates to:
  /// **'Sending now. Progress shows below.'**
  String get campaignSentNowSnack;

  /// No description provided for @campaignScheduledSnack.
  ///
  /// In en, this message translates to:
  /// **'Scheduled. You can cancel it below until it goes out.'**
  String get campaignScheduledSnack;

  /// No description provided for @campaignHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Sent and scheduled'**
  String get campaignHistoryHeading;

  /// No description provided for @campaignHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent yet'**
  String get campaignHistoryEmptyTitle;

  /// No description provided for @campaignHistoryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Notifications you send or schedule appear here with delivery counts.'**
  String get campaignHistoryEmptyBody;

  /// No description provided for @campaignStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get campaignStatusScheduled;

  /// No description provided for @campaignStatusSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get campaignStatusSending;

  /// No description provided for @campaignStatusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get campaignStatusSent;

  /// No description provided for @campaignStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get campaignStatusFailed;

  /// No description provided for @campaignStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get campaignStatusCancelled;

  /// No description provided for @campaignAudiencePinSummary.
  ///
  /// In en, this message translates to:
  /// **'PIN {pins}'**
  String campaignAudiencePinSummary(String pins);

  /// No description provided for @campaignAudienceInactiveSummary.
  ///
  /// In en, this message translates to:
  /// **'No order in {days} days'**
  String campaignAudienceInactiveSummary(String days);

  /// No description provided for @campaignCreatedByLine.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String campaignCreatedByLine(String name);

  /// No description provided for @campaignDeliveryStatsLine.
  ///
  /// In en, this message translates to:
  /// **'{delivered} pushed · {recipients} matched · {noDevice} no app · {failed} failed'**
  String campaignDeliveryStatsLine(
    String delivered,
    String recipients,
    String noDevice,
    String failed,
  );

  /// No description provided for @campaignCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get campaignCancelButton;

  /// No description provided for @campaignCancelDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this scheduled notification?'**
  String get campaignCancelDialogTitle;

  /// No description provided for @campaignCancelDialogBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” won’t be sent. You can create it again later.'**
  String campaignCancelDialogBody(String title);

  /// No description provided for @campaignCancelKeepButton.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get campaignCancelKeepButton;

  /// No description provided for @campaignCancelConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel notification'**
  String get campaignCancelConfirmButton;

  /// No description provided for @campaignCancelledSnack.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. It won’t be sent.'**
  String get campaignCancelledSnack;

  /// No description provided for @referralsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Friends get ₹50 off their first order; referrers get a ₹50 code once delivered.'**
  String get referralsSubtitle;

  /// No description provided for @referralsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get referralsFilterAll;

  /// No description provided for @referralsStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get referralsStatusPending;

  /// No description provided for @referralsStatusQualified.
  ///
  /// In en, this message translates to:
  /// **'Qualified'**
  String get referralsStatusQualified;

  /// No description provided for @referralsStatusRewarded.
  ///
  /// In en, this message translates to:
  /// **'Rewarded'**
  String get referralsStatusRewarded;

  /// No description provided for @referralsStatusVoid.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get referralsStatusVoid;

  /// No description provided for @referralsEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'No referrals yet'**
  String get referralsEmptyAllTitle;

  /// No description provided for @referralsEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No referrals with this status'**
  String get referralsEmptyFilteredTitle;

  /// No description provided for @referralsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When a friend joins or places their first order with a customer’s code, it appears here.'**
  String get referralsEmptyBody;

  /// No description provided for @referralsReferrerLabel.
  ///
  /// In en, this message translates to:
  /// **'Referrer'**
  String get referralsReferrerLabel;

  /// No description provided for @referralsFriendLabel.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get referralsFriendLabel;

  /// No description provided for @referralsCodeLine.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String referralsCodeLine(String code);

  /// No description provided for @referralsFirstOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'First order'**
  String get referralsFirstOrderLabel;

  /// No description provided for @referralsNoOrderYet.
  ///
  /// In en, this message translates to:
  /// **'No order placed yet'**
  String get referralsNoOrderYet;

  /// No description provided for @referralsRewardCodeLine.
  ///
  /// In en, this message translates to:
  /// **'Reward code: {code}'**
  String referralsRewardCodeLine(String code);

  /// No description provided for @referralsJoinedLine.
  ///
  /// In en, this message translates to:
  /// **'Joined {when}'**
  String referralsJoinedLine(String when);

  /// No description provided for @referralsRewardedLine.
  ///
  /// In en, this message translates to:
  /// **'Rewarded {when}'**
  String referralsRewardedLine(String when);

  /// No description provided for @referralsVoidButton.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get referralsVoidButton;

  /// No description provided for @referralsVoidDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Void this referral?'**
  String get referralsVoidDialogTitle;

  /// No description provided for @referralsVoidDialogBodyWithReward.
  ///
  /// In en, this message translates to:
  /// **'{name}’s reward code {rewardCode} is switched off if unused. The friend’s first-order discount stays. This cannot be undone.'**
  String referralsVoidDialogBodyWithReward(String name, String rewardCode);

  /// No description provided for @referralsVoidDialogBodyPending.
  ///
  /// In en, this message translates to:
  /// **'{name} will not receive a reward when the friend’s first order is delivered. The friend’s discount stays. This cannot be undone.'**
  String referralsVoidDialogBodyPending(String name);

  /// No description provided for @referralsVoidReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for voiding'**
  String get referralsVoidReasonLabel;

  /// No description provided for @referralsVoidReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Self-referral from duplicate account'**
  String get referralsVoidReasonHint;

  /// No description provided for @referralsVoidReasonHelper.
  ///
  /// In en, this message translates to:
  /// **'3 to 300 characters. Sent with the request for audit review.'**
  String get referralsVoidReasonHelper;

  /// No description provided for @referralsVoidReasonError.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason of at least 3 characters.'**
  String get referralsVoidReasonError;

  /// No description provided for @referralsVoidKeepButton.
  ///
  /// In en, this message translates to:
  /// **'Keep referral'**
  String get referralsVoidKeepButton;

  /// No description provided for @referralsVoidConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Void referral'**
  String get referralsVoidConfirmButton;

  /// No description provided for @referralsVoidedSnack.
  ///
  /// In en, this message translates to:
  /// **'Referral voided'**
  String get referralsVoidedSnack;

  /// No description provided for @referralsLoadMoreButton.
  ///
  /// In en, this message translates to:
  /// **'Load more referrals'**
  String get referralsLoadMoreButton;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get commonDiscard;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonNoName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get commonNoName;

  /// No description provided for @commonCallTooltip.
  ///
  /// In en, this message translates to:
  /// **'Call {who}'**
  String commonCallTooltip(String who);

  /// No description provided for @insightsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat customers, on-time pickups and deliveries, localities and ratings. Dates are IST; test accounts and cancelled orders are left out.'**
  String get insightsSubtitle;

  /// No description provided for @insightsPresetLastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String insightsPresetLastDays(String days);

  /// No description provided for @insightsGeneratedStatus.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to} · worked out {generatedAt}'**
  String insightsGeneratedStatus(String from, String to, String generatedAt);

  /// No description provided for @insightsRangeOrderError.
  ///
  /// In en, this message translates to:
  /// **'The start date is after the end date.'**
  String get insightsRangeOrderError;

  /// No description provided for @insightsRangeTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Choose at most 180 days.'**
  String get insightsRangeTooLongError;

  /// No description provided for @insightsNewCustomersLabel.
  ///
  /// In en, this message translates to:
  /// **'New customers'**
  String get insightsNewCustomersLabel;

  /// No description provided for @insightsNewCustomersSub.
  ///
  /// In en, this message translates to:
  /// **'Signed up in the range'**
  String get insightsNewCustomersSub;

  /// No description provided for @insightsActiveCustomersLabel.
  ///
  /// In en, this message translates to:
  /// **'Active customers'**
  String get insightsActiveCustomersLabel;

  /// No description provided for @insightsActiveCustomersSub.
  ///
  /// In en, this message translates to:
  /// **'{count} ordered 2 or more times'**
  String insightsActiveCustomersSub(String count);

  /// No description provided for @insightsRepeatRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat rate'**
  String get insightsRepeatRateLabel;

  /// No description provided for @insightsMedianDaysSub.
  ///
  /// In en, this message translates to:
  /// **'Median {days} days between orders'**
  String insightsMedianDaysSub(String days);

  /// No description provided for @insightsTooFewRepeatSub.
  ///
  /// In en, this message translates to:
  /// **'Too few repeat orders yet'**
  String get insightsTooFewRepeatSub;

  /// No description provided for @insightsPickupsOnTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Pickups on time'**
  String get insightsPickupsOnTimeLabel;

  /// No description provided for @insightsDeliveriesOnTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Deliveries on time'**
  String get insightsDeliveriesOnTimeLabel;

  /// No description provided for @insightsNoLegs.
  ///
  /// In en, this message translates to:
  /// **'No legs'**
  String get insightsNoLegs;

  /// No description provided for @insightsOnTimeCountOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{onTime} of {total}'**
  String insightsOnTimeCountOfTotal(String onTime, String total);

  /// No description provided for @insightsAverageRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Average rating'**
  String get insightsAverageRatingLabel;

  /// No description provided for @insightsNoRatingsYet.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get insightsNoRatingsYet;

  /// No description provided for @insightsRatingCountSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} rating'**
  String insightsRatingCountSingular(String count);

  /// No description provided for @insightsRatingCountPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} ratings'**
  String insightsRatingCountPlural(String count);

  /// No description provided for @insightsOrdersInRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Orders in range'**
  String get insightsOrdersInRangeLabel;

  /// No description provided for @insightsRevenueInRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Revenue in range'**
  String get insightsRevenueInRangeLabel;

  /// No description provided for @insightsFunnelTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-up funnel'**
  String get insightsFunnelTitle;

  /// No description provided for @insightsFunnelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers who signed up in the range, and how far they have got since.'**
  String get insightsFunnelSubtitle;

  /// No description provided for @insightsFunnelEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody signed up in this range.'**
  String get insightsFunnelEmpty;

  /// No description provided for @insightsFunnelSignedUp.
  ///
  /// In en, this message translates to:
  /// **'Signed up'**
  String get insightsFunnelSignedUp;

  /// No description provided for @insightsFunnelSavedAddress.
  ///
  /// In en, this message translates to:
  /// **'Saved an address'**
  String get insightsFunnelSavedAddress;

  /// No description provided for @insightsFunnelPlacedOrder.
  ///
  /// In en, this message translates to:
  /// **'Placed an order'**
  String get insightsFunnelPlacedOrder;

  /// No description provided for @insightsFunnelDelivered.
  ///
  /// In en, this message translates to:
  /// **'Order delivered'**
  String get insightsFunnelDelivered;

  /// No description provided for @insightsFunnelSecondOrder.
  ///
  /// In en, this message translates to:
  /// **'Ordered again'**
  String get insightsFunnelSecondOrder;

  /// No description provided for @insightsFunnelOfPrevious.
  ///
  /// In en, this message translates to:
  /// **'{percent} of previous'**
  String insightsFunnelOfPrevious(String percent);

  /// No description provided for @insightsOnTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'On-time performance'**
  String get insightsOnTimeTitle;

  /// No description provided for @insightsOnTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Picked up or delivered before the booked window ended.'**
  String get insightsOnTimeSubtitle;

  /// No description provided for @insightsRatingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get insightsRatingsTitle;

  /// No description provided for @insightsRatingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stars customers gave delivered orders in the range.'**
  String get insightsRatingsSubtitle;

  /// No description provided for @insightsRatingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ratings in this range.'**
  String get insightsRatingsEmpty;

  /// No description provided for @insightsLowRatingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Low ratings'**
  String get insightsLowRatingsTitle;

  /// No description provided for @insightsLowRatingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The last 20 ratings of 3★ or fewer. Open the order to follow up.'**
  String get insightsLowRatingsSubtitle;

  /// No description provided for @insightsLowRatingsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No low ratings'**
  String get insightsLowRatingsEmptyTitle;

  /// No description provided for @insightsLowRatingsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Ratings of 3 stars or fewer appear here.'**
  String get insightsLowRatingsEmptyBody;

  /// No description provided for @insightsLowRatingNoComment.
  ///
  /// In en, this message translates to:
  /// **'left no comment'**
  String get insightsLowRatingNoComment;

  /// No description provided for @insightsLocalitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Localities'**
  String get insightsLocalitiesTitle;

  /// No description provided for @insightsLocalitiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'By pickup PIN code, busiest first. Cancelled orders are left out.'**
  String get insightsLocalitiesSubtitle;

  /// No description provided for @insightsLocalitiesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No orders in this range.'**
  String get insightsLocalitiesEmpty;

  /// No description provided for @insightsLocalityUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Area not named'**
  String get insightsLocalityUnnamed;

  /// No description provided for @insightsLocalityAverageBasket.
  ///
  /// In en, this message translates to:
  /// **'Avg {amount}'**
  String insightsLocalityAverageBasket(String amount);

  /// No description provided for @insightsLapsedHeading.
  ///
  /// In en, this message translates to:
  /// **'Customers who have not ordered lately'**
  String get insightsLapsedHeading;

  /// No description provided for @insightsLapsedBand30.
  ///
  /// In en, this message translates to:
  /// **'30–59 days'**
  String get insightsLapsedBand30;

  /// No description provided for @insightsLapsedBand60.
  ///
  /// In en, this message translates to:
  /// **'60–89 days'**
  String get insightsLapsedBand60;

  /// No description provided for @insightsLapsedBand90.
  ///
  /// In en, this message translates to:
  /// **'90+ days'**
  String get insightsLapsedBand90;

  /// No description provided for @insightsLapsedSinceLastOrder.
  ///
  /// In en, this message translates to:
  /// **'since last order'**
  String get insightsLapsedSinceLastOrder;

  /// No description provided for @insightsLapsedCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Lapsed customers'**
  String get insightsLapsedCardTitle;

  /// No description provided for @insightsLapsedCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Last order at least this long ago, as of today. Longest ago first. Test accounts are left out.'**
  String get insightsLapsedCardSubtitle;

  /// No description provided for @insightsLapsedTab30.
  ///
  /// In en, this message translates to:
  /// **'30+ days'**
  String get insightsLapsedTab30;

  /// No description provided for @insightsLapsedTab60.
  ///
  /// In en, this message translates to:
  /// **'60+ days'**
  String get insightsLapsedTab60;

  /// No description provided for @insightsLapsedTab90.
  ///
  /// In en, this message translates to:
  /// **'90+ days'**
  String get insightsLapsedTab90;

  /// No description provided for @insightsLapsedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nobody here'**
  String get insightsLapsedEmptyTitle;

  /// No description provided for @insightsLapsedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No customer’s last order was {days} or more days ago.'**
  String insightsLapsedEmptyBody(String days);

  /// No description provided for @insightsLapsedLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more lapsed customers'**
  String get insightsLapsedLoadMore;

  /// No description provided for @outsideAreaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers who asked to be told when IronDost reaches them. When you start serving a place, call them and mark them as told.'**
  String get outsideAreaSubtitle;

  /// No description provided for @outsideAreaWaitingSingular.
  ///
  /// In en, this message translates to:
  /// **'Waiting now: {count} customer'**
  String outsideAreaWaitingSingular(String count);

  /// No description provided for @outsideAreaWaitingPlural.
  ///
  /// In en, this message translates to:
  /// **'Waiting now: {count} customers'**
  String outsideAreaWaitingPlural(String count);

  /// No description provided for @outsideAreaBandUnder6Label.
  ///
  /// In en, this message translates to:
  /// **'Under 6 km'**
  String get outsideAreaBandUnder6Label;

  /// No description provided for @outsideAreaBandUnder6Hint.
  ///
  /// In en, this message translates to:
  /// **'Inside 6 km but on a PIN code we do not serve'**
  String get outsideAreaBandUnder6Hint;

  /// No description provided for @outsideAreaBand6To8Label.
  ///
  /// In en, this message translates to:
  /// **'6–8 km'**
  String get outsideAreaBand6To8Label;

  /// No description provided for @outsideAreaBand6To8Hint.
  ///
  /// In en, this message translates to:
  /// **'Just past the edge'**
  String get outsideAreaBand6To8Hint;

  /// No description provided for @outsideAreaBand8To10Label.
  ///
  /// In en, this message translates to:
  /// **'8–10 km'**
  String get outsideAreaBand8To10Label;

  /// No description provided for @outsideAreaBand8To10Hint.
  ///
  /// In en, this message translates to:
  /// **'A little further out'**
  String get outsideAreaBand8To10Hint;

  /// No description provided for @outsideAreaBand10PlusLabel.
  ///
  /// In en, this message translates to:
  /// **'10+ km'**
  String get outsideAreaBand10PlusLabel;

  /// No description provided for @outsideAreaBand10PlusHint.
  ///
  /// In en, this message translates to:
  /// **'Well outside'**
  String get outsideAreaBand10PlusHint;

  /// No description provided for @outsideAreaBandUnknownLabel.
  ///
  /// In en, this message translates to:
  /// **'No map pin'**
  String get outsideAreaBandUnknownLabel;

  /// No description provided for @outsideAreaBandUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'The address has no map position'**
  String get outsideAreaBandUnknownHint;

  /// No description provided for @outsideAreaByPinHeading.
  ///
  /// In en, this message translates to:
  /// **'By PIN code and place'**
  String get outsideAreaByPinHeading;

  /// No description provided for @outsideAreaEmptyWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nobody is waiting'**
  String get outsideAreaEmptyWaitingTitle;

  /// No description provided for @outsideAreaEmptyWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'When a customer outside the area taps “Tell me when you’re here”, they appear here, grouped by PIN code and place.'**
  String get outsideAreaEmptyWaitingBody;

  /// No description provided for @outsideAreaGroupWaitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String outsideAreaGroupWaitingCount(String count);

  /// No description provided for @outsideAreaNearestKm.
  ///
  /// In en, this message translates to:
  /// **'nearest {km} km'**
  String outsideAreaNearestKm(String km);

  /// No description provided for @outsideAreaDistanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String outsideAreaDistanceKm(String km);

  /// No description provided for @outsideAreaPinLine.
  ///
  /// In en, this message translates to:
  /// **'PIN {pincode}'**
  String outsideAreaPinLine(String pincode);

  /// No description provided for @outsideAreaRequestsHeading.
  ///
  /// In en, this message translates to:
  /// **'Requests, newest first'**
  String get outsideAreaRequestsHeading;

  /// No description provided for @outsideAreaStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be told'**
  String get outsideAreaStatusOpen;

  /// No description provided for @outsideAreaStatusTold.
  ///
  /// In en, this message translates to:
  /// **'Told'**
  String get outsideAreaStatusTold;

  /// No description provided for @outsideAreaStatusAll.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get outsideAreaStatusAll;

  /// No description provided for @outsideAreaNoOpenRequests.
  ///
  /// In en, this message translates to:
  /// **'No open requests.'**
  String get outsideAreaNoOpenRequests;

  /// No description provided for @outsideAreaEmptyToldTitle.
  ///
  /// In en, this message translates to:
  /// **'Nobody has been told yet'**
  String get outsideAreaEmptyToldTitle;

  /// No description provided for @outsideAreaEmptyToldBody.
  ///
  /// In en, this message translates to:
  /// **'Customers you mark as told stay here as a record.'**
  String get outsideAreaEmptyToldBody;

  /// No description provided for @outsideAreaEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get outsideAreaEmptyAllTitle;

  /// No description provided for @outsideAreaEmptyAllBody.
  ///
  /// In en, this message translates to:
  /// **'Requests appear here when a customer outside the area asks to be told.'**
  String get outsideAreaEmptyAllBody;

  /// No description provided for @outsideAreaAskedAt.
  ///
  /// In en, this message translates to:
  /// **'Asked {when}'**
  String outsideAreaAskedAt(String when);

  /// No description provided for @outsideAreaToldAt.
  ///
  /// In en, this message translates to:
  /// **'Told {when}'**
  String outsideAreaToldAt(String when);

  /// No description provided for @outsideAreaMarkToldButton.
  ///
  /// In en, this message translates to:
  /// **'Mark as told'**
  String get outsideAreaMarkToldButton;

  /// No description provided for @outsideAreaConfirmToldTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark as told?'**
  String get outsideAreaConfirmToldTitle;

  /// No description provided for @outsideAreaConfirmToldBody.
  ///
  /// In en, this message translates to:
  /// **'Use this once you have let {who} know that IronDost now picks up from {locality}. The request leaves the waiting list, and they can ask again later.'**
  String outsideAreaConfirmToldBody(String who, String locality);

  /// No description provided for @outsideAreaMarkedToldSnack.
  ///
  /// In en, this message translates to:
  /// **'Marked {who} as told'**
  String outsideAreaMarkedToldSnack(String who);

  /// No description provided for @outsideAreaThisCustomer.
  ///
  /// In en, this message translates to:
  /// **'this customer'**
  String get outsideAreaThisCustomer;

  /// No description provided for @outsideAreaLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more requests'**
  String get outsideAreaLoadMore;

  /// No description provided for @notifLogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Order updates and staff alerts that did not reach someone’s phone. Retry them, or call the person and mark it followed up.'**
  String get notifLogSubtitle;

  /// No description provided for @notifLogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search order number'**
  String get notifLogSearchHint;

  /// No description provided for @notifLogFilterOutcome.
  ///
  /// In en, this message translates to:
  /// **'Outcome'**
  String get notifLogFilterOutcome;

  /// No description provided for @notifLogFilterApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get notifLogFilterApp;

  /// No description provided for @notifLogFilterFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get notifLogFilterFollowUp;

  /// No description provided for @notifLogFilterWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get notifLogFilterWhen;

  /// No description provided for @notifLogOutcomeProblems.
  ///
  /// In en, this message translates to:
  /// **'Anything not delivered'**
  String get notifLogOutcomeProblems;

  /// No description provided for @notifLogOutcomeNoDevice.
  ///
  /// In en, this message translates to:
  /// **'No phone registered'**
  String get notifLogOutcomeNoDevice;

  /// No description provided for @notifLogOutcomeFailed.
  ///
  /// In en, this message translates to:
  /// **'Not delivered'**
  String get notifLogOutcomeFailed;

  /// No description provided for @notifLogOutcomePartial.
  ///
  /// In en, this message translates to:
  /// **'Reached some phones'**
  String get notifLogOutcomePartial;

  /// No description provided for @notifLogOutcomeSent.
  ///
  /// In en, this message translates to:
  /// **'Delivered (for checking)'**
  String get notifLogOutcomeSent;

  /// No description provided for @notifLogStatusDeliveredBadge.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get notifLogStatusDeliveredBadge;

  /// No description provided for @notifLogAppAll.
  ///
  /// In en, this message translates to:
  /// **'All apps'**
  String get notifLogAppAll;

  /// No description provided for @notifLogAppCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer app'**
  String get notifLogAppCustomer;

  /// No description provided for @notifLogAppAdmin.
  ///
  /// In en, this message translates to:
  /// **'Staff app'**
  String get notifLogAppAdmin;

  /// No description provided for @notifLogAppOther.
  ///
  /// In en, this message translates to:
  /// **'Other app'**
  String get notifLogAppOther;

  /// No description provided for @notifLogFollowUpOpen.
  ///
  /// In en, this message translates to:
  /// **'Not followed up yet'**
  String get notifLogFollowUpOpen;

  /// No description provided for @notifLogFollowUpDone.
  ///
  /// In en, this message translates to:
  /// **'Followed up'**
  String get notifLogFollowUpDone;

  /// No description provided for @notifLogFollowUpAll.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get notifLogFollowUpAll;

  /// No description provided for @notifLogPeriod14.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get notifLogPeriod14;

  /// No description provided for @notifLogPeriod30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get notifLogPeriod30;

  /// No description provided for @notifLogPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get notifLogPeriodAll;

  /// No description provided for @notifLogEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No alerts match these filters'**
  String get notifLogEmptyFilteredTitle;

  /// No description provided for @notifLogEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Try another outcome, a longer period, or clear the filters.'**
  String get notifLogEmptyFilteredBody;

  /// No description provided for @notifLogEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Every alert has reached its person'**
  String get notifLogEmptyTitle;

  /// No description provided for @notifLogEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When an order update or staff alert cannot be delivered to someone’s phone, it appears here so you can retry it or call them.'**
  String get notifLogEmptyBody;

  /// No description provided for @notifLogOrderLink.
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber}'**
  String notifLogOrderLink(String orderNumber);

  /// No description provided for @notifLogPhonesRefusedSingular.
  ///
  /// In en, this message translates to:
  /// **'{failed} of {total} phone refused it'**
  String notifLogPhonesRefusedSingular(String failed, String total);

  /// No description provided for @notifLogPhonesRefusedPlural.
  ///
  /// In en, this message translates to:
  /// **'{failed} of {total} phones refused it'**
  String notifLogPhonesRefusedPlural(String failed, String total);

  /// No description provided for @notifLogHandledByLine.
  ///
  /// In en, this message translates to:
  /// **'Followed up by {staff} · {when}'**
  String notifLogHandledByLine(String staff, String when);

  /// No description provided for @notifLogHandledLine.
  ///
  /// In en, this message translates to:
  /// **'Followed up · {when}'**
  String notifLogHandledLine(String when);

  /// No description provided for @notifLogRetryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get notifLogRetryButton;

  /// No description provided for @notifLogMarkHandledButton.
  ///
  /// In en, this message translates to:
  /// **'Mark followed up'**
  String get notifLogMarkHandledButton;

  /// No description provided for @notifLogRetryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Send this alert again?'**
  String get notifLogRetryConfirmTitle;

  /// No description provided for @notifLogRetryConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be sent to {who} on the {app} one more time. The result is recorded here.'**
  String notifLogRetryConfirmBody(String title, String who, String app);

  /// No description provided for @notifLogRetryConfirmBodyPartial.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be sent to {who} on the {app} one more time. Phones that already received it may show it twice. The result is recorded here.'**
  String notifLogRetryConfirmBodyPartial(String title, String who, String app);

  /// No description provided for @notifLogRetryConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get notifLogRetryConfirmAction;

  /// No description provided for @notifLogHandledConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark as followed up?'**
  String get notifLogHandledConfirmTitle;

  /// No description provided for @notifLogHandledConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Use this once you have called {who} or sorted it out another way. It leaves the open list and the dashboard count.'**
  String notifLogHandledConfirmBody(String who);

  /// No description provided for @notifLogHandledConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Mark followed up'**
  String get notifLogHandledConfirmAction;

  /// No description provided for @notifLogThisPerson.
  ///
  /// In en, this message translates to:
  /// **'this person'**
  String get notifLogThisPerson;

  /// No description provided for @notifLogRetryDeliveredSnack.
  ///
  /// In en, this message translates to:
  /// **'Delivered to {who}'**
  String notifLogRetryDeliveredSnack(String who);

  /// No description provided for @notifLogRetryStillFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Still not delivered: {reason}'**
  String notifLogRetryStillFailedSnack(String reason);

  /// No description provided for @notifLogMarkedHandledSnack.
  ///
  /// In en, this message translates to:
  /// **'Marked as followed up'**
  String get notifLogMarkedHandledSnack;

  /// No description provided for @notifLogLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more alerts'**
  String get notifLogLoadMore;

  /// No description provided for @notifKindOrderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order placed'**
  String get notifKindOrderPlaced;

  /// No description provided for @notifKindOrderStatus.
  ///
  /// In en, this message translates to:
  /// **'Order update'**
  String get notifKindOrderStatus;

  /// No description provided for @notifKindOrderUpdated.
  ///
  /// In en, this message translates to:
  /// **'Bill changed'**
  String get notifKindOrderUpdated;

  /// No description provided for @notifKindOrderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get notifKindOrderCancelled;

  /// No description provided for @notifKindNewOrder.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get notifKindNewOrder;

  /// No description provided for @notifKindPaymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get notifKindPaymentReceived;

  /// No description provided for @notifKindRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get notifKindRefund;

  /// No description provided for @notifKindRefundNeeded.
  ///
  /// In en, this message translates to:
  /// **'Refund needed'**
  String get notifKindRefundNeeded;

  /// No description provided for @notifKindPriceApproval.
  ///
  /// In en, this message translates to:
  /// **'Price approval'**
  String get notifKindPriceApproval;

  /// No description provided for @notifKindIssueUpdate.
  ///
  /// In en, this message translates to:
  /// **'Customer report'**
  String get notifKindIssueUpdate;

  /// No description provided for @notifKindOrderRescheduled.
  ///
  /// In en, this message translates to:
  /// **'Pickup changed'**
  String get notifKindOrderRescheduled;

  /// No description provided for @notifKindFallback.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get notifKindFallback;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pricing, scheduling, service area and order email rules.'**
  String get settingsSubtitle;

  /// No description provided for @settingsLastUpdatedLine.
  ///
  /// In en, this message translates to:
  /// **'Last updated {when}'**
  String settingsLastUpdatedLine(String when);

  /// No description provided for @settingsReadOnlyBanner.
  ///
  /// In en, this message translates to:
  /// **'Only super admins can change these settings. You can see the current values here.'**
  String get settingsReadOnlyBanner;

  /// No description provided for @settingsSectionApprovalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Price approvals and support'**
  String get settingsSectionApprovalsTitle;

  /// No description provided for @settingsSectionApprovalsDesc.
  ///
  /// In en, this message translates to:
  /// **'Only promise response times the team can staff.'**
  String get settingsSectionApprovalsDesc;

  /// No description provided for @settingsAdjustmentExpiryLabel.
  ///
  /// In en, this message translates to:
  /// **'Price approval expires after (hours)'**
  String get settingsAdjustmentExpiryLabel;

  /// No description provided for @settingsAdjustmentExpiryHelper.
  ///
  /// In en, this message translates to:
  /// **'Default 12 hours. Allowed: 1–168 hours.'**
  String get settingsAdjustmentExpiryHelper;

  /// No description provided for @settingsIssueResponseLabel.
  ///
  /// In en, this message translates to:
  /// **'Public first response target (hours)'**
  String get settingsIssueResponseLabel;

  /// No description provided for @settingsIssueResponseHint.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsIssueResponseHint;

  /// No description provided for @settingsIssueResponseHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty until support staffing is confirmed. Allowed: 1–168 hours.'**
  String get settingsIssueResponseHelper;

  /// No description provided for @settingsSectionPricingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get settingsSectionPricingTitle;

  /// No description provided for @settingsSectionPricingDesc.
  ///
  /// In en, this message translates to:
  /// **'What customers pay on top of their items. Existing orders keep the prices they were booked with.'**
  String get settingsSectionPricingDesc;

  /// No description provided for @settingsMinOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum order (₹)'**
  String get settingsMinOrderLabel;

  /// No description provided for @settingsMinOrderHelper.
  ///
  /// In en, this message translates to:
  /// **'Customers cannot place an order whose items add up to less than this. Use 0 for no minimum.'**
  String get settingsMinOrderHelper;

  /// No description provided for @settingsDeliveryFeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Travel charge (₹)'**
  String get settingsDeliveryFeeLabel;

  /// No description provided for @settingsDeliveryFeeHelper.
  ///
  /// In en, this message translates to:
  /// **'Flat charge added to orders under the free-travel amount. Use 0 to never charge it.'**
  String get settingsDeliveryFeeHelper;

  /// No description provided for @settingsFreeDeliveryLabel.
  ///
  /// In en, this message translates to:
  /// **'Free travel from (₹, before coupons)'**
  String get settingsFreeDeliveryLabel;

  /// No description provided for @settingsFreeDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Never free'**
  String get settingsFreeDeliveryHint;

  /// No description provided for @settingsFreeDeliveryHelper.
  ///
  /// In en, this message translates to:
  /// **'Orders reaching this items total pay no travel charge. Leave empty to always charge it.'**
  String get settingsFreeDeliveryHelper;

  /// No description provided for @settingsSectionSchedulingTitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduling'**
  String get settingsSectionSchedulingTitle;

  /// No description provided for @settingsSectionSchedulingDesc.
  ///
  /// In en, this message translates to:
  /// **'Which pickup and delivery slots customers can choose.'**
  String get settingsSectionSchedulingDesc;

  /// No description provided for @settingsBookingCutoffLabel.
  ///
  /// In en, this message translates to:
  /// **'Booking cutoff (minutes before slot ends)'**
  String get settingsBookingCutoffLabel;

  /// No description provided for @settingsBookingCutoffHelper.
  ///
  /// In en, this message translates to:
  /// **'A pickup slot stays open for booking until this many minutes before it ends.'**
  String get settingsBookingCutoffHelper;

  /// No description provided for @settingsMaxAdvanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Book ahead up to (days)'**
  String get settingsMaxAdvanceLabel;

  /// No description provided for @settingsMaxAdvanceHelper.
  ///
  /// In en, this message translates to:
  /// **'How many days ahead customers can schedule a pickup or delivery.'**
  String get settingsMaxAdvanceHelper;

  /// No description provided for @settingsMinTurnaroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Time between pickup and delivery (hours)'**
  String get settingsMinTurnaroundLabel;

  /// No description provided for @settingsMinTurnaroundHelper.
  ///
  /// In en, this message translates to:
  /// **'The earliest delivery slot starts at least this many hours after the pickup slot starts.'**
  String get settingsMinTurnaroundHelper;

  /// No description provided for @settingsPickupCapacityLabel.
  ///
  /// In en, this message translates to:
  /// **'Pickups per time window'**
  String get settingsPickupCapacityLabel;

  /// No description provided for @settingsPickupCapacityHint.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get settingsPickupCapacityHint;

  /// No description provided for @settingsPickupCapacityHelper.
  ///
  /// In en, this message translates to:
  /// **'How many orders waiting for pickup one window can hold (1–1000). Leave empty for no limit.'**
  String get settingsPickupCapacityHelper;

  /// No description provided for @settingsSectionExpressTitle.
  ///
  /// In en, this message translates to:
  /// **'Express'**
  String get settingsSectionExpressTitle;

  /// No description provided for @settingsSectionExpressDesc.
  ///
  /// In en, this message translates to:
  /// **'Next-day orders for an extra charge on Express-allowed categories.'**
  String get settingsSectionExpressDesc;

  /// No description provided for @settingsExpressEnabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer Express'**
  String get settingsExpressEnabledTitle;

  /// No description provided for @settingsExpressEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shows an Express switch on the schedule step for baskets that allow it.'**
  String get settingsExpressEnabledSubtitle;

  /// No description provided for @settingsExpressTurnaroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Express delivery after (hours)'**
  String get settingsExpressTurnaroundLabel;

  /// No description provided for @settingsExpressTurnaroundHelper.
  ///
  /// In en, this message translates to:
  /// **'Default 24. Allowed: 1–168 hours.'**
  String get settingsExpressTurnaroundHelper;

  /// No description provided for @settingsExpressSurchargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Express charge (% of items)'**
  String get settingsExpressSurchargeLabel;

  /// No description provided for @settingsExpressSurchargeHelper.
  ///
  /// In en, this message translates to:
  /// **'Added as a percent of items subtotal before coupons (0–300%).'**
  String get settingsExpressSurchargeHelper;

  /// No description provided for @settingsExpressMinFeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Smallest Express charge (₹)'**
  String get settingsExpressMinFeeLabel;

  /// No description provided for @settingsExpressMinFeeHelper.
  ///
  /// In en, this message translates to:
  /// **'An Express order never pays less than this as its Express charge.'**
  String get settingsExpressMinFeeHelper;

  /// No description provided for @settingsSectionServiceAreaTitle.
  ///
  /// In en, this message translates to:
  /// **'Service area'**
  String get settingsSectionServiceAreaTitle;

  /// No description provided for @settingsSectionServiceAreaDesc.
  ///
  /// In en, this message translates to:
  /// **'Where customers can book pickups. Test the edge with Check an address below.'**
  String get settingsSectionServiceAreaDesc;

  /// No description provided for @settingsHubLatLabel.
  ///
  /// In en, this message translates to:
  /// **'Hub latitude'**
  String get settingsHubLatLabel;

  /// No description provided for @settingsHubLatHint.
  ///
  /// In en, this message translates to:
  /// **'17.4126'**
  String get settingsHubLatHint;

  /// No description provided for @settingsHubLatHelper.
  ///
  /// In en, this message translates to:
  /// **'Set hub latitude, longitude, and radius together, or leave all three empty.'**
  String get settingsHubLatHelper;

  /// No description provided for @settingsHubLngLabel.
  ///
  /// In en, this message translates to:
  /// **'Hub longitude'**
  String get settingsHubLngLabel;

  /// No description provided for @settingsHubLngHint.
  ///
  /// In en, this message translates to:
  /// **'78.4482'**
  String get settingsHubLngHint;

  /// No description provided for @settingsRadiusKmLabel.
  ///
  /// In en, this message translates to:
  /// **'Serve within (km of hub)'**
  String get settingsRadiusKmLabel;

  /// No description provided for @settingsRadiusKmHint.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get settingsRadiusKmHint;

  /// No description provided for @settingsRadiusKmHelper.
  ///
  /// In en, this message translates to:
  /// **'0.5 to 100 km, with at most one decimal.'**
  String get settingsRadiusKmHelper;

  /// No description provided for @settingsServicePincodesLabel.
  ///
  /// In en, this message translates to:
  /// **'Served PIN codes'**
  String get settingsServicePincodesLabel;

  /// No description provided for @settingsServicePincodesHint.
  ///
  /// In en, this message translates to:
  /// **'Every PIN code'**
  String get settingsServicePincodesHint;

  /// No description provided for @settingsServicePincodesHelper.
  ///
  /// In en, this message translates to:
  /// **'Separate 6-digit PIN codes with commas, or leave empty to allow every PIN code.'**
  String get settingsServicePincodesHelper;

  /// No description provided for @settingsSectionSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Support contact'**
  String get settingsSectionSupportTitle;

  /// No description provided for @settingsSectionSupportDesc.
  ///
  /// In en, this message translates to:
  /// **'How customers reach IronDost for help.'**
  String get settingsSectionSupportDesc;

  /// No description provided for @settingsSupportPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Support phone'**
  String get settingsSupportPhoneLabel;

  /// No description provided for @settingsSupportPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'+91 98765 43210'**
  String get settingsSupportPhoneHint;

  /// No description provided for @settingsSupportEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Support email'**
  String get settingsSupportEmailLabel;

  /// No description provided for @settingsSupportEmailHint.
  ///
  /// In en, this message translates to:
  /// **'help@irondost.in'**
  String get settingsSupportEmailHint;

  /// No description provided for @settingsSectionEmailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order emails'**
  String get settingsSectionEmailsTitle;

  /// No description provided for @settingsSectionEmailsDesc.
  ///
  /// In en, this message translates to:
  /// **'Email the team as soon as a customer places an order.'**
  String get settingsSectionEmailsDesc;

  /// No description provided for @settingsEmailsUnconfiguredWarning.
  ///
  /// In en, this message translates to:
  /// **'Emails won’t send until the Resend key and sender are set on the server.'**
  String get settingsEmailsUnconfiguredWarning;

  /// No description provided for @settingsOrderEmailEnabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Send order emails'**
  String get settingsOrderEmailEnabledTitle;

  /// No description provided for @settingsOrderEmailEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One email per new order, to every address below.'**
  String get settingsOrderEmailEnabledSubtitle;

  /// No description provided for @settingsOrderEmailRecipientsLabel.
  ///
  /// In en, this message translates to:
  /// **'Recipients (one per line)'**
  String get settingsOrderEmailRecipientsLabel;

  /// No description provided for @settingsOrderEmailRecipientsHint.
  ///
  /// In en, this message translates to:
  /// **'orders@irondost.in'**
  String get settingsOrderEmailRecipientsHint;

  /// No description provided for @settingsOrderEmailRecipientsHelper.
  ///
  /// In en, this message translates to:
  /// **'One email address per line, up to 10.'**
  String get settingsOrderEmailRecipientsHelper;

  /// No description provided for @settingsOrderEmailSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Email subject'**
  String get settingsOrderEmailSubjectLabel;

  /// No description provided for @settingsOrderEmailSubjectHelper.
  ///
  /// In en, this message translates to:
  /// **'You can use {tokens}. Up to 120 characters.'**
  String settingsOrderEmailSubjectHelper(String tokens);

  /// No description provided for @settingsErrorMoney.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount in rupees, like 40 or 49.50 (up to ₹1,00,000).'**
  String get settingsErrorMoney;

  /// No description provided for @settingsErrorWholeMin0.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 0 to 10,000.'**
  String get settingsErrorWholeMin0;

  /// No description provided for @settingsErrorWholeMin1.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 1 to 10,000.'**
  String get settingsErrorWholeMin1;

  /// No description provided for @settingsErrorHours1To168.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 168 hours.'**
  String get settingsErrorHours1To168;

  /// No description provided for @settingsErrorOptionalHours1To168.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 168 hours, or leave empty.'**
  String get settingsErrorOptionalHours1To168;

  /// No description provided for @settingsErrorCapacity.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 1000, or leave empty for no limit.'**
  String get settingsErrorCapacity;

  /// No description provided for @settingsErrorPercent0To300.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 300 percent.'**
  String get settingsErrorPercent0To300;

  /// No description provided for @settingsErrorLatitude.
  ///
  /// In en, this message translates to:
  /// **'Enter a latitude from -90 to 90, like 17.4126.'**
  String get settingsErrorLatitude;

  /// No description provided for @settingsErrorLongitude.
  ///
  /// In en, this message translates to:
  /// **'Enter a longitude from -180 to 180, like 78.4482.'**
  String get settingsErrorLongitude;

  /// No description provided for @settingsErrorRadius.
  ///
  /// In en, this message translates to:
  /// **'Enter 0.5 to 100 km, with at most one decimal.'**
  String get settingsErrorRadius;

  /// No description provided for @settingsErrorRadiusGroup.
  ///
  /// In en, this message translates to:
  /// **'Fill in the hub location and radius together, or leave all three empty.'**
  String get settingsErrorRadiusGroup;

  /// No description provided for @settingsErrorPincodes.
  ///
  /// In en, this message translates to:
  /// **'Separate 6-digit PIN codes with commas, like 500033, 500034.'**
  String get settingsErrorPincodes;

  /// No description provided for @settingsErrorSupportPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number under 20 characters, like +91 98765 43210.'**
  String get settingsErrorSupportPhone;

  /// No description provided for @settingsErrorSupportEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get settingsErrorSupportEmail;

  /// No description provided for @settingsErrorEmailTooMany.
  ///
  /// In en, this message translates to:
  /// **'Add up to 10 email addresses.'**
  String get settingsErrorEmailTooMany;

  /// No description provided for @settingsErrorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Every recipient must be a valid email address.'**
  String get settingsErrorEmailInvalid;

  /// No description provided for @settingsErrorEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one address, or turn order emails off.'**
  String get settingsErrorEmailRequired;

  /// No description provided for @settingsErrorEmailSubject.
  ///
  /// In en, this message translates to:
  /// **'Enter a subject of 1 to 120 characters.'**
  String get settingsErrorEmailSubject;

  /// No description provided for @settingsUnsavedHint.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes.'**
  String get settingsUnsavedHint;

  /// No description provided for @settingsSaveChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get settingsSaveChangesButton;

  /// No description provided for @settingsDiscardChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get settingsDiscardChangesButton;

  /// No description provided for @settingsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply business settings changes?'**
  String get settingsConfirmTitle;

  /// No description provided for @settingsConfirmWarning.
  ///
  /// In en, this message translates to:
  /// **'These changes take effect immediately for new customer bookings.'**
  String get settingsConfirmWarning;

  /// No description provided for @settingsConfirmChangeRow.
  ///
  /// In en, this message translates to:
  /// **'{before} → {after}'**
  String settingsConfirmChangeRow(String before, String after);

  /// No description provided for @settingsConfirmAckLabel.
  ///
  /// In en, this message translates to:
  /// **'I checked every change listed above'**
  String get settingsConfirmAckLabel;

  /// No description provided for @settingsConfirmApplyButton.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get settingsConfirmApplyButton;

  /// No description provided for @settingsValueOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsValueOff;

  /// No description provided for @settingsValueNeverFree.
  ///
  /// In en, this message translates to:
  /// **'Never free'**
  String get settingsValueNeverFree;

  /// No description provided for @settingsValueNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get settingsValueNoLimit;

  /// No description provided for @settingsValueEveryPincode.
  ///
  /// In en, this message translates to:
  /// **'Every PIN code'**
  String get settingsValueEveryPincode;

  /// No description provided for @settingsValueNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get settingsValueNotSet;

  /// No description provided for @settingsValueOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsValueOn;

  /// No description provided for @settingsSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSavedSnack;

  /// No description provided for @settingsCheckAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Check an address'**
  String get settingsCheckAddressTitle;

  /// No description provided for @settingsCheckAddressDesc.
  ///
  /// In en, this message translates to:
  /// **'See whether a place is served under the last saved settings. Save any edits above first.'**
  String get settingsCheckAddressDesc;

  /// No description provided for @settingsCheckSavedSummary.
  ///
  /// In en, this message translates to:
  /// **'Saved settings: {radius}, {pins}.'**
  String settingsCheckSavedSummary(String radius, String pins);

  /// No description provided for @settingsCheckRadiusWithin.
  ///
  /// In en, this message translates to:
  /// **'within {km} km of the centre'**
  String settingsCheckRadiusWithin(String km);

  /// No description provided for @settingsCheckNoDistanceLimit.
  ///
  /// In en, this message translates to:
  /// **'no distance limit'**
  String get settingsCheckNoDistanceLimit;

  /// No description provided for @settingsCheckPinsSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} served PIN code'**
  String settingsCheckPinsSingular(String count);

  /// No description provided for @settingsCheckPinsPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} served PIN codes'**
  String settingsCheckPinsPlural(String count);

  /// No description provided for @settingsCheckEveryPin.
  ///
  /// In en, this message translates to:
  /// **'every PIN code'**
  String get settingsCheckEveryPin;

  /// No description provided for @settingsCheckLatLabel.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get settingsCheckLatLabel;

  /// No description provided for @settingsCheckLatHelper.
  ///
  /// In en, this message translates to:
  /// **'You can paste “lat, lng” from Google Maps here.'**
  String get settingsCheckLatHelper;

  /// No description provided for @settingsCheckLngLabel.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get settingsCheckLngLabel;

  /// No description provided for @settingsCheckPinLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit PIN code'**
  String get settingsCheckPinLabel;

  /// No description provided for @settingsCheckButton.
  ///
  /// In en, this message translates to:
  /// **'Check address'**
  String get settingsCheckButton;

  /// No description provided for @settingsCheckFormError.
  ///
  /// In en, this message translates to:
  /// **'Type a map position, a PIN code, or both.'**
  String get settingsCheckFormError;

  /// No description provided for @settingsCheckPinError.
  ///
  /// In en, this message translates to:
  /// **'Enter a 6-digit PIN code.'**
  String get settingsCheckPinError;

  /// No description provided for @settingsCheckVerdictOutsideRadiusTitle.
  ///
  /// In en, this message translates to:
  /// **'Not served: too far'**
  String get settingsCheckVerdictOutsideRadiusTitle;

  /// No description provided for @settingsCheckVerdictOutsidePinTitle.
  ///
  /// In en, this message translates to:
  /// **'Not served: PIN code not on the list'**
  String get settingsCheckVerdictOutsidePinTitle;

  /// No description provided for @settingsCheckVerdictUnverifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to check against'**
  String get settingsCheckVerdictUnverifiedTitle;

  /// No description provided for @settingsCheckVerdictUnverifiedBody.
  ///
  /// In en, this message translates to:
  /// **'No limit applies to what you typed, so it counts as served. A phone order still needs a map pin or a PIN code on the served list.'**
  String get settingsCheckVerdictUnverifiedBody;

  /// No description provided for @settingsCheckVerdictServedTitle.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get settingsCheckVerdictServedTitle;

  /// No description provided for @settingsCheckVerdictServedPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Served by PIN code'**
  String get settingsCheckVerdictServedPinTitle;

  /// No description provided for @settingsCheckVerdictServedPinBody.
  ///
  /// In en, this message translates to:
  /// **'This PIN code is on the served list.'**
  String get settingsCheckVerdictServedPinBody;

  /// No description provided for @settingsCheckVerdictServedPinAddCoords.
  ///
  /// In en, this message translates to:
  /// **'This PIN code is on the served list. Add a map position to check the distance as well.'**
  String get settingsCheckVerdictServedPinAddCoords;

  /// No description provided for @settingsCheckDistanceFromCentre.
  ///
  /// In en, this message translates to:
  /// **'{km} km from the centre'**
  String settingsCheckDistanceFromCentre(String km);

  /// No description provided for @settingsCheckPastLimit.
  ///
  /// In en, this message translates to:
  /// **'{distance}, past the {radius} km limit.'**
  String settingsCheckPastLimit(String distance, String radius);

  /// No description provided for @settingsCheckInsideLimit.
  ///
  /// In en, this message translates to:
  /// **'{distance}, inside the {radius} km limit.'**
  String settingsCheckInsideLimit(String distance, String radius);

  /// No description provided for @settingsCheckPinNotServedBody.
  ///
  /// In en, this message translates to:
  /// **'PIN code {pincode} is not one of the served PIN codes.'**
  String settingsCheckPinNotServedBody(String pincode);

  /// No description provided for @settingsCheckPinNotServedWithDistance.
  ///
  /// In en, this message translates to:
  /// **'PIN code {pincode} is not one of the served PIN codes. The place itself is {distance}.'**
  String settingsCheckPinNotServedWithDistance(String pincode, String distance);

  /// No description provided for @staffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Admins run day-to-day operations. Super admins also manage staff, business settings and app versions.'**
  String get staffSubtitle;

  /// No description provided for @staffSuperAdminOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Only super admins can manage staff'**
  String get staffSuperAdminOnlyTitle;

  /// No description provided for @staffSuperAdminOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'Ask a super admin if someone needs to be added, removed or given a different role.'**
  String get staffSuperAdminOnlyBody;

  /// No description provided for @staffAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add staff member'**
  String get staffAddButton;

  /// No description provided for @staffEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get staffEditButton;

  /// No description provided for @staffEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No staff yet'**
  String get staffEmptyTitle;

  /// No description provided for @staffEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the people who run IronDost day to day.'**
  String get staffEmptyBody;

  /// No description provided for @staffUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get staffUnnamed;

  /// No description provided for @staffYouBadge.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get staffYouBadge;

  /// No description provided for @staffActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get staffActiveBadge;

  /// No description provided for @staffInactiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get staffInactiveBadge;

  /// No description provided for @staffJoinedOn.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String staffJoinedOn(String date);

  /// No description provided for @staffNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Add staff member'**
  String get staffNewTitle;

  /// No description provided for @staffEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String staffEditTitle(String name);

  /// No description provided for @staffNewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'They sign in with a one-time code (OTP) sent to this mobile number.'**
  String get staffNewSubtitle;

  /// No description provided for @staffMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number (+91)'**
  String get staffMobileLabel;

  /// No description provided for @staffMobileHint.
  ///
  /// In en, this message translates to:
  /// **'98765 43210'**
  String get staffMobileHint;

  /// No description provided for @staffMobileError.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number starting with 6, 7, 8 or 9.'**
  String get staffMobileError;

  /// No description provided for @staffNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get staffNameLabel;

  /// No description provided for @staffNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Priya Sharma'**
  String get staffNameHint;

  /// No description provided for @staffNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter their name (at least 2 characters).'**
  String get staffNameError;

  /// No description provided for @staffRoleHeading.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get staffRoleHeading;

  /// No description provided for @staffActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Account active'**
  String get staffActiveTitle;

  /// No description provided for @staffActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Inactive staff cannot sign in to IronDost Admin.'**
  String get staffActiveSubtitle;

  /// No description provided for @staffSelfLockNotice.
  ///
  /// In en, this message translates to:
  /// **'You cannot change your own role or deactivate yourself. Ask another super admin to do it.'**
  String get staffSelfLockNotice;

  /// No description provided for @staffDeactivateWarning.
  ///
  /// In en, this message translates to:
  /// **'Deactivating signs {who} out straight away. They cannot use IronDost Admin until reactivated.'**
  String staffDeactivateWarning(String who);

  /// No description provided for @staffSaveAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add staff member'**
  String get staffSaveAddButton;

  /// No description provided for @staffSaveDeactivateButton.
  ///
  /// In en, this message translates to:
  /// **'Save and deactivate'**
  String get staffSaveDeactivateButton;

  /// No description provided for @staffSaveChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get staffSaveChangesButton;

  /// No description provided for @staffConfirmAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {name} as {role}?'**
  String staffConfirmAddTitle(String name, String role);

  /// No description provided for @staffConfirmAddBody.
  ///
  /// In en, this message translates to:
  /// **'{phone} will be able to sign in to IronDost Admin right away.'**
  String staffConfirmAddBody(String phone);

  /// No description provided for @staffConfirmEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Save changes for {name}?'**
  String staffConfirmEditTitle(String name);

  /// No description provided for @staffConfirmEditBody.
  ///
  /// In en, this message translates to:
  /// **'Role and access updates take effect on their very next request.'**
  String get staffConfirmEditBody;

  /// No description provided for @staffAddedSnack.
  ///
  /// In en, this message translates to:
  /// **'Staff member added'**
  String get staffAddedSnack;

  /// No description provided for @staffUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Staff member updated'**
  String get staffUpdatedSnack;

  /// No description provided for @appVersionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Devices below the minimum version must update before they can use the app. Below the latest, an optional update is offered.'**
  String get appVersionsSubtitle;

  /// No description provided for @appVersionsSuperAdminOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Only super admins can set app versions'**
  String get appVersionsSuperAdminOnlyTitle;

  /// No description provided for @appVersionsSuperAdminOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'This controls when older builds of the apps are prompted or forced to update.'**
  String get appVersionsSuperAdminOnlyBody;

  /// No description provided for @appVersionsAppCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer app'**
  String get appVersionsAppCustomer;

  /// No description provided for @appVersionsAppAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin app'**
  String get appVersionsAppAdmin;

  /// No description provided for @appVersionsPlatformIos.
  ///
  /// In en, this message translates to:
  /// **'iPhone (App Store)'**
  String get appVersionsPlatformIos;

  /// No description provided for @appVersionsPlatformAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android (Google Play)'**
  String get appVersionsPlatformAndroid;

  /// No description provided for @appVersionsNotSetNotice.
  ///
  /// In en, this message translates to:
  /// **'Nothing is set yet, so no one is asked to update.'**
  String get appVersionsNotSetNotice;

  /// No description provided for @appVersionsMinLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum version'**
  String get appVersionsMinLabel;

  /// No description provided for @appVersionsLatestLabel.
  ///
  /// In en, this message translates to:
  /// **'Latest version'**
  String get appVersionsLatestLabel;

  /// No description provided for @appVersionsVersionHint.
  ///
  /// In en, this message translates to:
  /// **'1.0.0'**
  String get appVersionsVersionHint;

  /// No description provided for @appVersionsStoreUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Store link (optional)'**
  String get appVersionsStoreUrlLabel;

  /// No description provided for @appVersionsStoreUrlHintIos.
  ///
  /// In en, this message translates to:
  /// **'https://apps.apple.com/…'**
  String get appVersionsStoreUrlHintIos;

  /// No description provided for @appVersionsStoreUrlHintAndroid.
  ///
  /// In en, this message translates to:
  /// **'https://play.google.com/…'**
  String get appVersionsStoreUrlHintAndroid;

  /// No description provided for @appVersionsMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Update message (optional)'**
  String get appVersionsMessageLabel;

  /// No description provided for @appVersionsMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Shown on the update screen'**
  String get appVersionsMessageHint;

  /// No description provided for @appVersionsErrorSemver.
  ///
  /// In en, this message translates to:
  /// **'Versions must look like 2.0.0 (three numbers).'**
  String get appVersionsErrorSemver;

  /// No description provided for @appVersionsErrorMinAboveLatest.
  ///
  /// In en, this message translates to:
  /// **'Minimum version cannot be higher than the latest version.'**
  String get appVersionsErrorMinAboveLatest;

  /// No description provided for @appVersionsErrorStoreUrl.
  ///
  /// In en, this message translates to:
  /// **'The store link must start with https://'**
  String get appVersionsErrorStoreUrl;

  /// No description provided for @appVersionsErrorMessageTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the message to 300 characters or fewer.'**
  String get appVersionsErrorMessageTooLong;

  /// No description provided for @appVersionsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Update {app} on {platform}?'**
  String appVersionsConfirmTitle(String app, String platform);

  /// No description provided for @appVersionsConfirmWarning.
  ///
  /// In en, this message translates to:
  /// **'Every person on {app} ({platform}) below {minVersion} will be locked out until they install the update from the store.'**
  String appVersionsConfirmWarning(
    String app,
    String platform,
    String minVersion,
  );

  /// No description provided for @appVersionsConfirmSummary.
  ///
  /// In en, this message translates to:
  /// **'Minimum: {minVersion} · Latest: {latestVersion}'**
  String appVersionsConfirmSummary(String minVersion, String latestVersion);

  /// No description provided for @appVersionsConfirmAckLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {minVersion} is already published in the store'**
  String appVersionsConfirmAckLabel(String minVersion);

  /// No description provided for @appVersionsConfirmSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save version rules'**
  String get appVersionsConfirmSaveButton;

  /// No description provided for @appVersionsSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved. Apps read this on their next launch.'**
  String get appVersionsSavedSnack;

  /// No description provided for @auditSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who changed what in IronDost Admin, newest first.'**
  String get auditSubtitle;

  /// No description provided for @auditSuperAdminOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Only super admins can see the audit log'**
  String get auditSuperAdminOnlyTitle;

  /// No description provided for @auditSuperAdminOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'Ask a super admin if you need to know who changed an order, a price or a setting.'**
  String get auditSuperAdminOnlyBody;

  /// No description provided for @auditFiltersButton.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get auditFiltersButton;

  /// No description provided for @auditFiltersActiveCount.
  ///
  /// In en, this message translates to:
  /// **'Filters ({count})'**
  String auditFiltersActiveCount(String count);

  /// No description provided for @auditFilterSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter audit log'**
  String get auditFilterSheetTitle;

  /// No description provided for @auditFilterEntityLabel.
  ///
  /// In en, this message translates to:
  /// **'Record type'**
  String get auditFilterEntityLabel;

  /// No description provided for @auditFilterEntityHint.
  ///
  /// In en, this message translates to:
  /// **'order, issue, user…'**
  String get auditFilterEntityHint;

  /// No description provided for @auditFilterEntityIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Record ID'**
  String get auditFilterEntityIdLabel;

  /// No description provided for @auditFilterEntityIdHint.
  ///
  /// In en, this message translates to:
  /// **'Exact ID'**
  String get auditFilterEntityIdHint;

  /// No description provided for @auditFilterActorIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Staff ID'**
  String get auditFilterActorIdLabel;

  /// No description provided for @auditFilterActorIdHint.
  ///
  /// In en, this message translates to:
  /// **'Exact staff ID'**
  String get auditFilterActorIdHint;

  /// No description provided for @auditFilterActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get auditFilterActionLabel;

  /// No description provided for @auditFilterActionHint.
  ///
  /// In en, this message translates to:
  /// **'order.items_updated…'**
  String get auditFilterActionHint;

  /// No description provided for @auditFilterFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From date (IST)'**
  String get auditFilterFromLabel;

  /// No description provided for @auditFilterToLabel.
  ///
  /// In en, this message translates to:
  /// **'To date (IST)'**
  String get auditFilterToLabel;

  /// No description provided for @auditFilterAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get auditFilterAnyDate;

  /// No description provided for @auditFilterApplyButton.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get auditFilterApplyButton;

  /// No description provided for @auditEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No changes match these filters'**
  String get auditEmptyTitle;

  /// No description provided for @auditEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Clear the filters to see all recorded changes.'**
  String get auditEmptyBody;

  /// No description provided for @auditActorSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get auditActorSystem;

  /// No description provided for @auditDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit entry'**
  String get auditDetailTitle;

  /// No description provided for @auditDetailWhenLabel.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get auditDetailWhenLabel;

  /// No description provided for @auditDetailWhoLabel.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get auditDetailWhoLabel;

  /// No description provided for @auditDetailStaffIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Staff ID'**
  String get auditDetailStaffIdLabel;

  /// No description provided for @auditDetailActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Action code'**
  String get auditDetailActionLabel;

  /// No description provided for @auditDetailRecordLabel.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get auditDetailRecordLabel;

  /// No description provided for @auditDetailRecordIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Record ID'**
  String get auditDetailRecordIdLabel;

  /// No description provided for @auditDetailChangesHeading.
  ///
  /// In en, this message translates to:
  /// **'Recorded payload'**
  String get auditDetailChangesHeading;

  /// No description provided for @auditDetailNoData.
  ///
  /// In en, this message translates to:
  /// **'No additional details'**
  String get auditDetailNoData;

  /// No description provided for @auditOpenOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Open order'**
  String get auditOpenOrderButton;

  /// No description provided for @auditOpenIssueButton.
  ///
  /// In en, this message translates to:
  /// **'Open issue'**
  String get auditOpenIssueButton;

  /// No description provided for @auditLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more entries'**
  String get auditLoadMore;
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
