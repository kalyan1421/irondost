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
