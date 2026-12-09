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
  /// **'This screen is on its way. Use the web admin for now.'**
  String get ordersEmptyBody;

  /// No description provided for @newOrderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Walk-in and phone orders'**
  String get newOrderEmptyTitle;

  /// No description provided for @newOrderEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This screen is on its way. Use the web admin for now.'**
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

  /// No description provided for @orderNextUpdateSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming in the next update'**
  String get orderNextUpdateSheetTitle;

  /// No description provided for @orderPickupNextUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Pickup with photos comes in the next update'**
  String get orderPickupNextUpdateBody;

  /// No description provided for @orderDeliveryNextUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Delivery with code and proof photo comes in the next update'**
  String get orderDeliveryNextUpdateBody;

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
