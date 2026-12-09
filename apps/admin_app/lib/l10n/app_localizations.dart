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
