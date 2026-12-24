import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_te.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('te'),
  ];

  /// Title of the Account tab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get accountTitle;

  /// Under the name on the Account tab when there is no phone and no email.
  ///
  /// In en, this message translates to:
  /// **'No mobile number yet'**
  String get accountNoMobile;

  /// Tooltip of the pencil button on the Account tab.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get accountEditProfile;

  /// No description provided for @accountSavedAddresses.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get accountSavedAddresses;

  /// No description provided for @accountNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get accountNotifications;

  /// Unread notifications count beside the Notifications row.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String accountUnreadNew(int count);

  /// No description provided for @accountNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get accountNotificationSettings;

  /// No description provided for @accountOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers and codes'**
  String get accountOffers;

  /// No description provided for @accountInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get accountInvite;

  /// Referral reward beside the Invite friends row.
  ///
  /// In en, this message translates to:
  /// **'Give ₹50, get ₹50'**
  String get accountInviteValue;

  /// Account row: problems the customer reported about orders.
  ///
  /// In en, this message translates to:
  /// **'Your reports'**
  String get accountReports;

  /// No description provided for @accountHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get accountHelp;

  /// Account row and the confirm button in the log-out sheet.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get accountLogOut;

  /// Account row that opens the delete-account sheet.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDeleteAccount;

  /// No description provided for @accountLogOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out of IronDost?'**
  String get accountLogOutTitle;

  /// No description provided for @accountLogOutBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again to see your orders, and this phone stops getting order updates.'**
  String get accountLogOutBody;

  /// No description provided for @accountStaySignedIn.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get accountStaySignedIn;

  /// Banner for social sign-ins with no phone number.
  ///
  /// In en, this message translates to:
  /// **'Add mobile number'**
  String get accountAddPhoneTitle;

  /// No description provided for @accountAddPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'We call this number if needed.'**
  String get accountAddPhoneBody;

  /// Screen-reader label of the add-mobile banner: its title and line together.
  ///
  /// In en, this message translates to:
  /// **'Add mobile number. We call this number if needed.'**
  String get accountAddPhoneSemantics;

  /// No description provided for @deleteAccountOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Your account has not been deleted. Check your connection and try again.'**
  String get deleteAccountOffline;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. It\'s still active. Please try again.'**
  String get deleteAccountFailed;

  /// Delete-account sheet title when orders are still in progress.
  ///
  /// In en, this message translates to:
  /// **'Finish your orders first'**
  String get deleteAccountBlockedTitle;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// count = orders still in progress.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have 1 order in progress. You can delete your account once it\'s delivered or cancelled.} other{You have {count} orders in progress. You can delete your account once they\'re delivered or cancelled.}}'**
  String deleteAccountBlockedBody(int count);

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This removes your name, phone number and addresses. Past orders stay in our records without your details.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountEverywhere.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be signed out on every device. This can\'t be undone.'**
  String get deleteAccountEverywhere;

  /// No description provided for @deleteAccountViewOrders.
  ///
  /// In en, this message translates to:
  /// **'View orders'**
  String get deleteAccountViewOrders;

  /// Red confirm button in the delete-account sheet.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get deleteAccountKeep;

  /// Account menu row; the policy itself stays in English.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get legalContentTerms;

  /// Account menu row; the policy itself stays in English.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get legalContentPrivacy;

  /// Account menu row; the policy itself stays in English.
  ///
  /// In en, this message translates to:
  /// **'Cancellation & refunds'**
  String get legalContentCancellation;

  /// Error under the name field.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get editProfileNameError;

  /// No description provided for @editProfileEmailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email, like you@example.com.'**
  String get editProfileEmailError;

  /// No description provided for @editProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get editProfileSaved;

  /// Used on the sign-in and profile screens when there is no connection.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get accountOffline;

  /// No description provided for @editProfileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that. Try again.'**
  String get editProfileSaveFailed;

  /// No description provided for @editProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfileTitle;

  /// No description provided for @editProfileFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get editProfileFullName;

  /// No description provided for @editProfileEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get editProfileEmailLabel;

  /// No description provided for @editProfileEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'For receipts.'**
  String get editProfileEmailHelp;

  /// No description provided for @editProfileSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get editProfileSaveChanges;

  /// No description provided for @editProfileMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get editProfileMobileNumber;

  /// No description provided for @editProfileNoPhone.
  ///
  /// In en, this message translates to:
  /// **'Not added yet. We call this number at pickup, so it is needed before you book.'**
  String get editProfileNoPhone;

  /// No description provided for @editProfilePartnerCalls.
  ///
  /// In en, this message translates to:
  /// **'We call this number if needed.'**
  String get editProfilePartnerCalls;

  /// No description provided for @editProfileAddMobile.
  ///
  /// In en, this message translates to:
  /// **'Add mobile number'**
  String get editProfileAddMobile;

  /// No description provided for @editProfileChangeMobile.
  ///
  /// In en, this message translates to:
  /// **'Change mobile number'**
  String get editProfileChangeMobile;

  /// Screen-reader label of the locked phone field. phone = the number as shown.
  ///
  /// In en, this message translates to:
  /// **'Mobile number, {phone}, cannot be changed'**
  String editProfileLockedSemantics(String phone);

  /// No description provided for @editProfileLockedHelp.
  ///
  /// In en, this message translates to:
  /// **'Your number signs you in. Contact support to change it.'**
  String get editProfileLockedHelp;

  /// No description provided for @editProfileContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get editProfileContactSupport;

  /// No description provided for @helpFaqReturnQ.
  ///
  /// In en, this message translates to:
  /// **'When will my clothes come back?'**
  String get helpFaqReturnQ;

  /// hours = minimum turnaround in hours (e.g. 20).
  ///
  /// In en, this message translates to:
  /// **'You choose an available delivery window at checkout. Delivery slots allow at least {hours} hours after pickup.'**
  String helpFaqReturnA(int hours);

  /// note: the per-service turnaround note, e.g. "Ironing takes about 20 hours, laundry 48 hours. Delivery times start after the slowest service in your basket."
  ///
  /// In en, this message translates to:
  /// **'It depends on the service. {note} You pick the delivery window at checkout.'**
  String helpFaqReturnByService(String note);

  /// No description provided for @helpFaqChangeQ.
  ///
  /// In en, this message translates to:
  /// **'Can I change or cancel a pickup?'**
  String get helpFaqChangeQ;

  /// Names the order screen's 'Change pickup time' and 'Cancel order' buttons; keep them matching those buttons.
  ///
  /// In en, this message translates to:
  /// **'You can change the time or cancel in the app until your clothes are picked up: open the order and tap Change pickup time (up to two times) or Cancel order. After pickup, call us.'**
  String get helpFaqChangeA;

  /// No description provided for @helpFaqDamageQ.
  ///
  /// In en, this message translates to:
  /// **'What if an item is damaged or missing?'**
  String get helpFaqDamageQ;

  /// No description provided for @helpFaqDamageA.
  ///
  /// In en, this message translates to:
  /// **'Tell us within 48 hours of delivery. Call or email with your order number and we\'ll look into it and offer a repair, a replacement or a refund.'**
  String get helpFaqDamageA;

  /// No description provided for @helpFaqRefundQ.
  ///
  /// In en, this message translates to:
  /// **'How do refunds work?'**
  String get helpFaqRefundQ;

  /// No description provided for @helpFaqRefundA.
  ///
  /// In en, this message translates to:
  /// **'Contact support after cancellation or to report a service issue. Approved refunds go back to your original payment method, usually within 7–14 business days.'**
  String get helpFaqRefundA;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get helpTitle;

  /// Section heading above WhatsApp / call / email.
  ///
  /// In en, this message translates to:
  /// **'Talk to us'**
  String get helpTalkToUs;

  /// No description provided for @helpWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Chat on WhatsApp'**
  String get helpWhatsapp;

  /// No description provided for @helpWhatsappDetail.
  ///
  /// In en, this message translates to:
  /// **'Usually the quickest reply'**
  String get helpWhatsappDetail;

  /// No description provided for @helpCallUs.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get helpCallUs;

  /// No description provided for @helpEmailUs.
  ///
  /// In en, this message translates to:
  /// **'Email us'**
  String get helpEmailUs;

  /// No description provided for @helpCommonQuestions.
  ///
  /// In en, this message translates to:
  /// **'Common questions'**
  String get helpCommonQuestions;

  /// No description provided for @helpHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get helpHowItWorks;

  /// Help row that opens the cancellation policy (which stays English).
  ///
  /// In en, this message translates to:
  /// **'Cancellation and refunds'**
  String get helpCancellation;

  /// Address label chip. The saved label value stays English; only the chip text changes.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get addressFormHome;

  /// Address label chip.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get addressFormWork;

  /// Address label chip; choosing it shows a field to name the address.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get addressFormOther;

  /// No description provided for @addressFormHouseError.
  ///
  /// In en, this message translates to:
  /// **'Enter your flat or house number.'**
  String get addressFormHouseError;

  /// No description provided for @addressFormStreetError.
  ///
  /// In en, this message translates to:
  /// **'Enter your street or road.'**
  String get addressFormStreetError;

  /// No description provided for @addressFormCityError.
  ///
  /// In en, this message translates to:
  /// **'Enter your city.'**
  String get addressFormCityError;

  /// No description provided for @addressFormStateError.
  ///
  /// In en, this message translates to:
  /// **'Enter your state.'**
  String get addressFormStateError;

  /// No description provided for @addressFormPincodeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a 6-digit PIN code.'**
  String get addressFormPincodeError;

  /// No description provided for @addressFormLabelError.
  ///
  /// In en, this message translates to:
  /// **'Give this address a name, like Parents.'**
  String get addressFormLabelError;

  /// place = the area or city name of the address.
  ///
  /// In en, this message translates to:
  /// **'Address saved. We\'ll get in touch when we start picking up from {place}.'**
  String addressFormSavedTellMe(String place);

  /// problem = a full sentence saying why the 'tell me' request failed. 'Home' is the Home tab.
  ///
  /// In en, this message translates to:
  /// **'Address saved. {problem} You can ask again from Home.'**
  String addressFormSavedTellMeFailed(String problem);

  /// No description provided for @addressFormSaveRejected.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that address. Check the details and try again.'**
  String get addressFormSaveRejected;

  /// No description provided for @addressFormSomethingWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get addressFormSomethingWrong;

  /// No description provided for @addressFormDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this address?'**
  String get addressFormDeleteTitle;

  /// No description provided for @addressFormDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Past orders keep it. You can add it again any time.'**
  String get addressFormDeleteBody;

  /// No description provided for @addressFormDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete address'**
  String get addressFormDelete;

  /// No description provided for @addressFormKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep address'**
  String get addressFormKeep;

  /// No description provided for @addressFormDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete that address. Try again.'**
  String get addressFormDeleteFailed;

  /// No description provided for @addressFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get addressFormEditTitle;

  /// No description provided for @addressFormDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Address details'**
  String get addressFormDetailsTitle;

  /// Stands in for a place name when none is known: "We're not in this area yet".
  ///
  /// In en, this message translates to:
  /// **'this area'**
  String get addressFormThisArea;

  /// No description provided for @addressFormHouseNo.
  ///
  /// In en, this message translates to:
  /// **'Flat or house number'**
  String get addressFormHouseNo;

  /// No description provided for @addressFormBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building or apartment (optional)'**
  String get addressFormBuilding;

  /// No description provided for @addressFormLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark (optional)'**
  String get addressFormLandmark;

  /// No description provided for @addressFormLandmarkHelp.
  ///
  /// In en, this message translates to:
  /// **'Helps us find you faster.'**
  String get addressFormLandmarkHelp;

  /// No description provided for @addressFormIncomplete.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read the full address. Fill in what\'s missing.'**
  String get addressFormIncomplete;

  /// No description provided for @addressFormStreet.
  ///
  /// In en, this message translates to:
  /// **'Street or road'**
  String get addressFormStreet;

  /// No description provided for @addressFormCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get addressFormCity;

  /// No description provided for @addressFormState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get addressFormState;

  /// No description provided for @addressFormPincode.
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get addressFormPincode;

  /// Heading above the Home / Work / Other chips.
  ///
  /// In en, this message translates to:
  /// **'Save as'**
  String get addressFormSaveAs;

  /// No description provided for @addressFormNameThis.
  ///
  /// In en, this message translates to:
  /// **'Name this address'**
  String get addressFormNameThis;

  /// No description provided for @addressFormNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Parents'**
  String get addressFormNameHint;

  /// No description provided for @addressFormDefault.
  ///
  /// In en, this message translates to:
  /// **'Use as my default address'**
  String get addressFormDefault;

  /// No description provided for @addressFormDefaultLocked.
  ///
  /// In en, this message translates to:
  /// **'This is your default pickup address. Choose another default from a different address.'**
  String get addressFormDefaultLocked;

  /// No description provided for @addressFormSaveAddress.
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get addressFormSaveAddress;

  /// No description provided for @addressFormPickupLocation.
  ///
  /// In en, this message translates to:
  /// **'Pickup location'**
  String get addressFormPickupLocation;

  /// Button that goes back to the map to move the pin.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get addressFormChange;

  /// place = area/city name; consent = a full sentence about notifying the customer.
  ///
  /// In en, this message translates to:
  /// **'We\'re not in {place} yet. {consent}'**
  String addressFormNotHereYet(String place, String consent);

  /// No description provided for @addressesTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get addressesTitle;

  /// No description provided for @addressesOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection.'**
  String get addressesOffline;

  /// No description provided for @addressesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your addresses.'**
  String get addressesLoadFailed;

  /// No description provided for @addressesAddNew.
  ///
  /// In en, this message translates to:
  /// **'Add new address'**
  String get addressesAddNew;

  /// Title of the sheet on Home that picks which saved address to book from.
  ///
  /// In en, this message translates to:
  /// **'Pick up from'**
  String get addressesPickUpFrom;

  /// No description provided for @mapPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Pickup address'**
  String get mapPinTitle;

  /// No description provided for @mapPinUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get mapPinUseLocation;

  /// Screen-reader label of the search box on the map.
  ///
  /// In en, this message translates to:
  /// **'Search for a place'**
  String get mapPinSearchPlace;

  /// No description provided for @mapPinSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search area, street or building'**
  String get mapPinSearchHint;

  /// No description provided for @mapPinFinding.
  ///
  /// In en, this message translates to:
  /// **'Finding you…'**
  String get mapPinFinding;

  /// No description provided for @mapPinWhere.
  ///
  /// In en, this message translates to:
  /// **'Where should we pick up?'**
  String get mapPinWhere;

  /// No description provided for @mapPinServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location services are off on this phone.'**
  String get mapPinServiceOff;

  /// No description provided for @mapPinBlocked.
  ///
  /// In en, this message translates to:
  /// **'Location is blocked for IronDost in Settings.'**
  String get mapPinBlocked;

  /// No description provided for @mapPinLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off, so search for your address instead.'**
  String get mapPinLocationOff;

  /// The customer said no to sharing their location this time. Followed by a Try again button.
  ///
  /// In en, this message translates to:
  /// **'IronDost can\'t see where you are.'**
  String get mapPinDenied;

  /// Location is allowed but the phone gave no position in time. Followed by a Try again button.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find where you are.'**
  String get mapPinNotFound;

  /// Button that opens the phone's location settings.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get mapPinTurnOn;

  /// No description provided for @mapPinIntro.
  ///
  /// In en, this message translates to:
  /// **'Search for your address or use your current location.'**
  String get mapPinIntro;

  /// Under 'Where should we pick up?' while no place is chosen yet, with the map showing.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin sits on your building, or search for your address.'**
  String get mapPinIntroMap;

  /// No description provided for @mapPinSearchAddress.
  ///
  /// In en, this message translates to:
  /// **'Search address'**
  String get mapPinSearchAddress;

  /// place = area/city name, or 'this area'.
  ///
  /// In en, this message translates to:
  /// **'We\'re not in {place} yet'**
  String mapPinNotHereTitle(String place);

  /// No description provided for @mapPinNotHereBody.
  ///
  /// In en, this message translates to:
  /// **'We can\'t pick up from here yet. Choose another location to book a pickup. You can still save this address for later.'**
  String get mapPinNotHereBody;

  /// No description provided for @mapPinChangeLocation.
  ///
  /// In en, this message translates to:
  /// **'Change location'**
  String get mapPinChangeLocation;

  /// Asks IronDost to notify the customer when the service reaches this area.
  ///
  /// In en, this message translates to:
  /// **'Tell me when you\'re here'**
  String get mapPinTellMe;

  /// No description provided for @mapPinSaveForLater.
  ///
  /// In en, this message translates to:
  /// **'Save for later'**
  String get mapPinSaveForLater;

  /// No description provided for @mapPinMoveMap.
  ///
  /// In en, this message translates to:
  /// **'Move the map so the pin sits on your building.'**
  String get mapPinMoveMap;

  /// No description provided for @mapPinSearchAgain.
  ///
  /// In en, this message translates to:
  /// **'Not the right place? Search again to change it.'**
  String get mapPinSearchAgain;

  /// No description provided for @mapPinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm location'**
  String get mapPinConfirm;

  /// Tooltip of the x button in the search box.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get placeSearchClear;

  /// No description provided for @placeSearchIdle.
  ///
  /// In en, this message translates to:
  /// **'Type at least 3 letters of your area, street or building.'**
  String get placeSearchIdle;

  /// No description provided for @placeSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t search. Check your connection and try again.'**
  String get placeSearchFailed;

  /// No description provided for @placeSearchNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches. Try the nearest street or landmark, then move the pin.'**
  String get placeSearchNoMatches;

  /// Button when a search finds nothing: goes back to the map to place the pin by hand.
  ///
  /// In en, this message translates to:
  /// **'Choose on the map'**
  String get placeSearchUseMap;

  /// Title of a picked map spot when no street or area name is known.
  ///
  /// In en, this message translates to:
  /// **'Selected location'**
  String get placeSelectedLocation;

  /// No description provided for @welcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Dry cleaning and Wash & Fold, at your door.'**
  String get welcomeHeadline;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Sarees, suits and blankets dry cleaned. Everyday clothes washed and folded. Ironing too. Picked up and delivered.'**
  String get welcomeBody;

  /// No description provided for @welcomeCareTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your pickup and delivery times.'**
  String get welcomeCareTitle;

  /// No description provided for @welcomeCareBody.
  ///
  /// In en, this message translates to:
  /// **'Pay online, or after delivery in cash or UPI.'**
  String get welcomeCareBody;

  /// No description provided for @welcomeGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeGetStarted;

  /// No description provided for @welcomeSeePrices.
  ///
  /// In en, this message translates to:
  /// **'See prices without signing in'**
  String get welcomeSeePrices;

  /// No description provided for @googleSignInUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in isn\'t available in this version yet. Use your mobile number instead.'**
  String get googleSignInUnavailable;

  /// No description provided for @googleSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t sign you in with Google. Try again, or use your mobile number.'**
  String get googleSignInFailed;

  /// No description provided for @googleSignInContinue.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get googleSignInContinue;

  /// Small divider between signing in with a mobile number and with Google.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get googleSignInOr;

  /// No description provided for @phoneScreenInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number.'**
  String get phoneScreenInvalid;

  /// No description provided for @phoneScreenSendFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send a code. Try again in a minute.'**
  String get phoneScreenSendFailed;

  /// No description provided for @phoneScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number'**
  String get phoneScreenTitle;

  /// No description provided for @phoneScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a 6-digit code to verify it.'**
  String get phoneScreenSubtitle;

  /// No description provided for @phoneScreenFromBasketSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to book your pickup. Your basket is saved.'**
  String get phoneScreenFromBasketSubtitle;

  /// No description provided for @phoneScreenHelp.
  ///
  /// In en, this message translates to:
  /// **'We call this number if needed.'**
  String get phoneScreenHelp;

  /// No description provided for @phoneScreenSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get phoneScreenSendCode;

  /// No description provided for @otpScreenStaff.
  ///
  /// In en, this message translates to:
  /// **'This number belongs to an IronDost staff account. Sign in with another number.'**
  String get otpScreenStaff;

  /// No description provided for @otpScreenLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Too many tries'**
  String get otpScreenLockedTitle;

  /// phone = the number with +91.
  ///
  /// In en, this message translates to:
  /// **'To keep your account safe, we\'ve paused codes for {phone}. You can ask for a new one in a little while.'**
  String otpScreenLockedBody(String phone);

  /// No description provided for @otpScreenDifferentNumber.
  ///
  /// In en, this message translates to:
  /// **'Use a different number'**
  String get otpScreenDifferentNumber;

  /// No description provided for @otpScreenIncorrect.
  ///
  /// In en, this message translates to:
  /// **'That code is incorrect. Check the SMS and try again.'**
  String get otpScreenIncorrect;

  /// Names the 'Resend code' button (otpScreenResend).
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Tap Resend code for a new one.'**
  String get otpScreenExpired;

  /// No description provided for @otpScreenCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check the code. Try again.'**
  String get otpScreenCheckFailed;

  /// No description provided for @otpScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpScreenTitle;

  /// phone = the number with +91. A 'Change' button follows.
  ///
  /// In en, this message translates to:
  /// **'Sent by SMS to {phone}.'**
  String otpScreenSentTo(String phone);

  /// Button after 'Sent by SMS to …' that goes back to change the number.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get otpScreenChange;

  /// No description provided for @otpScreenCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get otpScreenCodeLabel;

  /// No description provided for @otpScreenResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpScreenResend;

  /// time = countdown like 0:42.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String otpScreenResendIn(String time);

  /// No description provided for @otpScreenHintIos.
  ///
  /// In en, this message translates to:
  /// **'When the SMS arrives, tap the code above your keyboard.'**
  String get otpScreenHintIos;

  /// No description provided for @otpScreenHintAndroid.
  ///
  /// In en, this message translates to:
  /// **'We fill the code in for you when the SMS arrives.'**
  String get otpScreenHintAndroid;

  /// No description provided for @otpScreenVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get otpScreenVerify;

  /// No description provided for @addPhoneSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your number. Try again.'**
  String get addPhoneSaveFailed;

  /// No description provided for @addPhoneChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your mobile number'**
  String get addPhoneChangeTitle;

  /// No description provided for @addPhoneAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your mobile number'**
  String get addPhoneAddTitle;

  /// No description provided for @addPhoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We call this number if needed.'**
  String get addPhoneSubtitle;

  /// No description provided for @addPhoneSave.
  ///
  /// In en, this message translates to:
  /// **'Save number'**
  String get addPhoneSave;

  /// No description provided for @nameScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get nameScreenTitle;

  /// No description provided for @nameScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We use your name at pickup.'**
  String get nameScreenSubtitle;

  /// No description provided for @nameScreenEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'For receipts. We never send marketing without asking.'**
  String get nameScreenEmailHelp;

  /// No description provided for @nameScreenDifferentAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get nameScreenDifferentAccount;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load notifications'**
  String get notificationsLoadFailed;

  /// No description provided for @notificationsTryLater.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get notificationsTryLater;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Updates on your orders and payments will appear here.'**
  String get notificationsEmptyBody;

  /// Inbox section heading after 'Today'.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get notificationsEarlier;

  /// No description provided for @notificationsLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more. Try again'**
  String get notificationsLoadMoreFailed;

  /// Screen-reader label of an inbox row. state = 'unread' or 'read'; title/body come from the server; time is e.g. '2h ago'.
  ///
  /// In en, this message translates to:
  /// **'{state, select, unread{Unread. } other{}}{title}. {body}. {time}'**
  String notificationsRowSemantics(
    String state,
    String title,
    String body,
    String time,
  );

  /// No description provided for @notificationsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading notifications'**
  String get notificationsLoading;

  /// No description provided for @notificationSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationSettingsTitle;

  /// No description provided for @notificationSettingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your settings'**
  String get notificationSettingsLoadFailed;

  /// No description provided for @notificationSettingsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your settings'**
  String get notificationSettingsLoading;

  /// No description provided for @notificationSettingsOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers and news'**
  String get notificationSettingsOffers;

  /// No description provided for @notificationSettingsOffersDetail.
  ///
  /// In en, this message translates to:
  /// **'Discounts and new services.'**
  String get notificationSettingsOffersDetail;

  /// No description provided for @notificationSettingsOrders.
  ///
  /// In en, this message translates to:
  /// **'Order updates (always on)'**
  String get notificationSettingsOrders;

  /// No description provided for @notificationSettingsOrdersDetail.
  ///
  /// In en, this message translates to:
  /// **'Pickup, delivery, payments and your reports. Needed to run your orders.'**
  String get notificationSettingsOrdersDetail;

  /// Screen-reader label of the lock icon on the order-updates row.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get notificationSettingsAlwaysOn;

  /// No description provided for @notificationSettingsStopAll.
  ///
  /// In en, this message translates to:
  /// **'To stop all notifications, turn them off for IronDost in your phone\'s settings.'**
  String get notificationSettingsStopAll;

  /// Why a promo code did not apply.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that code. Check the spelling.'**
  String get quotePromoNotFound;

  /// No description provided for @quotePromoExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired.'**
  String get quotePromoExpired;

  /// No description provided for @quotePromoLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already used this code.'**
  String get quotePromoLimitReached;

  /// No description provided for @quotePromoBelowMin.
  ///
  /// In en, this message translates to:
  /// **'Your basket is below the minimum for this code.'**
  String get quotePromoBelowMin;

  /// amount: rupees still missing, e.g. ₹40.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more to use this code.'**
  String quotePromoAddMore(String amount);

  /// No description provided for @quotePromoUnusable.
  ///
  /// In en, this message translates to:
  /// **'This code can\'t be used right now.'**
  String get quotePromoUnusable;

  /// Screen-reader label while the first price loads.
  ///
  /// In en, this message translates to:
  /// **'Working out the bill'**
  String get quoteBillWorkingOut;

  /// Screen-reader label of the bill card.
  ///
  /// In en, this message translates to:
  /// **'Bill, to pay {amount}'**
  String quoteBillSemantics(String amount);

  /// Bill line: items and the number of pieces.
  ///
  /// In en, this message translates to:
  /// **'Items ({count})'**
  String quoteBillItemsCount(int count);

  /// Bill line when the basket has pairs, sets or kg.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get quoteBillItems;

  /// Bill line for the referral discount.
  ///
  /// In en, this message translates to:
  /// **'Friend\'s code applied'**
  String get quoteBillFriendCodeApplied;

  /// No description provided for @quoteBillDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get quoteBillDiscount;

  /// Bill line: the pickup and delivery fee.
  ///
  /// In en, this message translates to:
  /// **'Travel charge'**
  String get quoteBillTravelCharge;

  /// Bill total line.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get quoteBillToPay;

  /// Under the bill when the friend's code did not apply yet.
  ///
  /// In en, this message translates to:
  /// **'Your friend\'s code takes ₹50 off when your first order is ₹200 or more.'**
  String get quoteBillReferralNote;

  /// No description provided for @promoSheetEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter a code.'**
  String get promoSheetEnterCode;

  /// No description provided for @promoSheetOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get promoSheetOffline;

  /// No description provided for @promoSheetCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check the code. Please try again.'**
  String get promoSheetCheckFailed;

  /// Title of the promo code sheet.
  ///
  /// In en, this message translates to:
  /// **'Apply a code'**
  String get promoSheetTitle;

  /// No description provided for @promoSheetFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoSheetFieldLabel;

  /// Short button that applies a promo code.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get promoSheetApply;

  /// code: the promo code applied, e.g. WELCOME50.
  ///
  /// In en, this message translates to:
  /// **'Remove {code}'**
  String promoSheetRemove(String code);

  /// Header over the list of running offers.
  ///
  /// In en, this message translates to:
  /// **'Available for you'**
  String get promoSheetAvailable;

  /// No description provided for @promoSheetAddMore.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more to use this'**
  String promoSheetAddMore(String amount);

  /// No description provided for @basketScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Basket'**
  String get basketScreenTitle;

  /// No description provided for @basketScreenFinalAmountNote.
  ///
  /// In en, this message translates to:
  /// **'If our workshop finds a different number of pieces, you approve the new total first.'**
  String get basketScreenFinalAmountNote;

  /// No description provided for @basketScreenFreeTravelHint.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more of clothes and travel is free.'**
  String basketScreenFreeTravelHint(String amount);

  /// No description provided for @basketScreenAddMoreItems.
  ///
  /// In en, this message translates to:
  /// **'Add more items'**
  String get basketScreenAddMoreItems;

  /// Snackbar after the last piece of an item is removed. name: item name from the price list.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String basketScreenRemoved(String name);

  /// Snackbar action that puts the item back.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get basketScreenUndo;

  /// No description provided for @basketScreenApplyPromo.
  ///
  /// In en, this message translates to:
  /// **'Apply a promo code'**
  String get basketScreenApplyPromo;

  /// Button that opens the promo code sheet again.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get basketScreenChange;

  /// code is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'{code} applied. You save {amount}.'**
  String basketScreenPromoApplied(String code, String amount);

  /// code is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'{code} · checking…'**
  String basketScreenPromoChecking(String code);

  /// amount is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more to book. The minimum order is {minimum}.'**
  String basketScreenMinOrder(String amount, String minimum);

  /// No description provided for @basketScreenQuoteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t work out the total. Check your connection.'**
  String get basketScreenQuoteFailed;

  /// Footer button while under the minimum order.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more'**
  String basketScreenAddMore(String amount);

  /// No description provided for @basketScreenChoosePickupTime.
  ///
  /// In en, this message translates to:
  /// **'Choose pickup time'**
  String get basketScreenChoosePickupTime;

  /// Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Total not known yet'**
  String get basketScreenTotalUnknown;

  /// Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Total {amount}'**
  String basketScreenTotalSemantics(String amount);

  /// No description provided for @basketScreenTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get basketScreenTotal;

  /// No description provided for @basketScreenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your basket is empty'**
  String get basketScreenEmptyTitle;

  /// No description provided for @basketScreenEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the clothes you want ironed, washed or dry-cleaned. A rough count is fine.'**
  String get basketScreenEmptyBody;

  /// No description provided for @basketScreenChooseItems.
  ///
  /// In en, this message translates to:
  /// **'Choose items'**
  String get basketScreenChooseItems;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Stain on a garment'**
  String get careNoteStainOnGarment;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Delicate fabric'**
  String get careNoteDelicateFabric;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Embroidery or beadwork'**
  String get careNoteEmbroidery;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Colour may run'**
  String get careNoteColourMayRun;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Colours may run'**
  String get careNoteColoursMayRun;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Wash separately'**
  String get careNoteWashSeparately;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Wash whites separately'**
  String get careNoteWashWhitesSeparately;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'No fabric softener'**
  String get careNoteNoSoftener;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Gentle wash'**
  String get careNoteGentleWash;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Heavily soiled'**
  String get careNoteHeavilySoiled;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Starch'**
  String get careNoteStarch;

  /// Care note prompt chip. Tapping it adds the English phrase to the note, for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Fold, do not hang'**
  String get careNoteFoldNoHang;

  /// No description provided for @careNotePhotosOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open your photos. You can still book without a photo.'**
  String get careNotePhotosOpenFailed;

  /// No description provided for @careNotePhotoTooBig.
  ///
  /// In en, this message translates to:
  /// **'That photo is bigger than 8 MB. Choose a smaller one.'**
  String get careNotePhotoTooBig;

  /// No description provided for @careNotePhotoRejected.
  ///
  /// In en, this message translates to:
  /// **'That photo could not be added. Choose another, or book without one.'**
  String get careNotePhotoRejected;

  /// No description provided for @careNoteUploadOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Your photo is kept here. Reconnect, then try the upload again.'**
  String get careNoteUploadOffline;

  /// No description provided for @careNoteUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo did not upload. Try again, or remove it.'**
  String get careNoteUploadFailed;

  /// No description provided for @careNotePhotosRefused.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t use your photos, so they were taken off. Add them again if you still want them with this order.'**
  String get careNotePhotosRefused;

  /// No description provided for @careNoteSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Anything we should know about your clothes?'**
  String get careNoteSectionTitle;

  /// No description provided for @careNoteSectionIntro.
  ///
  /// In en, this message translates to:
  /// **'This is for the team who clean them. The pickup note below is for whoever picks them up.'**
  String get careNoteSectionIntro;

  /// Screen-reader label of a prompt chip.
  ///
  /// In en, this message translates to:
  /// **'Add \"{phrase}\" to the care note'**
  String careNoteSectionAddPhrase(String phrase);

  /// No description provided for @careNoteSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Care note (optional)'**
  String get careNoteSectionLabel;

  /// No description provided for @careNoteSectionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Red silk saree, stain on the sleeve'**
  String get careNoteSectionHint;

  /// No description provided for @careNoteSectionPhotosHeader.
  ///
  /// In en, this message translates to:
  /// **'Photos (optional, up to {max})'**
  String careNoteSectionPhotosHeader(int max);

  /// No description provided for @careNoteSectionAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get careNoteSectionAddPhotos;

  /// No description provided for @careNoteSectionAddMorePhotos.
  ///
  /// In en, this message translates to:
  /// **'Add more photos'**
  String get careNoteSectionAddMorePhotos;

  /// No description provided for @careNoteSectionUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading your photo…'**
  String get careNoteSectionUploading;

  /// No description provided for @careNoteSectionRetryUpload.
  ///
  /// In en, this message translates to:
  /// **'Try the upload again'**
  String get careNoteSectionRetryUpload;

  /// No description provided for @careNoteSectionUploadOrRemove.
  ///
  /// In en, this message translates to:
  /// **'Upload or remove this photo to book.'**
  String get careNoteSectionUploadOrRemove;

  /// No description provided for @careNoteSectionStainDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'We will try to remove stains but cannot promise it.'**
  String get careNoteSectionStainDisclaimer;

  /// Screen-reader label of a photo tile.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String careNoteSectionPhoto(int number);

  /// No description provided for @careNoteSectionPhotoNotSent.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}, not sent yet'**
  String careNoteSectionPhotoNotSent(int number);

  /// Tooltip on the x of a photo tile. label: "Photo 1" etc.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String careNoteSectionRemove(String label);

  /// No description provided for @checkoutScreenSlotClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'That time just closed'**
  String get checkoutScreenSlotClosedTitle;

  /// No description provided for @checkoutScreenSlotClosedBody.
  ///
  /// In en, this message translates to:
  /// **'That pickup or delivery time isn\'t available any more. Pick another time. Your basket and code are kept, and you haven\'t been charged.'**
  String get checkoutScreenSlotClosedBody;

  /// No description provided for @checkoutScreenPickAnotherTime.
  ///
  /// In en, this message translates to:
  /// **'Pick another time'**
  String get checkoutScreenPickAnotherTime;

  /// No description provided for @checkoutScreenSlotFullTitle.
  ///
  /// In en, this message translates to:
  /// **'That pickup time just filled up'**
  String get checkoutScreenSlotFullTitle;

  /// No description provided for @checkoutScreenSlotFullBody.
  ///
  /// In en, this message translates to:
  /// **'Someone else booked the last place. Pick another time. Your basket and code are kept, and you haven\'t been charged.'**
  String get checkoutScreenSlotFullBody;

  /// area: the address's area or city name.
  ///
  /// In en, this message translates to:
  /// **'We\'re not in {area} yet'**
  String checkoutScreenNotServedTitle(String area);

  /// No description provided for @checkoutScreenNotServedTitleNoArea.
  ///
  /// In en, this message translates to:
  /// **'We\'re not in this area yet'**
  String get checkoutScreenNotServedTitleNoArea;

  /// No description provided for @checkoutScreenNotServedBody.
  ///
  /// In en, this message translates to:
  /// **'Choose another address to book. You have not been charged.'**
  String get checkoutScreenNotServedBody;

  /// No description provided for @checkoutScreenChooseAnotherAddress.
  ///
  /// In en, this message translates to:
  /// **'Choose another address'**
  String get checkoutScreenChooseAnotherAddress;

  /// No description provided for @checkoutScreenItemsGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Some items are no longer available'**
  String get checkoutScreenItemsGoneTitle;

  /// No description provided for @checkoutScreenItemsGoneBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ve taken them out of your basket. Have a look before you book. You haven\'t been charged.'**
  String get checkoutScreenItemsGoneBody;

  /// No description provided for @checkoutScreenReviewBasket.
  ///
  /// In en, this message translates to:
  /// **'Review basket'**
  String get checkoutScreenReviewBasket;

  /// No description provided for @checkoutScreenBasketChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your basket changed'**
  String get checkoutScreenBasketChangedTitle;

  /// No description provided for @checkoutScreenBasketChangedBody.
  ///
  /// In en, this message translates to:
  /// **'A price or code isn\'t the same as before. Have a look at your basket. You haven\'t been charged.'**
  String get checkoutScreenBasketChangedBody;

  /// No description provided for @checkoutScreenPausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is paused'**
  String get checkoutScreenPausedTitle;

  /// No description provided for @checkoutScreenPausedBody.
  ///
  /// In en, this message translates to:
  /// **'We can\'t take new orders right now. Please contact IronDost support.'**
  String get checkoutScreenPausedBody;

  /// No description provided for @checkoutScreenPhotosRefusedTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t use your photos'**
  String get checkoutScreenPhotosRefusedTitle;

  /// No description provided for @checkoutScreenPhotosRefusedBody.
  ///
  /// In en, this message translates to:
  /// **'We took them off your booking. Add them again, or book without them. You have not been charged.'**
  String get checkoutScreenPhotosRefusedBody;

  /// No description provided for @checkoutScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkoutScreenTitle;

  /// No description provided for @checkoutScreenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your basket is empty'**
  String get checkoutScreenEmptyTitle;

  /// No description provided for @checkoutScreenEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add something to book a pickup.'**
  String get checkoutScreenEmptyBody;

  /// No description provided for @checkoutScreenChooseItems.
  ///
  /// In en, this message translates to:
  /// **'Choose items'**
  String get checkoutScreenChooseItems;

  /// No description provided for @checkoutScreenNoScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a pickup time first'**
  String get checkoutScreenNoScheduleTitle;

  /// No description provided for @checkoutScreenNoScheduleBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll show your address, bill and payment options after that.'**
  String get checkoutScreenNoScheduleBody;

  /// No description provided for @checkoutScreenChoosePickupTime.
  ///
  /// In en, this message translates to:
  /// **'Choose pickup time'**
  String get checkoutScreenChoosePickupTime;

  /// Header over the bill on checkout.
  ///
  /// In en, this message translates to:
  /// **'Your estimate'**
  String get checkoutScreenEstimate;

  /// No description provided for @checkoutScreenFinalCountNote.
  ///
  /// In en, this message translates to:
  /// **'We check the pieces at our workshop. Any change needs your OK.'**
  String get checkoutScreenFinalCountNote;

  /// No description provided for @checkoutScreenContactNumber.
  ///
  /// In en, this message translates to:
  /// **'Contact number'**
  String get checkoutScreenContactNumber;

  /// No description provided for @checkoutScreenAddNumberFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a number before booking'**
  String get checkoutScreenAddNumberFirst;

  /// No description provided for @checkoutScreenPartnerCalls.
  ///
  /// In en, this message translates to:
  /// **'We call this number if needed.'**
  String get checkoutScreenPartnerCalls;

  /// Screen-reader label of the row action.
  ///
  /// In en, this message translates to:
  /// **'Add contact number'**
  String get checkoutScreenAddContactNumber;

  /// Screen-reader label of the row action.
  ///
  /// In en, this message translates to:
  /// **'Change contact number'**
  String get checkoutScreenChangeContactNumber;

  /// No description provided for @checkoutScreenAddNumber.
  ///
  /// In en, this message translates to:
  /// **'Add number'**
  String get checkoutScreenAddNumber;

  /// No description provided for @checkoutScreenChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get checkoutScreenChange;

  /// No description provided for @checkoutScreenPickupAddress.
  ///
  /// In en, this message translates to:
  /// **'Pickup address'**
  String get checkoutScreenPickupAddress;

  /// No description provided for @checkoutScreenPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get checkoutScreenPickup;

  /// No description provided for @checkoutScreenDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get checkoutScreenDelivery;

  /// Pickup note suggestion chip. Tapping it adds the English phrase to the note, for staff.
  ///
  /// In en, this message translates to:
  /// **'Call before arriving'**
  String get checkoutScreenCallBeforeArriving;

  /// Pickup note suggestion chip. Tapping it adds the English phrase to the note, for staff.
  ///
  /// In en, this message translates to:
  /// **'Leave with security'**
  String get checkoutScreenLeaveWithSecurity;

  /// Pickup note suggestion chip. Tapping it adds the English phrase to the note, for staff.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ring the bell'**
  String get checkoutScreenDontRingBell;

  /// No description provided for @checkoutScreenNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Note for your pickup (optional)'**
  String get checkoutScreenNoteTitle;

  /// No description provided for @checkoutScreenNoteAdded.
  ///
  /// In en, this message translates to:
  /// **'Note added'**
  String get checkoutScreenNoteAdded;

  /// No description provided for @checkoutScreenNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Pickup note'**
  String get checkoutScreenNoteLabel;

  /// No description provided for @checkoutScreenNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Call before arriving'**
  String get checkoutScreenNoteHint;

  /// No description provided for @checkoutScreenNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'IronDost sees this with your order.'**
  String get checkoutScreenNoteHelp;

  /// Screen-reader label of a suggestion chip.
  ///
  /// In en, this message translates to:
  /// **'Add \"{phrase}\" to the note'**
  String checkoutScreenAddToNote(String phrase);

  /// No description provided for @checkoutScreenNotServed.
  ///
  /// In en, this message translates to:
  /// **'We\'re not in {area} yet. Choose another address to book.'**
  String checkoutScreenNotServed(String area);

  /// Payment method card (half width).
  ///
  /// In en, this message translates to:
  /// **'Pay online'**
  String get checkoutScreenPayOnline;

  /// Payment method card (half width).
  ///
  /// In en, this message translates to:
  /// **'Pay after delivery (cash or UPI)'**
  String get checkoutScreenCashOnDelivery;

  /// No description provided for @checkoutScreenPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get checkoutScreenPay;

  /// No description provided for @checkoutScreenPayAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String checkoutScreenPayAmount(String amount);

  /// No description provided for @checkoutScreenPlaceOrder.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get checkoutScreenPlaceOrder;

  /// No description provided for @checkoutScreenPlaceOrderAmount.
  ///
  /// In en, this message translates to:
  /// **'Place order {amount}'**
  String checkoutScreenPlaceOrderAmount(String amount);

  /// No description provided for @checkoutScreenOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Nothing was charged. Check your connection and try again.'**
  String get checkoutScreenOffline;

  /// No description provided for @checkoutScreenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t place your order. Nothing was charged. Please try again.'**
  String get checkoutScreenFailed;

  /// No description provided for @checkoutScreenPayWith.
  ///
  /// In en, this message translates to:
  /// **'Pay with'**
  String get checkoutScreenPayWith;

  /// No description provided for @checkoutScreenSecureRazorpay.
  ///
  /// In en, this message translates to:
  /// **'Secure payment by Razorpay'**
  String get checkoutScreenSecureRazorpay;

  /// No description provided for @checkoutScreenCashNote.
  ///
  /// In en, this message translates to:
  /// **'You pay when your clothes are delivered, in cash or by UPI'**
  String get checkoutScreenCashNote;

  /// How long a service takes.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{about 1 hour} other{about {hours} hours}}'**
  String scheduleAboutHours(int hours);

  /// duration: "about 20 hours".
  ///
  /// In en, this message translates to:
  /// **'Everything takes {duration}. Delivery times start after that.'**
  String scheduleEverythingTakes(String duration);

  /// First part of the turnaround note. service: category name from the server.
  ///
  /// In en, this message translates to:
  /// **'{service} takes {duration}'**
  String scheduleServiceTakes(String service, String duration);

  /// Later parts of the turnaround note, joined with commas. service: category name, lower case.
  ///
  /// In en, this message translates to:
  /// **'{service} {hours} hours'**
  String scheduleServiceHours(String service, int hours);

  /// parts: "Ironing takes about 20 hours, laundry 48 hours".
  ///
  /// In en, this message translates to:
  /// **'{parts}. Delivery times start after the slowest service in your basket.'**
  String scheduleTurnaroundSummary(String parts);

  /// No description provided for @scheduleTodayFullOrClosed.
  ///
  /// In en, this message translates to:
  /// **'Today\'s pickups are full or closed.'**
  String get scheduleTodayFullOrClosed;

  /// No description provided for @scheduleTodayClosed.
  ///
  /// In en, this message translates to:
  /// **'Today\'s pickups have closed.'**
  String get scheduleTodayClosed;

  /// No description provided for @scheduleScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Pickup and delivery'**
  String get scheduleScreenTitle;

  /// No description provided for @scheduleScreenWhenCollect.
  ///
  /// In en, this message translates to:
  /// **'When should we collect?'**
  String get scheduleScreenWhenCollect;

  /// No description provided for @scheduleScreenWindowNote.
  ///
  /// In en, this message translates to:
  /// **'We arrive within the window you pick.'**
  String get scheduleScreenWindowNote;

  /// No description provided for @scheduleScreenPickupDate.
  ///
  /// In en, this message translates to:
  /// **'Pickup date'**
  String get scheduleScreenPickupDate;

  /// Tag on a pickup window with no places left.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get scheduleScreenFull;

  /// Tag on a pickup window that has closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get scheduleScreenClosed;

  /// No description provided for @scheduleScreenDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get scheduleScreenDelivery;

  /// Joins window names: "Morning, Afternoon and Evening". rest is already comma-joined.
  ///
  /// In en, this message translates to:
  /// **'{rest} and {last}'**
  String scheduleScreenListAnd(String rest, String last);

  /// names: "Morning and Afternoon"; count: how many windows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is closed for today.} other{{names} are closed for today.}}'**
  String scheduleScreenClosedToday(int count, String names);

  /// day: "Sat 3 Oct".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is closed for {day}.} other{{names} are closed for {day}.}}'**
  String scheduleScreenClosedOn(int count, String names, String day);

  /// No description provided for @scheduleScreenDayFull.
  ///
  /// In en, this message translates to:
  /// **'Every pickup time on {day} is full.'**
  String scheduleScreenDayFull(String day);

  /// No description provided for @scheduleScreenDayNoneOpen.
  ///
  /// In en, this message translates to:
  /// **'No pickups are open on {day}.'**
  String scheduleScreenDayNoneOpen(String day);

  /// what: a sentence such as "Today's pickups have closed."
  ///
  /// In en, this message translates to:
  /// **'{what} We\'ll open more times soon. Please check back.'**
  String scheduleScreenCheckBack(String what);

  /// slot: "Sat, 7 – 11 AM".
  ///
  /// In en, this message translates to:
  /// **'{what} The earliest is {slot}.'**
  String scheduleScreenEarliestIs(String what, String slot);

  /// Button. day: "Tomorrow" or "Sat"; window: "7 – 11 AM".
  ///
  /// In en, this message translates to:
  /// **'Pick {day}, {window}'**
  String scheduleScreenPickEarliest(String day, String window);

  /// Screen-reader label while loading.
  ///
  /// In en, this message translates to:
  /// **'Finding delivery times'**
  String get scheduleScreenFindingDelivery;

  /// No description provided for @scheduleScreenDeliveryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load delivery times.'**
  String get scheduleScreenDeliveryLoadFailed;

  /// No description provided for @scheduleScreenNoDelivery.
  ///
  /// In en, this message translates to:
  /// **'No delivery times are open after that pickup. Try another pickup time.'**
  String get scheduleScreenNoDelivery;

  /// No description provided for @scheduleScreenEarliestDelivery.
  ///
  /// In en, this message translates to:
  /// **'Earliest available delivery'**
  String get scheduleScreenEarliestDelivery;

  /// No description provided for @scheduleScreenYourDelivery.
  ///
  /// In en, this message translates to:
  /// **'Your delivery choice'**
  String get scheduleScreenYourDelivery;

  /// No description provided for @scheduleScreenChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get scheduleScreenChange;

  /// No description provided for @scheduleScreenOrderTakes.
  ///
  /// In en, this message translates to:
  /// **'This order takes {duration}, so earlier windows aren\'t available.'**
  String scheduleScreenOrderTakes(String duration);

  /// No description provided for @scheduleScreenBasketTakes.
  ///
  /// In en, this message translates to:
  /// **'Your basket takes {duration}, so earlier windows aren\'t available.'**
  String scheduleScreenBasketTakes(String duration);

  /// No description provided for @scheduleScreenDeliveryTime.
  ///
  /// In en, this message translates to:
  /// **'Delivery time'**
  String get scheduleScreenDeliveryTime;

  /// No description provided for @scheduleScreenDeliveryDate.
  ///
  /// In en, this message translates to:
  /// **'Delivery date'**
  String get scheduleScreenDeliveryDate;

  /// Tag on a delivery window before the turnaround allows.
  ///
  /// In en, this message translates to:
  /// **'Too soon'**
  String get scheduleScreenTooSoon;

  /// Screen-reader label while loading.
  ///
  /// In en, this message translates to:
  /// **'Loading pickup times'**
  String get scheduleScreenLoading;

  /// No description provided for @scheduleScreenLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load pickup times'**
  String get scheduleScreenLoadFailed;

  /// No description provided for @scheduleScreenOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get scheduleScreenOffline;

  /// No description provided for @scheduleScreenTryLater.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get scheduleScreenTryLater;

  /// No description provided for @scheduleScreenNothingOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'No pickup times open right now'**
  String get scheduleScreenNothingOpenTitle;

  /// No description provided for @scheduleScreenNothingOpenBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll open more times soon. Call us if you need a pickup today.'**
  String get scheduleScreenNothingOpenBody;

  /// phone: support number, e.g. 79934 34932.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String scheduleScreenCall(String phone);

  /// No description provided for @paymentScreenCashSnack.
  ///
  /// In en, this message translates to:
  /// **'OK. You\'ll pay after delivery, in cash or by UPI.'**
  String get paymentScreenCashSnack;

  /// No description provided for @paymentScreenCashFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch to pay after delivery. Please try again.'**
  String get paymentScreenCashFailed;

  /// No description provided for @paymentScreenSecureRazorpay.
  ///
  /// In en, this message translates to:
  /// **'Secure payment by Razorpay'**
  String get paymentScreenSecureRazorpay;

  /// No description provided for @paymentScreenOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get paymentScreenOrder;

  /// No description provided for @paymentScreenAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get paymentScreenAmount;

  /// No description provided for @paymentScreenPreparingTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting your payment ready'**
  String get paymentScreenPreparingTitle;

  /// No description provided for @paymentScreenPreparingBody.
  ///
  /// In en, this message translates to:
  /// **'One moment. Please keep the app open.'**
  String get paymentScreenPreparingBody;

  /// No description provided for @paymentScreenInCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your payment'**
  String get paymentScreenInCheckoutTitle;

  /// No description provided for @paymentScreenInCheckoutBody.
  ///
  /// In en, this message translates to:
  /// **'Finish in the payment window. Please keep the app open.'**
  String get paymentScreenInCheckoutBody;

  /// No description provided for @paymentScreenConfirmingTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirming your payment'**
  String get paymentScreenConfirmingTitle;

  /// No description provided for @paymentScreenConfirmingBody.
  ///
  /// In en, this message translates to:
  /// **'This takes a few seconds. Please keep the app open.'**
  String get paymentScreenConfirmingBody;

  /// No description provided for @paymentScreenDeclinedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment didn\'t go through'**
  String get paymentScreenDeclinedTitle;

  /// No description provided for @paymentScreenDeclinedBody.
  ///
  /// In en, this message translates to:
  /// **'Your bank or Razorpay declined it. If money was debited, contact support before trying again.'**
  String get paymentScreenDeclinedBody;

  /// No description provided for @paymentScreenCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled'**
  String get paymentScreenCancelledTitle;

  /// No description provided for @paymentScreenCancelledBody.
  ///
  /// In en, this message translates to:
  /// **'You closed the payment window. If money was debited, contact support.'**
  String get paymentScreenCancelledBody;

  /// No description provided for @paymentScreenOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get paymentScreenOfflineTitle;

  /// No description provided for @paymentScreenOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t reach IronDost. Check your connection. If money was debited, contact support before trying again.'**
  String get paymentScreenOfflineBody;

  /// No description provided for @paymentScreenUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Online payment isn\'t available'**
  String get paymentScreenUnavailableTitle;

  /// No description provided for @paymentScreenUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'You can pay after delivery (cash or UPI) instead, or try again a little later.'**
  String get paymentScreenUnavailableBody;

  /// No description provided for @paymentScreenOrderCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled'**
  String get paymentScreenOrderCancelledTitle;

  /// No description provided for @paymentScreenOrderCancelledBody.
  ///
  /// In en, this message translates to:
  /// **'There\'s nothing to pay.'**
  String get paymentScreenOrderCancelledBody;

  /// No description provided for @paymentScreenOtherTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm the payment'**
  String get paymentScreenOtherTitle;

  /// No description provided for @paymentScreenOtherBody.
  ///
  /// In en, this message translates to:
  /// **'If money was debited, contact support before trying again. You can try again or pay after delivery (cash or UPI).'**
  String get paymentScreenOtherBody;

  /// No description provided for @paymentScreenBackToOrder.
  ///
  /// In en, this message translates to:
  /// **'Back to order'**
  String get paymentScreenBackToOrder;

  /// No description provided for @paymentScreenBackToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get paymentScreenBackToHome;

  /// No description provided for @paymentScreenBackToBasket.
  ///
  /// In en, this message translates to:
  /// **'Back to basket'**
  String get paymentScreenBackToBasket;

  /// No description provided for @paymentScreenNotPlacedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment not completed'**
  String get paymentScreenNotPlacedTitle;

  /// No description provided for @paymentScreenNotPlacedBody.
  ///
  /// In en, this message translates to:
  /// **'Your order isn\'t placed yet. Try again, pay after delivery instead, or go back to your basket. If money was debited, contact support.'**
  String get paymentScreenNotPlacedBody;

  /// No description provided for @paymentScreenNotPlacedExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'This order wasn\'t placed because the payment wasn\'t completed. Your basket is ready to book again.'**
  String get paymentScreenNotPlacedExpiredBody;

  /// No description provided for @paymentScreenTryAgainAmount.
  ///
  /// In en, this message translates to:
  /// **'Try again · {amount}'**
  String paymentScreenTryAgainAmount(String amount);

  /// No description provided for @paymentScreenPayCash.
  ///
  /// In en, this message translates to:
  /// **'Pay after delivery (cash or UPI) instead'**
  String get paymentScreenPayCash;

  /// window: "4 – 8 PM"; order: order number, shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Your pickup is still booked for today, {window}. Order {order}.'**
  String paymentScreenStillBookedToday(String window, String order);

  /// day: "Sat 3 Oct"; order shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Your pickup is still booked for {day}, {window}. Order {order}.'**
  String paymentScreenStillBookedOn(String day, String window, String order);

  /// No description provided for @paymentScreenStillConfirmingTitle.
  ///
  /// In en, this message translates to:
  /// **'We\'re still confirming'**
  String get paymentScreenStillConfirmingTitle;

  /// No description provided for @paymentScreenStillConfirmingBody.
  ///
  /// In en, this message translates to:
  /// **'We haven’t confirmed this payment yet. Check again or contact support if it stays pending. Don’t pay again while we check.'**
  String get paymentScreenStillConfirmingBody;

  /// No description provided for @paymentScreenCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get paymentScreenCheckAgain;

  /// No description provided for @paymentScreenGoToOrders.
  ///
  /// In en, this message translates to:
  /// **'Go to my orders'**
  String get paymentScreenGoToOrders;

  /// No description provided for @paymentReceiptScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment receipt'**
  String get paymentReceiptScreenTitle;

  /// No description provided for @paymentReceiptScreenBackToOrder.
  ///
  /// In en, this message translates to:
  /// **'Back to order'**
  String get paymentReceiptScreenBackToOrder;

  /// No description provided for @paymentReceiptScreenCouldNotConfirm.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm this payment'**
  String get paymentReceiptScreenCouldNotConfirm;

  /// No description provided for @paymentReceiptScreenCheckOrderFirst.
  ///
  /// In en, this message translates to:
  /// **'Check the order before trying another payment.'**
  String get paymentReceiptScreenCheckOrderFirst;

  /// No description provided for @paymentReceiptScreenCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get paymentReceiptScreenCheckAgain;

  /// Screen-reader label of the spinner.
  ///
  /// In en, this message translates to:
  /// **'Checking payment'**
  String get paymentReceiptScreenChecking;

  /// No description provided for @paymentReceiptScreenCheckPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your order payment'**
  String get paymentReceiptScreenCheckPaymentTitle;

  /// No description provided for @paymentReceiptScreenRefundActivity.
  ///
  /// In en, this message translates to:
  /// **'This order has refund activity. Open the order for the current status.'**
  String get paymentReceiptScreenRefundActivity;

  /// No description provided for @paymentReceiptScreenStillDue.
  ///
  /// In en, this message translates to:
  /// **'{amount} is still due. This page does not confirm a completed payment.'**
  String paymentReceiptScreenStillDue(String amount);

  /// No description provided for @paymentReceiptScreenFullyPaid.
  ///
  /// In en, this message translates to:
  /// **'Order fully paid'**
  String get paymentReceiptScreenFullyPaid;

  /// No description provided for @paymentReceiptScreenAmountPaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid'**
  String paymentReceiptScreenAmountPaid(String amount);

  /// No description provided for @paymentReceiptScreenThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks! Order {order} is fully paid. Nothing to pay at the door.'**
  String paymentReceiptScreenThanks(String order);

  /// No description provided for @paymentReceiptScreenTotalReceived.
  ///
  /// In en, this message translates to:
  /// **'Total received: {amount}'**
  String paymentReceiptScreenTotalReceived(String amount);

  /// No description provided for @paymentReceiptScreenCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentReceiptScreenCash;

  /// No description provided for @paymentReceiptScreenOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get paymentReceiptScreenOnline;

  /// Shown in the Razorpay payment window. number: order number.
  ///
  /// In en, this message translates to:
  /// **'Order {number}'**
  String razorpayCheckoutDescription(String number);

  /// Button that retries a failed load or action.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// Screen-reader label for a full-screen spinner that has no more specific label.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// Date label: today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get commonTomorrow;

  /// No description provided for @commonCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get commonCheckConnection;

  /// No description provided for @commonCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Check your connection and try again.'**
  String get commonCouldNotSave;

  /// A bill line with no charge, e.g. the travel charge.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get commonFree;

  /// Before noon, after a clock time: 7 AM.
  ///
  /// In en, this message translates to:
  /// **'AM'**
  String get commonAm;

  /// After noon, after a clock time: 4 PM.
  ///
  /// In en, this message translates to:
  /// **'PM'**
  String get commonPm;

  /// Account row and screen title for choosing the app language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// Always shown in English so English readers can find it.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Always shown in Telugu script so Telugu readers can find it.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get languageTelugu;

  /// No description provided for @languageIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose the language for the app. Order messages from our team, bills and policies stay in English for now.'**
  String get languageIntro;

  /// The value shown on the Account row when English is in use.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageCurrentEnglish;

  /// No description provided for @languageCurrentTelugu.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get languageCurrentTelugu;

  /// Tooltip on the Home bell button when nothing is unread.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get homeScreenNotifications;

  /// Tooltip on the Home bell button with the unread count.
  ///
  /// In en, this message translates to:
  /// **'Notifications, {count} unread'**
  String homeScreenNotificationsUnread(int count);

  /// Screen reader label for the Home header address picker. label is the saved address name (Home, Work) or empty.
  ///
  /// In en, this message translates to:
  /// **'Pickup address {label}. Tap to change.'**
  String homeScreenAddressSemantics(String label);

  /// Small caption above the selected address in the Home header.
  ///
  /// In en, this message translates to:
  /// **'Pickup and delivery'**
  String get homeScreenPickupAndDelivery;

  /// Home header when no address is saved yet.
  ///
  /// In en, this message translates to:
  /// **'Add an address'**
  String get homeScreenAddAddress;

  /// Home section heading above the four service tiles.
  ///
  /// In en, this message translates to:
  /// **'Everything for your clothes'**
  String get homeScreenEverythingForClothes;

  /// Home heading when the selected address is outside the service area. place is an area or city name.
  ///
  /// In en, this message translates to:
  /// **'We’re not in {place} yet'**
  String homeScreenNotInAreaYet(String place);

  /// No description provided for @homeScreenChangeAddress.
  ///
  /// In en, this message translates to:
  /// **'Change address'**
  String get homeScreenChangeAddress;

  /// No description provided for @homeScreenCouldNotLoadActive.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load active orders.'**
  String get homeScreenCouldNotLoadActive;

  /// Screen reader label on the placeholder while active orders load.
  ///
  /// In en, this message translates to:
  /// **'Loading active orders'**
  String get homeScreenLoadingActive;

  /// Active order card title when the pickup window passed and nobody came.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup'**
  String get homeScreenMissedPickup;

  /// Under 'Missed pickup'. when is a day and time window, e.g. 'Today, 10 AM – 12 PM'.
  ///
  /// In en, this message translates to:
  /// **'Was due {when}'**
  String homeScreenWasDue(String when);

  /// Active order card: when the pickup is. when is a day and time window.
  ///
  /// In en, this message translates to:
  /// **'Pickup · {when}'**
  String homeScreenPickupWhen(String when);

  /// Active order card: when the delivery is. when is a day and time window.
  ///
  /// In en, this message translates to:
  /// **'Delivery · {when}'**
  String homeScreenDeliveryWhen(String when);

  /// Active order card when the delivery estimate has passed. when is a day and time window.
  ///
  /// In en, this message translates to:
  /// **'Delivery estimate missed · {when}'**
  String homeScreenDeliveryMissedWhen(String when);

  /// Screen reader label of the button on a missed-pickup order card.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup for order {orderNumber}. Pick a new time'**
  String homeScreenMissedPickupSemantics(String orderNumber);

  /// No description provided for @homeScreenTrackOrderSemantics.
  ///
  /// In en, this message translates to:
  /// **'Track order {orderNumber}'**
  String homeScreenTrackOrderSemantics(String orderNumber);

  /// Button on a missed-pickup card: choose a new pickup time.
  ///
  /// In en, this message translates to:
  /// **'Pick a new time'**
  String get homeScreenPickNewTime;

  /// Button on the active order card that opens the order.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get homeScreenTrack;

  /// Shown only when there are 2 or more active orders.
  ///
  /// In en, this message translates to:
  /// **'View all {count} active orders'**
  String homeScreenViewAllActive(int count);

  /// Button that puts the last delivered order's items back in the basket.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Repeat last order · 1 item} other{Repeat last order · {count} items}}'**
  String homeScreenRepeatLast(int count);

  /// No description provided for @homeScreenSearchSemantics.
  ///
  /// In en, this message translates to:
  /// **'Search items and services'**
  String get homeScreenSearchSemantics;

  /// Big search pill on Home; tapping it opens item search. One line only.
  ///
  /// In en, this message translates to:
  /// **'What needs freshening today?'**
  String get homeScreenSearchPrompt;

  /// Under a big shirt price on the offer panel: the laundry shirt price.
  ///
  /// In en, this message translates to:
  /// **'washed & ironed'**
  String get homeScreenWashedAndIroned;

  /// Under a big shirt price on the offer panel: the ironing shirt price.
  ///
  /// In en, this message translates to:
  /// **'per shirt'**
  String get homeScreenPerShirt;

  /// Playful italic line on the Home offer panel.
  ///
  /// In en, this message translates to:
  /// **'just for you'**
  String get homeScreenJustForYou;

  /// Two short stacked words beside the promo code on the Home offer panel. Keep the line break.
  ///
  /// In en, this message translates to:
  /// **'USE\nCODE'**
  String get homeScreenUseCode;

  /// Footnote on the Home offer panel; the asterisk matches the one after the price.
  ///
  /// In en, this message translates to:
  /// **'*T&C apply'**
  String get homeScreenTermsApply;

  /// Screen reader label of the Home offer panel. title comes from the server; terms is like 'Up to ₹100 · Min. order ₹299'.
  ///
  /// In en, this message translates to:
  /// **'{title}. {terms}. Code {code}'**
  String homeScreenPromoSemantics(String title, String terms, String code);

  /// As homeScreenPromoSemantics, with the shirt price shown on the panel.
  ///
  /// In en, this message translates to:
  /// **'{title}. {terms}. Code {code}. Shirt {price}'**
  String homeScreenPromoSemanticsShirt(
    String title,
    String terms,
    String code,
    String price,
  );

  /// Small eyebrow on the Laundry tile while an offer is running.
  ///
  /// In en, this message translates to:
  /// **'Offers on'**
  String get homeScreenOffersOn;

  /// Small eyebrow on the Laundry tile: we wash in our own machines.
  ///
  /// In en, this message translates to:
  /// **'Own machines'**
  String get homeScreenOwnMachines;

  /// The Laundry service: Home tile title and the service under a popular price.
  ///
  /// In en, this message translates to:
  /// **'Laundry'**
  String get homeScreenLaundry;

  /// No description provided for @homeScreenWashIronFold.
  ///
  /// In en, this message translates to:
  /// **'Wash & iron, fold'**
  String get homeScreenWashIronFold;

  /// Laundry tile price line, e.g. '₹25 a piece'.
  ///
  /// In en, this message translates to:
  /// **'{price} a piece'**
  String homeScreenAPiece(String price);

  /// Small eyebrow on the Carpets tile.
  ///
  /// In en, this message translates to:
  /// **'At your door'**
  String get homeScreenAtYourDoor;

  /// No description provided for @homeScreenCarpets.
  ///
  /// In en, this message translates to:
  /// **'Carpets'**
  String get homeScreenCarpets;

  /// No description provided for @homeScreenDeepClean.
  ///
  /// In en, this message translates to:
  /// **'Deep clean'**
  String get homeScreenDeepClean;

  /// Small eyebrow on the Ironing tile.
  ///
  /// In en, this message translates to:
  /// **'Pressed and neat'**
  String get homeScreenPressedAndNeat;

  /// No description provided for @homeScreenIroning.
  ///
  /// In en, this message translates to:
  /// **'Ironing'**
  String get homeScreenIroning;

  /// No description provided for @homeScreenShirtsTrousers.
  ///
  /// In en, this message translates to:
  /// **'Shirts, trousers'**
  String get homeScreenShirtsTrousers;

  /// Ironing tile price line, e.g. 'Shirt ₹15'.
  ///
  /// In en, this message translates to:
  /// **'Shirt {price}'**
  String homeScreenShirtPrice(String price);

  /// Small eyebrow on the Saree tile.
  ///
  /// In en, this message translates to:
  /// **'Silk and cotton'**
  String get homeScreenSilkAndCotton;

  /// No description provided for @homeScreenSaree.
  ///
  /// In en, this message translates to:
  /// **'Saree'**
  String get homeScreenSaree;

  /// No description provided for @homeScreenPartyWearToo.
  ///
  /// In en, this message translates to:
  /// **'Party wear too'**
  String get homeScreenPartyWearToo;

  /// Home section heading over four item prices.
  ///
  /// In en, this message translates to:
  /// **'Popular prices'**
  String get homeScreenPopularPrices;

  /// Link beside 'Popular prices' that opens the full price list.
  ///
  /// In en, this message translates to:
  /// **'Full rate card'**
  String get homeScreenFullRateCard;

  /// No description provided for @homeScreenDoorstepSemantics.
  ///
  /// In en, this message translates to:
  /// **'Book a pickup. Doorstep laundry, the price is shown first.'**
  String get homeScreenDoorstepSemantics;

  /// Heading of the Home promise card.
  ///
  /// In en, this message translates to:
  /// **'Doorstep laundry'**
  String get homeScreenDoorstepLaundry;

  /// Line under DOORSTEP LAUNDRY: you see the price before you book.
  ///
  /// In en, this message translates to:
  /// **'Price shown first'**
  String get homeScreenPriceShownFirst;

  /// Pill button on the Home promise card that starts a booking.
  ///
  /// In en, this message translates to:
  /// **'Book a pickup'**
  String get homeScreenBookPickup;

  /// Screen reader hint on the How it works card.
  ///
  /// In en, this message translates to:
  /// **'Opens the full explanation'**
  String get homeScreenOpensExplanation;

  /// No description provided for @homeScreenHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get homeScreenHowItWorks;

  /// No description provided for @homeScreenStepBook.
  ///
  /// In en, this message translates to:
  /// **'Book in the app'**
  String get homeScreenStepBook;

  /// No description provided for @homeScreenStepPickUp.
  ///
  /// In en, this message translates to:
  /// **'We pick up at your door'**
  String get homeScreenStepPickUp;

  /// No description provided for @homeScreenStepDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered back, fresh'**
  String get homeScreenStepDelivered;

  /// No description provided for @homeScreenMadeForHyderabad.
  ///
  /// In en, this message translates to:
  /// **'Made for Hyderabad homes'**
  String get homeScreenMadeForHyderabad;

  /// Footer line; LB Nagar is a Hyderabad locality.
  ///
  /// In en, this message translates to:
  /// **'Pickups around LB Nagar'**
  String get homeScreenPickupsAroundLbNagar;

  /// No description provided for @offerBannersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This offer link is unavailable. See Offers for current promotions.'**
  String get offerBannersUnavailable;

  /// Home section heading over the offer picture carousel.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offerBannersOffers;

  /// No description provided for @offerBannersViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get offerBannersViewAll;

  /// Screen reader name of an offer picture that has no title.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get offerBannersOffer;

  /// Screen reader label of one offer picture in a carousel.
  ///
  /// In en, this message translates to:
  /// **'{title}, {page} of {count}'**
  String offerBannersSlideSemantics(String title, int page, int count);

  /// Carousel position under the offer pictures, e.g. '2 of 3'.
  ///
  /// In en, this message translates to:
  /// **'{page} of {count}'**
  String offerBannersPosition(int page, int count);

  /// No description provided for @offerBannersViewOffer.
  ///
  /// In en, this message translates to:
  /// **'View offer'**
  String get offerBannersViewOffer;

  /// No description provided for @offerBannersPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous offer'**
  String get offerBannersPrevious;

  /// No description provided for @offerBannersNext.
  ///
  /// In en, this message translates to:
  /// **'Next offer'**
  String get offerBannersNext;

  /// Home checklist card for a new customer.
  ///
  /// In en, this message translates to:
  /// **'Ready for your first pickup?'**
  String get firstPickupTitle;

  /// No description provided for @firstPickupAllSet.
  ///
  /// In en, this message translates to:
  /// **'All set. Book whenever you like.'**
  String get firstPickupAllSet;

  /// No description provided for @firstPickupStepsToGo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step to go} other{{count} steps to go}}'**
  String firstPickupStepsToGo(int count);

  /// No description provided for @firstPickupReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for your first pickup'**
  String get firstPickupReady;

  /// Compact checklist line, e.g. '3 of 4 ready for your first pickup'.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} ready for your first pickup'**
  String firstPickupProgress(int done, int total);

  /// Short button for the next checklist step.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get firstPickupActionAddress;

  /// Short button: turn on notifications.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get firstPickupActionNotifications;

  /// No description provided for @firstPickupActionBasket.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get firstPickupActionBasket;

  /// No description provided for @firstPickupActionSlot.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get firstPickupActionSlot;

  /// No description provided for @firstPickupActionCareNote.
  ///
  /// In en, this message translates to:
  /// **'Add care note'**
  String get firstPickupActionCareNote;

  /// No description provided for @firstPickupLabelAddress.
  ///
  /// In en, this message translates to:
  /// **'Address saved'**
  String get firstPickupLabelAddress;

  /// No description provided for @firstPickupLabelNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications on'**
  String get firstPickupLabelNotifications;

  /// No description provided for @firstPickupLabelBasket.
  ///
  /// In en, this message translates to:
  /// **'Basket started'**
  String get firstPickupLabelBasket;

  /// No description provided for @firstPickupLabelSlot.
  ///
  /// In en, this message translates to:
  /// **'Time window picked'**
  String get firstPickupLabelSlot;

  /// No description provided for @firstPickupLabelCareNote.
  ///
  /// In en, this message translates to:
  /// **'Care note'**
  String get firstPickupLabelCareNote;

  /// After a checklist row name; keep the leading space.
  ///
  /// In en, this message translates to:
  /// **' (optional)'**
  String get firstPickupOptional;

  /// Screen reader label of a checklist row.
  ///
  /// In en, this message translates to:
  /// **'{name}, done'**
  String firstPickupRowDone(String name);

  /// No description provided for @firstPickupRowNotDone.
  ///
  /// In en, this message translates to:
  /// **'{name}, not done yet'**
  String firstPickupRowNotDone(String name);

  /// No description provided for @firstPickupRowOptionalDone.
  ///
  /// In en, this message translates to:
  /// **'{name}, optional, done'**
  String firstPickupRowOptionalDone(String name);

  /// No description provided for @firstPickupRowOptionalNotDone.
  ///
  /// In en, this message translates to:
  /// **'{name}, optional, not done yet'**
  String firstPickupRowOptionalNotDone(String name);

  /// No description provided for @howItWorksTitle.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get howItWorksTitle;

  /// No description provided for @howItWorksPickupTitle.
  ///
  /// In en, this message translates to:
  /// **'Pickup at your door'**
  String get howItWorksPickupTitle;

  /// No description provided for @howItWorksPickupBody.
  ///
  /// In en, this message translates to:
  /// **'We collect your clothes. If the workshop finds a different number of pieces, you approve the new bill in the app.'**
  String get howItWorksPickupBody;

  /// No description provided for @howItWorksWorkTitle.
  ///
  /// In en, this message translates to:
  /// **'We do the work'**
  String get howItWorksWorkTitle;

  /// No description provided for @howItWorksWorkBody.
  ///
  /// In en, this message translates to:
  /// **'We iron, wash or dry-clean them as you chose.'**
  String get howItWorksWorkBody;

  /// No description provided for @howItWorksBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Back to you'**
  String get howItWorksBackTitle;

  /// Restates the Terms of service; keep the meaning exact. hours is the minimum turnaround, e.g. 20.
  ///
  /// In en, this message translates to:
  /// **'We bring them back in the window you picked. Delivery takes about {hours} hours or more from pickup, depending on the service and our workload. The window is our target, not a guarantee.'**
  String howItWorksBackBody(int hours);

  /// No description provided for @howItWorksCareHeading.
  ///
  /// In en, this message translates to:
  /// **'Looking after your clothes'**
  String get howItWorksCareHeading;

  /// No description provided for @howItWorksCareBody.
  ///
  /// In en, this message translates to:
  /// **'We take reasonable care of your garments.'**
  String get howItWorksCareBody;

  /// No description provided for @howItWorksCareStains.
  ///
  /// In en, this message translates to:
  /// **'Tell us about stains, delicate fabrics and expensive embellishments when you hand over your clothes.'**
  String get howItWorksCareStains;

  /// No description provided for @howItWorksCareReport.
  ///
  /// In en, this message translates to:
  /// **'Report any damage or missing item within 48 hours of delivery. We will inspect it and offer a repair, a replacement or a refund.'**
  String get howItWorksCareReport;

  /// No description provided for @howItWorksMindHeading.
  ///
  /// In en, this message translates to:
  /// **'Changing your mind'**
  String get howItWorksMindHeading;

  /// No description provided for @howItWorksMindBeforePickup.
  ///
  /// In en, this message translates to:
  /// **'Before pickup: cancel free in the app.'**
  String get howItWorksMindBeforePickup;

  /// No description provided for @howItWorksMindAfterPickup.
  ///
  /// In en, this message translates to:
  /// **'After pickup, before ironing starts: call us.'**
  String get howItWorksMindAfterPickup;

  /// No description provided for @howItWorksMindStarted.
  ///
  /// In en, this message translates to:
  /// **'Once ironing has started, the order can\'t be cancelled or refunded.'**
  String get howItWorksMindStarted;

  /// Row opening the cancellation policy (the policy itself stays English).
  ///
  /// In en, this message translates to:
  /// **'Cancellation and refunds'**
  String get howItWorksCancellationPolicy;

  /// No description provided for @howItWorksTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get howItWorksTerms;

  /// Snackbar when booking from an address outside the service area. place is an area or city.
  ///
  /// In en, this message translates to:
  /// **'We’re not in {place} yet. Choose another address to book.'**
  String bookingEntryNotInArea(String place);

  /// Price list header: how long a service takes. h = hours.
  ///
  /// In en, this message translates to:
  /// **'Back in about {hours} h'**
  String catalogueBackIn(int hours);

  /// No description provided for @catalogueScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose items'**
  String get catalogueScreenTitle;

  /// No description provided for @catalogueScreenSearch.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get catalogueScreenSearch;

  /// No description provided for @catalogueScreenRoughCount.
  ///
  /// In en, this message translates to:
  /// **'A rough count is fine.'**
  String get catalogueScreenRoughCount;

  /// No description provided for @catalogueScreenPartnerConfirms.
  ///
  /// In en, this message translates to:
  /// **'We confirm the count at pickup.'**
  String get catalogueScreenPartnerConfirms;

  /// No description provided for @catalogueStatesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading prices'**
  String get catalogueStatesLoading;

  /// No description provided for @catalogueStatesCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load prices'**
  String get catalogueStatesCouldNotLoad;

  /// No description provided for @catalogueStatesOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Items already in your basket are kept.'**
  String get catalogueStatesOfflineBody;

  /// No description provided for @catalogueStatesErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment. Items already in your basket are kept.'**
  String get catalogueStatesErrorBody;

  /// No description provided for @catalogueStatesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No services right now'**
  String get catalogueStatesEmptyTitle;

  /// No description provided for @catalogueStatesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No services are available to book. Check again for the latest prices.'**
  String get catalogueStatesEmptyBody;

  /// No description provided for @catalogueStatesCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get catalogueStatesCheckAgain;

  /// No description provided for @itemRowItemLimit.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {max} of one item.'**
  String itemRowItemLimit(int max);

  /// No description provided for @itemRowBasketFull.
  ///
  /// In en, this message translates to:
  /// **'A basket holds up to {max} different items.'**
  String itemRowBasketFull(int max);

  /// After an offer price: the old price. Keep the leading space and dot, e.g. '₹15 · was ₹20'.
  ///
  /// In en, this message translates to:
  /// **' · was {price}'**
  String itemRowWas(String price);

  /// No description provided for @itemRowWasSemantics.
  ///
  /// In en, this message translates to:
  /// **'{price}, was {oldPrice}'**
  String itemRowWasSemantics(String price, String oldPrice);

  /// No description provided for @searchScreenHint.
  ///
  /// In en, this message translates to:
  /// **'Search shirt, saree, bedsheet…'**
  String get searchScreenHint;

  /// No description provided for @searchScreenClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchScreenClear;

  /// No description provided for @searchScreenLoading.
  ///
  /// In en, this message translates to:
  /// **'Prices are loading…'**
  String get searchScreenLoading;

  /// query is what the customer typed.
  ///
  /// In en, this message translates to:
  /// **'No items match \"{query}\"'**
  String searchScreenNoMatch(String query);

  /// No description provided for @searchScreenTryDifferent.
  ///
  /// In en, this message translates to:
  /// **'Try a different word, like shirt or saree. Need something we don\'t list? Call us and we\'ll help.'**
  String get searchScreenTryDifferent;

  /// No description provided for @searchScreenCall.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String searchScreenCall(String phone);

  /// Heading over item-name chips when a search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get searchScreenPopular;

  /// No description provided for @offersScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offersScreenTitle;

  /// No description provided for @offersScreenLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading offers'**
  String get offersScreenLoading;

  /// No description provided for @offersScreenCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load offers'**
  String get offersScreenCouldNotLoad;

  /// No description provided for @offersScreenTryLater.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get offersScreenTryLater;

  /// No description provided for @offersScreenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No offers right now'**
  String get offersScreenEmptyTitle;

  /// No description provided for @offersScreenEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Available offers will appear here. Pull down to check again.'**
  String get offersScreenEmptyBody;

  /// No description provided for @promoCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied. Apply it in your basket.'**
  String promoCodeCopied(String code);

  /// No description provided for @promoCodeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String promoCodeSemantics(String code);

  /// No description provided for @promoCodeCopySemantics.
  ///
  /// In en, this message translates to:
  /// **'Copy code {code}'**
  String promoCodeCopySemantics(String code);

  /// Offer term: the most it takes off, e.g. 'Up to ₹100'.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount}'**
  String promotionsUpTo(String amount);

  /// Offer term: smallest order it works on, e.g. 'Min. order ₹299'.
  ///
  /// In en, this message translates to:
  /// **'Min. order {amount}'**
  String promotionsMinOrder(String amount);

  /// Offer term, e.g. 'Valid till 31 Oct'.
  ///
  /// In en, this message translates to:
  /// **'Valid till {date}'**
  String promotionsValidTill(String date);

  /// Offer term: how many times one customer can use it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once per customer} =2{Twice per customer} other{{count} times per customer}}'**
  String promotionsPerCustomer(int count);

  /// Offer badge, e.g. '20% off'.
  ///
  /// In en, this message translates to:
  /// **'{value}% off'**
  String promotionsPercentOff(String value);

  /// Offer badge, e.g. '₹50 off'.
  ///
  /// In en, this message translates to:
  /// **'{amount} off'**
  String promotionsAmountOff(String amount);

  /// Offer badge when the discount type is unknown.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get promotionsOffer;

  /// No description provided for @inviteScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get inviteScreenTitle;

  /// No description provided for @inviteScreenCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your invite'**
  String get inviteScreenCouldNotLoad;

  /// No description provided for @inviteScreenLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your invite'**
  String get inviteScreenLoading;

  /// No description provided for @inviteScreenCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied'**
  String inviteScreenCodeCopied(String code);

  /// Invite headline, e.g. 'Give ₹50, get ₹50'.
  ///
  /// In en, this message translates to:
  /// **'Give {give}, get {get}'**
  String inviteScreenHeadline(String give, String get);

  /// No description provided for @inviteScreenExplainer.
  ///
  /// In en, this message translates to:
  /// **'Your friend gets {give} off their first order of {minOrder} or more. When that order is delivered, you get a {get} code for your next order.'**
  String inviteScreenExplainer(String give, String minOrder, String get);

  /// No description provided for @inviteScreenYourCode.
  ///
  /// In en, this message translates to:
  /// **'Your code'**
  String get inviteScreenYourCode;

  /// No description provided for @inviteScreenShare.
  ///
  /// In en, this message translates to:
  /// **'Share invite'**
  String get inviteScreenShare;

  /// No description provided for @inviteScreenCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get inviteScreenCopyCode;

  /// Used as {friends} in inviteScreenStats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 friend} other{{count} friends}}'**
  String inviteScreenFriends(int count);

  /// Used as {rewards} in inviteScreenStats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reward} other{{count} rewards}}'**
  String inviteScreenRewards(int count);

  /// e.g. '2 friends used your code · 1 reward earned'.
  ///
  /// In en, this message translates to:
  /// **'{friends} used your code · {rewards} earned'**
  String inviteScreenStats(String friends, String rewards);

  /// No description provided for @inviteScreenRewardCodes.
  ///
  /// In en, this message translates to:
  /// **'Your reward codes'**
  String get inviteScreenRewardCodes;

  /// No description provided for @inviteScreenFinePrint.
  ///
  /// In en, this message translates to:
  /// **'One reward per friend, for their first order only. Reward codes are for one order and are not exchangeable for cash.'**
  String get inviteScreenFinePrint;

  /// A reward code that has been used.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get inviteScreenUsed;

  /// No description provided for @inviteScreenExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get inviteScreenExpired;

  /// An unused reward code, e.g. '₹50 off · use by Sat 3 Oct'.
  ///
  /// In en, this message translates to:
  /// **'{amount} off · use by {date}'**
  String inviteScreenRewardStatus(String amount, String date);

  /// No description provided for @inviteScreenCopyRewardCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code {code}'**
  String inviteScreenCopyRewardCode(String code);

  /// No description provided for @referralNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find your friend\'s code.'**
  String get referralNotFound;

  /// No description provided for @referralSelf.
  ///
  /// In en, this message translates to:
  /// **'That\'s your own invite code. Share it with friends instead.'**
  String get referralSelf;

  /// No description provided for @referralNotFirstOrder.
  ///
  /// In en, this message translates to:
  /// **'A friend\'s code works on your first order only.'**
  String get referralNotFirstOrder;

  /// No description provided for @referralPhoneUsed.
  ///
  /// In en, this message translates to:
  /// **'A friend\'s code has already been used with this mobile number.'**
  String get referralPhoneUsed;

  /// No description provided for @referralUnknown.
  ///
  /// In en, this message translates to:
  /// **'Your friend\'s code can\'t be used on this order.'**
  String get referralUnknown;

  /// place is an area or city outside the service area.
  ///
  /// In en, this message translates to:
  /// **'We\'ll use the mobile number on your account to get in touch when we start picking up from {place}. Nothing else.'**
  String areaInterestConsent(String place);

  /// phone is the customer's mobile number, kept on one line.
  ///
  /// In en, this message translates to:
  /// **'We\'ll use the number you signed in with, {phone}, to get in touch when we start picking up from {place}. Nothing else.'**
  String areaInterestConsentPhone(String phone, String place);

  /// No description provided for @areaInterestOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get areaInterestOffline;

  /// No description provided for @areaInterestPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Add your mobile number first, so we know where to reach you.'**
  String get areaInterestPhoneRequired;

  /// No description provided for @areaInterestNowServed.
  ///
  /// In en, this message translates to:
  /// **'Good news: we pick up from this address now. You can book a pickup.'**
  String get areaInterestNowServed;

  /// No description provided for @areaInterestFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that. Please try again.'**
  String get areaInterestFailed;

  /// No description provided for @tellMeCardThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks. We\'ll get in touch when we start picking up from {place}.'**
  String tellMeCardThanks(String place);

  /// No description provided for @tellMeCardAddMobile.
  ///
  /// In en, this message translates to:
  /// **'Add your mobile number'**
  String get tellMeCardAddMobile;

  /// Button for an address outside the service area: let me know when you start serving it.
  ///
  /// In en, this message translates to:
  /// **'Tell me when you\'re here'**
  String get tellMeCardTellMe;

  /// No description provided for @tellMeCardNeedMobile.
  ///
  /// In en, this message translates to:
  /// **'We need a mobile number to reach you when we start picking up from {place}.'**
  String tellMeCardNeedMobile(String place);

  /// Button on the current order stage when the workshop changed the price.
  ///
  /// In en, this message translates to:
  /// **'Review the new price'**
  String get orderStageReviewPrice;

  /// Button: add more to the care note (opens WhatsApp).
  ///
  /// In en, this message translates to:
  /// **'Add to your care note'**
  String get orderStageAddToCareNote;

  /// Button: send the workshop a care note (opens WhatsApp).
  ///
  /// In en, this message translates to:
  /// **'Add a care note'**
  String get orderStageAddCareNote;

  /// Button on the current order stage.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get orderStageReportIssue;

  /// Card heading: the note and photos the customer left for the workshop.
  ///
  /// In en, this message translates to:
  /// **'Your care note'**
  String get careNoteViewTitle;

  /// Screen-reader label of a care-note photo.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {total}'**
  String careNoteViewPhotoLabel(int index, int total);

  /// Screen-reader label of a photo thumbnail. label is e.g. 'Photo 1 of 3'.
  ///
  /// In en, this message translates to:
  /// **'{label}, tap to enlarge'**
  String careNoteViewTapToEnlarge(String label);

  /// Tooltip of the close button on a full-screen photo.
  ///
  /// In en, this message translates to:
  /// **'Close photo'**
  String get careNoteViewClosePhoto;

  /// Number of clothes counted at pickup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 piece} other{{count} pieces}}'**
  String intakeReceiptPieces(int count);

  /// Heading of the pickup count card. pieces: '14 pieces'; time: '7:42 PM' or 'Sat 3 Oct, 7:42 PM'.
  ///
  /// In en, this message translates to:
  /// **'Counted at pickup · {pieces} · {time}'**
  String intakeReceiptHeadline(String pieces, String time);

  /// Screen-reader label of a photo our team took at pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup photo {index} of {total}'**
  String intakeReceiptPhotoLabel(int index, int total);

  /// Heading above an order's refunds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Refund} other{Refunds}}'**
  String refundListTitle(int count);

  /// Under a failed refund.
  ///
  /// In en, this message translates to:
  /// **'The refund did not complete. Contact support.'**
  String get refundListFailed;

  /// Title of the bill screen.
  ///
  /// In en, this message translates to:
  /// **'Items and bill'**
  String get orderBillTitle;

  /// No description provided for @orderBillLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this bill'**
  String get orderBillLoadFailed;

  /// Shown when the bill could not be refreshed.
  ///
  /// In en, this message translates to:
  /// **'Showing a saved bill. It may be out of date.'**
  String get orderBillSavedCopy;

  /// Heading of the items list, and the subtotal line of the bill.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get orderBillItems;

  /// Next to the Items heading once the clothes were picked up.
  ///
  /// In en, this message translates to:
  /// **'Counted at pickup'**
  String get orderBillCountedAtPickup;

  /// Bill header date. day: 'Thu 1 Oct'.
  ///
  /// In en, this message translates to:
  /// **'Picked up {day}'**
  String orderBillPickedUp(String day);

  /// Bill header date. day: 'Thu 1 Oct'.
  ///
  /// In en, this message translates to:
  /// **'Delivered {day}'**
  String orderBillDelivered(String day);

  /// Bill header date. day: 'Thu 1 Oct'.
  ///
  /// In en, this message translates to:
  /// **'Pickup missed on {day}'**
  String orderBillPickupMissed(String day);

  /// Bill header: the booked delivery day. day: 'Thu 1 Oct'.
  ///
  /// In en, this message translates to:
  /// **'Delivery {day}'**
  String orderBillDelivery(String day);

  /// Pill on the bill header.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderBillPaid;

  /// Pill on the bill header when money was refunded.
  ///
  /// In en, this message translates to:
  /// **'Refund activity'**
  String get orderBillRefundActivity;

  /// Pill on the bill header. amount: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String orderBillAmountDue(String amount);

  /// Pill on the bill header.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get orderBillUnpaid;

  /// Subtotal line with the number of pieces.
  ///
  /// In en, this message translates to:
  /// **'Items ({count})'**
  String orderBillItemsCount(int count);

  /// Bill line when no offer code is recorded.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get orderBillDiscount;

  /// Bill line.
  ///
  /// In en, this message translates to:
  /// **'Travel charge'**
  String get orderBillTravelCharge;

  /// Under the travel charge of a cancelled order.
  ///
  /// In en, this message translates to:
  /// **'Kept: we had already travelled'**
  String get orderBillTravelKept;

  /// Bill total line.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get orderBillTotal;

  /// Bill line.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get orderBillRefunded;

  /// Bill line.
  ///
  /// In en, this message translates to:
  /// **'Refund pending'**
  String get orderBillRefundPending;

  /// Bill line: amount still owed.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get orderBillDue;

  /// Title of the order page while it loads.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderDetailTitle;

  /// Title of the order page. number: 'HYD-1042', drawn in the order-number style.
  ///
  /// In en, this message translates to:
  /// **'Order {number}'**
  String orderDetailAppBarTitle(String number);

  /// No description provided for @orderDetailChangePickupTime.
  ///
  /// In en, this message translates to:
  /// **'Change pickup time'**
  String get orderDetailChangePickupTime;

  /// No description provided for @orderDetailChatOnWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Chat on WhatsApp'**
  String get orderDetailChatOnWhatsApp;

  /// No description provided for @orderDetailReportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get orderDetailReportProblem;

  /// List row: the problems the customer reported on this order.
  ///
  /// In en, this message translates to:
  /// **'Reports for this order'**
  String get orderDetailReports;

  /// Tooltip of the help icon in the app bar.
  ///
  /// In en, this message translates to:
  /// **'Get help with this order'**
  String get orderDetailHelpTooltip;

  /// Footer button on a cancelled order.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get orderDetailBookAgain;

  /// Footer button on a delivered order.
  ///
  /// In en, this message translates to:
  /// **'Book the same again'**
  String get orderDetailBookSameAgain;

  /// Footer button. amount: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String orderDetailPay(String amount);

  /// Footer button on a cash order. amount: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} online'**
  String orderDetailPayOnline(String amount);

  /// No description provided for @orderDetailCancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get orderDetailCancelOrder;

  /// No description provided for @orderDetailFreeToCancel.
  ///
  /// In en, this message translates to:
  /// **'Free to cancel until your clothes are picked up.'**
  String get orderDetailFreeToCancel;

  /// Label of a summary line; the value is a date and time.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get orderDetailPickedUp;

  /// Label of a summary line; the value is '14 pieces'.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get orderDetailCount;

  /// Label of a summary line.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderDetailPaid;

  /// Label of a summary line.
  ///
  /// In en, this message translates to:
  /// **'Payment due'**
  String get orderDetailPaymentDue;

  /// Pill. amount: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String orderDetailAmountDue(String amount);

  /// List row that opens the bill.
  ///
  /// In en, this message translates to:
  /// **'Items and bill'**
  String get orderDetailItemsAndBill;

  /// List row on a delivered order.
  ///
  /// In en, this message translates to:
  /// **'Something wrong with an item?'**
  String get orderDetailSomethingWrong;

  /// Notice on a cancelled order.
  ///
  /// In en, this message translates to:
  /// **'Travel charge kept: we had already travelled'**
  String get orderDetailTravelKept;

  /// Label of a summary line on a cancelled order; the value is the pickup day and window.
  ///
  /// In en, this message translates to:
  /// **'Was booked for'**
  String get orderDetailWasBookedFor;

  /// Label of a summary line.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get orderDetailAmount;

  /// Value on a cancelled unpaid order. amount: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'{amount} · nothing charged'**
  String orderDetailNothingCharged(String amount);

  /// Label of a summary line on a cancelled order.
  ///
  /// In en, this message translates to:
  /// **'Kept for travel'**
  String get orderDetailKeptForTravel;

  /// No description provided for @orderDetailDeliveryPartner.
  ///
  /// In en, this message translates to:
  /// **'Delivery team'**
  String get orderDetailDeliveryPartner;

  /// No description provided for @orderDetailPickupPartner.
  ///
  /// In en, this message translates to:
  /// **'Pickup team'**
  String get orderDetailPickupPartner;

  /// Under the team member's name.
  ///
  /// In en, this message translates to:
  /// **'Coming to pick up your clothes'**
  String get orderDetailPartnerComing;

  /// Under the team member's name.
  ///
  /// In en, this message translates to:
  /// **'Will bring your clothes back'**
  String get orderDetailPartnerWillBring;

  /// Under the team member's name.
  ///
  /// In en, this message translates to:
  /// **'Bringing your clothes back'**
  String get orderDetailPartnerBringing;

  /// Under the team member's name.
  ///
  /// In en, this message translates to:
  /// **'Picked up your clothes'**
  String get orderDetailPartnerPickedUp;

  /// Under the Pay button of an online order.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet. You can also pay after delivery (cash or UPI).'**
  String get orderDetailDueSwitchToCash;

  /// No description provided for @orderDetailDuePartPaid.
  ///
  /// In en, this message translates to:
  /// **'{paid} paid. You can also pay the rest after delivery (cash or UPI).'**
  String orderDetailDuePartPaid(String paid);

  /// Under the Pay button. name: the delivery team member's first name.
  ///
  /// In en, this message translates to:
  /// **'Or pay {name} at the door, in cash or by UPI.'**
  String orderDetailDuePayDriver(String name);

  /// Under the Pay button.
  ///
  /// In en, this message translates to:
  /// **'Or pay when your clothes come back, in cash or by UPI.'**
  String get orderDetailDuePayPartner;

  /// Snackbar. number: 'HYD-1042'.
  ///
  /// In en, this message translates to:
  /// **'Order {number} cancelled'**
  String orderDetailCancelledSnack(String number);

  /// No description provided for @orderDetailReplaceBasketTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace your basket?'**
  String get orderDetailReplaceBasketTitle;

  /// No description provided for @orderDetailReplaceBasketBody.
  ///
  /// In en, this message translates to:
  /// **'Your basket already has items. This order\'s items will take their place.'**
  String get orderDetailReplaceBasketBody;

  /// Confirms replacing the basket.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get orderDetailReplace;

  /// No description provided for @orderDetailHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Need help with this order?'**
  String get orderDetailHelpTitle;

  /// number: the order number, 'HYD-1042'.
  ///
  /// In en, this message translates to:
  /// **'Mention {number} and we\'ll find it straight away.'**
  String orderDetailHelpBody(String number);

  /// Button. phone: '79934 34932'.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String orderDetailCallNumber(String phone);

  /// Button. email: the support address.
  ///
  /// In en, this message translates to:
  /// **'Email {email}'**
  String orderDetailEmail(String email);

  /// Heading of a delivered order.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderDetailDelivered;

  /// After the delivery time: who delivered. name: the team member's full name.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String orderDetailDeliveredBy(String name);

  /// Small pill on a cancelled order.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderDetailCancelledChip;

  /// No description provided for @orderDetailCancelledByStaff.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled'**
  String get orderDetailCancelledByStaff;

  /// No description provided for @orderDetailCancelledByYou.
  ///
  /// In en, this message translates to:
  /// **'You cancelled this order'**
  String get orderDetailCancelledByYou;

  /// No description provided for @orderDetailPickupRunningLate.
  ///
  /// In en, this message translates to:
  /// **'Pickup running late'**
  String get orderDetailPickupRunningLate;

  /// day: 'Sat 3 Oct'; window: '4 – 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'Delivery estimate missed: {day}, {window}. Contact support for an update.'**
  String orderDetailEstimateMissed(String day, String window);

  /// Late pickup: the booked window. day: 'today', 'tomorrow' or 'Sat 3 Oct'; window: '4 – 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'Window {day}, {window}'**
  String orderDetailWindow(String day, String window);

  /// day: 'today', 'tomorrow' or 'Sat 3 Oct'; window: '4 – 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'Pickup {day}, {window}'**
  String orderDetailPickupWhen(String day, String window);

  /// Delivery on its way. day: 'today', 'tomorrow' or 'Sat 3 Oct'; window: '4 – 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'Arriving {day}, {window}'**
  String orderDetailArriving(String day, String window);

  /// When the clothes come back. day: 'today', 'tomorrow' or 'Sat 3 Oct' (in-sentence); window: '4 – 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'Back by {day}, {window}'**
  String orderDetailBackBy(String day, String window);

  /// Order progress, above the status.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 5'**
  String orderDetailStep(int step);

  /// No description provided for @orderDetailCallUs.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get orderDetailCallUs;

  /// Late pickup notice. time: '4 PM' (end of the window); day: 'today' or 'tomorrow'.
  ///
  /// In en, this message translates to:
  /// **'We\'re running late. We\'ll call you if we can\'t make it by {time} {day}.'**
  String orderDetailDelayedNear(String time, String day);

  /// Late pickup notice. time: '4 PM' (end of the window); day: 'Wed 4 Nov'.
  ///
  /// In en, this message translates to:
  /// **'We\'re running late. We\'ll call you if we can\'t make it by {time} on {day}.'**
  String orderDetailDelayedFar(String time, String day);

  /// No description provided for @orderDetailMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'We missed your pickup'**
  String get orderDetailMissedTitle;

  /// Under 'We missed your pickup'. day: 'Sat 3 Oct'; window: '4 – 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'on {day}, {window}'**
  String orderDetailMissedWhen(String day, String window);

  /// No description provided for @orderDetailMissedCanReschedule.
  ///
  /// In en, this message translates to:
  /// **'Sorry, we couldn\'t reach you in time. Pick a new time and we\'ll come then.'**
  String get orderDetailMissedCanReschedule;

  /// No description provided for @orderDetailMissedNoReschedule.
  ///
  /// In en, this message translates to:
  /// **'Sorry, we couldn\'t reach you in time. Message or call us and we\'ll sort it out.'**
  String get orderDetailMissedNoReschedule;

  /// No description provided for @orderDetailPickNewTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a new time'**
  String get orderDetailPickNewTime;

  /// Button. amount: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'Cancel and refund {amount}'**
  String orderDetailCancelAndRefund(String amount);

  /// No description provided for @orderDetailWhatsAppUs.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp us'**
  String get orderDetailWhatsAppUs;

  /// Fallback name on the team card when no person's name is recorded.
  ///
  /// In en, this message translates to:
  /// **'IronDost team'**
  String get orderDetailYourPartner;

  /// No description provided for @orderDetailPartnerPendingBody.
  ///
  /// In en, this message translates to:
  /// **'Our team handles your pickup and delivery.'**
  String get orderDetailPartnerPendingBody;

  /// Tooltip of the call button. name: the team member's first name.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String orderDetailCallPartner(String name);

  /// Screen-reader label of the bill card. pieces: '14 pieces'; total: '₹240'.
  ///
  /// In en, this message translates to:
  /// **'View bill. {pieces}, {total}'**
  String orderDetailViewBillSemantics(String pieces, String total);

  /// No description provided for @orderDetailViewBill.
  ///
  /// In en, this message translates to:
  /// **'View bill'**
  String get orderDetailViewBill;

  /// No description provided for @orderDetailLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this order'**
  String get orderDetailLoadFailed;

  /// No description provided for @orderDetailOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get orderDetailOffline;

  /// No description provided for @orderDetailTryLater.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get orderDetailTryLater;

  /// Order detail row: how many more times the pickup/delivery time can be changed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change left} other{{count} changes left}}'**
  String rescheduleOrderChangesLeft(int count);

  /// No description provided for @rescheduleOrderErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Nothing was changed. Check your connection and try again.'**
  String get rescheduleOrderErrorOffline;

  /// No description provided for @rescheduleOrderErrorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This order can\'t be changed any more. Your clothes may already be picked up. Call us if you need help.'**
  String get rescheduleOrderErrorNotAllowed;

  /// No description provided for @rescheduleOrderErrorLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all the changes for this order. Call us if you need another.'**
  String get rescheduleOrderErrorLimit;

  /// No description provided for @rescheduleOrderErrorUnchanged.
  ///
  /// In en, this message translates to:
  /// **'That\'s already the time for this order.'**
  String get rescheduleOrderErrorUnchanged;

  /// No description provided for @rescheduleOrderErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the time. Please try again.'**
  String get rescheduleOrderErrorGeneric;

  /// Snackbar after the delivery time of an order was changed.
  ///
  /// In en, this message translates to:
  /// **'Delivery time changed'**
  String get rescheduleOrderDeliveryChanged;

  /// Snackbar after the pickup time of an order was changed.
  ///
  /// In en, this message translates to:
  /// **'Pickup time changed'**
  String get rescheduleOrderPickupChanged;

  /// No description provided for @rescheduleOrderTimeRefused.
  ///
  /// In en, this message translates to:
  /// **'That time isn\'t available any more. Please pick another.'**
  String get rescheduleOrderTimeRefused;

  /// No description provided for @rescheduleOrderSlotFull.
  ///
  /// In en, this message translates to:
  /// **'That pickup time just filled up. Please pick another. Your current time is unchanged.'**
  String get rescheduleOrderSlotFull;

  /// Screen title for rescheduling an order.
  ///
  /// In en, this message translates to:
  /// **'Change pickup time'**
  String get rescheduleOrderTitle;

  /// Small label above the order's current pickup and delivery times.
  ///
  /// In en, this message translates to:
  /// **'Booked for'**
  String get rescheduleOrderBookedFor;

  /// The order's current pickup time.
  ///
  /// In en, this message translates to:
  /// **'Pickup {when}'**
  String rescheduleOrderCurrentPickup(String when);

  /// The order's current delivery time.
  ///
  /// In en, this message translates to:
  /// **'Delivery {when}'**
  String rescheduleOrderCurrentDelivery(String when);

  /// No description provided for @rescheduleOrderTimesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You can change this time 1 more time.} other{You can change this time {count} more times.}}'**
  String rescheduleOrderTimesLeft(int count);

  /// No description provided for @rescheduleOrderDeliveryKept.
  ///
  /// In en, this message translates to:
  /// **'Your delivery time stays as booked.'**
  String get rescheduleOrderDeliveryKept;

  /// Shown when moving the pickup also pushed the delivery later.
  ///
  /// In en, this message translates to:
  /// **'Your delivery moved to {when} so it comes after the new pickup. You can pick another time.'**
  String rescheduleOrderDeliveryMoved(String when);

  /// Button: opens the confirmation of the new time.
  ///
  /// In en, this message translates to:
  /// **'Review change'**
  String get rescheduleOrderReview;

  /// No description provided for @rescheduleOrderPickDifferent.
  ///
  /// In en, this message translates to:
  /// **'Pick a different time to continue.'**
  String get rescheduleOrderPickDifferent;

  /// No description provided for @rescheduleOrderStartedTitle.
  ///
  /// In en, this message translates to:
  /// **'The time can\'t be changed now'**
  String get rescheduleOrderStartedTitle;

  /// No description provided for @rescheduleOrderStartedBody.
  ///
  /// In en, this message translates to:
  /// **'The time can only be changed before your clothes are picked up. Call us if you need help.'**
  String get rescheduleOrderStartedBody;

  /// No description provided for @rescheduleOrderUsedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all your changes'**
  String get rescheduleOrderUsedTitle;

  /// No description provided for @rescheduleOrderUsedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You\'ve already changed this time once. Call us if you need another change.} other{You\'ve already changed this time {count} times. Call us if you need another change.}}'**
  String rescheduleOrderUsedBody(int count);

  /// No description provided for @rescheduleOrderClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'The time can\'t be changed'**
  String get rescheduleOrderClosedTitle;

  /// No description provided for @rescheduleOrderClosedBody.
  ///
  /// In en, this message translates to:
  /// **'Call us if you need help with this order.'**
  String get rescheduleOrderClosedBody;

  /// Button that phones IronDost support.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get rescheduleOrderCallUs;

  /// No description provided for @rescheduleOrderBackToOrder.
  ///
  /// In en, this message translates to:
  /// **'Back to order'**
  String get rescheduleOrderBackToOrder;

  /// Small label above the new pickup time in the confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get rescheduleOrderPickup;

  /// Small label above the new delivery time in the confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get rescheduleOrderDelivery;

  /// The old time, under the new one.
  ///
  /// In en, this message translates to:
  /// **'Was {when}'**
  String rescheduleOrderWas(String when);

  /// No description provided for @rescheduleOrderConfirmPickupTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your pickup time?'**
  String get rescheduleOrderConfirmPickupTitle;

  /// No description provided for @rescheduleOrderConfirmDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your delivery time?'**
  String get rescheduleOrderConfirmDeliveryTitle;

  /// No description provided for @rescheduleOrderPricesSame.
  ///
  /// In en, this message translates to:
  /// **'Your prices stay the same.'**
  String get rescheduleOrderPricesSame;

  /// No description provided for @rescheduleOrderDeliveryStays.
  ///
  /// In en, this message translates to:
  /// **'Delivery stays {when}.'**
  String rescheduleOrderDeliveryStays(String when);

  /// Shown when our team is already scheduled to collect the clothes.
  ///
  /// In en, this message translates to:
  /// **'Our team is already scheduled for this pickup. We\'ll update them for the new time.'**
  String get rescheduleOrderPartnerAssigned;

  /// No description provided for @rescheduleOrderLastChange.
  ///
  /// In en, this message translates to:
  /// **'This is your last change for this order.'**
  String get rescheduleOrderLastChange;

  /// No description provided for @rescheduleOrderChangesAfter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You can change it once more after this.} other{You can change it {count} more times after this.}}'**
  String rescheduleOrderChangesAfter(int count);

  /// No description provided for @rescheduleOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm change'**
  String get rescheduleOrderConfirm;

  /// No description provided for @rescheduleOrderKeepCurrent.
  ///
  /// In en, this message translates to:
  /// **'Keep current time'**
  String get rescheduleOrderKeepCurrent;

  /// Card title: the shop recounted the clothes and asks the customer to approve a new total.
  ///
  /// In en, this message translates to:
  /// **'Your total needs your OK'**
  String get priceApprovalTitlePending;

  /// No description provided for @priceApprovalTitleApproved.
  ///
  /// In en, this message translates to:
  /// **'New total approved'**
  String get priceApprovalTitleApproved;

  /// No description provided for @priceApprovalTitleDeclined.
  ///
  /// In en, this message translates to:
  /// **'New total declined'**
  String get priceApprovalTitleDeclined;

  /// No description provided for @priceApprovalTitleExpired.
  ///
  /// In en, this message translates to:
  /// **'Price request expired'**
  String get priceApprovalTitleExpired;

  /// No description provided for @priceApprovalTitleOther.
  ///
  /// In en, this message translates to:
  /// **'Price request'**
  String get priceApprovalTitleOther;

  /// No description provided for @priceApprovalBodyPending.
  ///
  /// In en, this message translates to:
  /// **'Your accepted bill stays unchanged until you approve.'**
  String get priceApprovalBodyPending;

  /// No description provided for @priceApprovalBodyApproved.
  ///
  /// In en, this message translates to:
  /// **'The approved bill now applies.'**
  String get priceApprovalBodyApproved;

  /// No description provided for @priceApprovalBodyOther.
  ///
  /// In en, this message translates to:
  /// **'Your original bill stands.'**
  String get priceApprovalBodyOther;

  /// No description provided for @priceApprovalReviewButton.
  ///
  /// In en, this message translates to:
  /// **'Review price change'**
  String get priceApprovalReviewButton;

  /// No description provided for @priceApprovalErrorChanged.
  ///
  /// In en, this message translates to:
  /// **'This request changed or expired. Close and refresh the order for the current bill.'**
  String get priceApprovalErrorChanged;

  /// No description provided for @priceApprovalErrorSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save your decision. Your accepted bill has not been changed by this screen. Try again.'**
  String get priceApprovalErrorSave;

  /// No description provided for @priceApprovalSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Review the new total'**
  String get priceApprovalSheetTitle;

  /// No description provided for @priceApprovalWhatChanged.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get priceApprovalWhatChanged;

  /// No description provided for @priceApprovalDecideBy.
  ///
  /// In en, this message translates to:
  /// **'Decide by {deadline}. If you decline or do not respond, the original bill stands. Our team will contact you about the item count.'**
  String priceApprovalDecideBy(String deadline);

  /// No description provided for @priceApprovalStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'This request was approved. Open the order for your current bill.'**
  String get priceApprovalStatusApproved;

  /// No description provided for @priceApprovalStatusDeclined.
  ///
  /// In en, this message translates to:
  /// **'This request was declined. Open the order for your current bill.'**
  String get priceApprovalStatusDeclined;

  /// No description provided for @priceApprovalStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'This request expired. Open the order for your current bill.'**
  String get priceApprovalStatusExpired;

  /// No description provided for @priceApprovalStatusOther.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer waiting for your decision. Open the order for your current bill.'**
  String get priceApprovalStatusOther;

  /// No description provided for @priceApprovalApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve {amount}'**
  String priceApprovalApprove(String amount);

  /// No description provided for @priceApprovalDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline new total'**
  String get priceApprovalDecline;

  /// Suffix after a quantity, with its leading space: '2 pairs'. Keep the leading space.
  ///
  /// In en, this message translates to:
  /// **' pairs'**
  String get priceApprovalUnitPairs;

  /// Suffix after a quantity, with its leading space: '2 sets'. Keep the leading space.
  ///
  /// In en, this message translates to:
  /// **' sets'**
  String get priceApprovalUnitSets;

  /// Small tag on an item added to the bill.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get priceApprovalTagNew;

  /// Small tag on an item taken off the bill.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get priceApprovalTagRemoved;

  /// Bill row: the items' subtotal.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get priceApprovalItems;

  /// No description provided for @priceApprovalDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get priceApprovalDiscount;

  /// No description provided for @priceApprovalTravelCharge.
  ///
  /// In en, this message translates to:
  /// **'Travel charge'**
  String get priceApprovalTravelCharge;

  /// No description provided for @priceApprovalAcceptedTotal.
  ///
  /// In en, this message translates to:
  /// **'Accepted total'**
  String get priceApprovalAcceptedTotal;

  /// No description provided for @priceApprovalIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get priceApprovalIncrease;

  /// No description provided for @priceApprovalDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get priceApprovalDecrease;

  /// No description provided for @priceApprovalNewTotal.
  ///
  /// In en, this message translates to:
  /// **'New total'**
  String get priceApprovalNewTotal;

  /// Screen-reader label for a changed bill amount.
  ///
  /// In en, this message translates to:
  /// **'{amount}, was {previous}'**
  String priceApprovalAmountWas(String amount, String previous);

  /// No description provided for @orderConfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Pickup booked'**
  String get orderConfirmedTitle;

  /// After booking. window is orderConfirmedWindow, e.g. '4 and 8 PM'.
  ///
  /// In en, this message translates to:
  /// **'Our team will come today between {window}. We\'ll tell you when we\'re on the way.'**
  String orderConfirmedWhenToday(String window);

  /// After booking a later day.
  ///
  /// In en, this message translates to:
  /// **'Our team will come on {day} between {window}. We\'ll tell you when we\'re on the way.'**
  String orderConfirmedWhenDay(String day, String window);

  /// A pickup time window inside orderConfirmedWhen…: '4 and 8 PM', '11 AM and 4 PM'.
  ///
  /// In en, this message translates to:
  /// **'{from} and {to}'**
  String orderConfirmedWindow(String from, String to);

  /// No description provided for @orderConfirmedTrack.
  ///
  /// In en, this message translates to:
  /// **'Track order'**
  String get orderConfirmedTrack;

  /// No description provided for @orderConfirmedBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get orderConfirmedBackHome;

  /// No description provided for @orderConfirmedPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get orderConfirmedPickup;

  /// No description provided for @orderConfirmedDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get orderConfirmedDelivery;

  /// No description provided for @orderConfirmedStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Collected from your door'**
  String get orderConfirmedStep1Title;

  /// No description provided for @orderConfirmedStep1Body.
  ///
  /// In en, this message translates to:
  /// **'We collect your clothes in the window you picked.'**
  String get orderConfirmedStep1Body;

  /// No description provided for @orderConfirmedStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Ironed at our workshop'**
  String get orderConfirmedStep2Title;

  /// No description provided for @orderConfirmedStep2Body.
  ///
  /// In en, this message translates to:
  /// **'Track each step from the Orders tab.'**
  String get orderConfirmedStep2Body;

  /// No description provided for @orderConfirmedStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Brought back to you'**
  String get orderConfirmedStep3Title;

  /// No description provided for @orderConfirmedStep3Body.
  ///
  /// In en, this message translates to:
  /// **'We deliver in the window you chose.'**
  String get orderConfirmedStep3Body;

  /// No description provided for @orderConfirmedNextTitle.
  ///
  /// In en, this message translates to:
  /// **'What happens next'**
  String get orderConfirmedNextTitle;

  /// No description provided for @orderConfirmedPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount}'**
  String orderConfirmedPaid(String amount);

  /// No description provided for @orderConfirmedPayAtDelivery.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} after delivery (cash or UPI)'**
  String orderConfirmedPayAtDelivery(String amount);

  /// No description provided for @orderConfirmedPaymentPending.
  ///
  /// In en, this message translates to:
  /// **'Payment pending'**
  String get orderConfirmedPaymentPending;

  /// No description provided for @ordersScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get ordersScreenTitle;

  /// Screen-reader label for the Active / Past tabs.
  ///
  /// In en, this message translates to:
  /// **'Order filter'**
  String get ordersScreenFilterLabel;

  /// Tab with the number of active orders.
  ///
  /// In en, this message translates to:
  /// **'Active ({count})'**
  String ordersScreenActiveCount(int count);

  /// No description provided for @ordersScreenActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ordersScreenActive;

  /// No description provided for @ordersScreenPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get ordersScreenPast;

  /// No description provided for @ordersScreenLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your orders'**
  String get ordersScreenLoadError;

  /// No description provided for @ordersScreenOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get ordersScreenOffline;

  /// No description provided for @ordersScreenTryLater.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get ordersScreenTryLater;

  /// No description provided for @ordersScreenNoActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing on its way right now'**
  String get ordersScreenNoActiveTitle;

  /// No description provided for @ordersScreenNoActiveBody.
  ///
  /// In en, this message translates to:
  /// **'Your ongoing pickups appear here. Start a new pickup from Home.'**
  String get ordersScreenNoActiveBody;

  /// No description provided for @ordersScreenGoHome.
  ///
  /// In en, this message translates to:
  /// **'Go to Home'**
  String get ordersScreenGoHome;

  /// No description provided for @ordersScreenNoPastTitle.
  ///
  /// In en, this message translates to:
  /// **'No past orders yet'**
  String get ordersScreenNoPastTitle;

  /// No description provided for @ordersScreenNoPastBody.
  ///
  /// In en, this message translates to:
  /// **'Delivered and cancelled orders show up here.'**
  String get ordersScreenNoPastBody;

  /// No description provided for @ordersScreenLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more. Try again'**
  String get ordersScreenLoadMoreFailed;

  /// No description provided for @ordersScreenLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your orders'**
  String get ordersScreenLoading;

  /// Start of the problem report after a low rating.
  ///
  /// In en, this message translates to:
  /// **'Rated {stars}★'**
  String ratingCardReport(int stars);

  /// Start of the problem report after a low rating, with the customer's comment.
  ///
  /// In en, this message translates to:
  /// **'Rated {stars}★: {note}'**
  String ratingCardReportWithNote(int stars, String note);

  /// Tooltip on each star button.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Rate 1 star} other{Rate {count} stars}}'**
  String ratingCardRateTooltip(int count);

  /// No description provided for @ratingCardRatedSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You rated this order 1 star} other{You rated this order {count} stars}}'**
  String ratingCardRatedSemantics(int count);

  /// No description provided for @ratingCardErrorClosed.
  ///
  /// In en, this message translates to:
  /// **'Ratings close 14 days after delivery.'**
  String get ratingCardErrorClosed;

  /// No description provided for @ratingCardErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get ratingCardErrorOffline;

  /// No description provided for @ratingCardErrorSave.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your rating. Please try again.'**
  String get ratingCardErrorSave;

  /// No description provided for @ratingCardThanksLow.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Tell us what went wrong.'**
  String get ratingCardThanksLow;

  /// No description provided for @ratingCardThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating us!'**
  String get ratingCardThanks;

  /// No description provided for @ratingCardSaved.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating this order.'**
  String get ratingCardSaved;

  /// No description provided for @ratingCardTitle.
  ///
  /// In en, this message translates to:
  /// **'How did we do?'**
  String get ratingCardTitle;

  /// No description provided for @ratingCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Rate this order. It helps us improve.'**
  String get ratingCardSubtitle;

  /// No description provided for @ratingCardCommentLow.
  ///
  /// In en, this message translates to:
  /// **'What went wrong? (optional)'**
  String get ratingCardCommentLow;

  /// No description provided for @ratingCardCommentHigh.
  ///
  /// In en, this message translates to:
  /// **'Anything to add? (optional)'**
  String get ratingCardCommentHigh;

  /// No description provided for @ratingCardSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit rating'**
  String get ratingCardSubmit;

  /// No description provided for @ratingCardYourRating.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get ratingCardYourRating;

  /// No description provided for @cancelOrderReasonNotHome.
  ///
  /// In en, this message translates to:
  /// **'I won\'t be at home'**
  String get cancelOrderReasonNotHome;

  /// No description provided for @cancelOrderReasonMistake.
  ///
  /// In en, this message translates to:
  /// **'I booked by mistake'**
  String get cancelOrderReasonMistake;

  /// No description provided for @cancelOrderReasonTime.
  ///
  /// In en, this message translates to:
  /// **'The time doesn\'t suit me'**
  String get cancelOrderReasonTime;

  /// No description provided for @cancelOrderReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get cancelOrderReasonOther;

  /// No description provided for @cancelOrderErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Nothing was cancelled. Check your connection and try again.'**
  String get cancelOrderErrorOffline;

  /// No description provided for @cancelOrderErrorPickedUp.
  ///
  /// In en, this message translates to:
  /// **'Your clothes have already been picked up, so this order can no longer be cancelled. Call us if you need help.'**
  String get cancelOrderErrorPickedUp;

  /// No description provided for @cancelOrderErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t cancel the order. Please try again.'**
  String get cancelOrderErrorGeneric;

  /// No description provided for @cancelOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order?'**
  String get cancelOrderTitle;

  /// No description provided for @cancelOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us why (optional). It helps us improve.'**
  String get cancelOrderSubtitle;

  /// No description provided for @cancelOrderPaidNote.
  ///
  /// In en, this message translates to:
  /// **'You paid {amount} online. After cancellation, contact support to confirm the refund status.'**
  String cancelOrderPaidNote(String amount);

  /// No description provided for @cancelOrderNothingCharged.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been charged, so there\'s nothing to refund.'**
  String get cancelOrderNothingCharged;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get cancelOrderConfirm;

  /// No description provided for @cancelOrderKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get cancelOrderKeep;

  /// Cancel sheet: offered when the reason is not being home or the time not suiting; opens the change-time screen instead of cancelling.
  ///
  /// In en, this message translates to:
  /// **'Change the time instead'**
  String get cancelOrderRescheduleInstead;

  /// No description provided for @payDueCashOk.
  ///
  /// In en, this message translates to:
  /// **'OK. Pay {amount} after delivery, in cash or by UPI.'**
  String payDueCashOk(String amount);

  /// No description provided for @payDueErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Please try again.'**
  String get payDueErrorOffline;

  /// No description provided for @payDueErrorCash.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch to pay after delivery. Please try again.'**
  String get payDueErrorCash;

  /// Sheet title; the order number is shown in the order-ID style.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} for {orderNumber}'**
  String payDueTitle(String amount, String orderNumber);

  /// No description provided for @payDueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{pieces}. Delivery {when}.'**
  String payDueSubtitle(String pieces, String when);

  /// No description provided for @payDueOnlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay online now'**
  String get payDueOnlineTitle;

  /// No description provided for @payDueOnlineBody.
  ///
  /// In en, this message translates to:
  /// **'UPI, cards and netbanking'**
  String get payDueOnlineBody;

  /// No description provided for @payDueCashTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay after delivery (cash or UPI)'**
  String get payDueCashTitle;

  /// No description provided for @payDueCashBody.
  ///
  /// In en, this message translates to:
  /// **'Pay our team when the clothes come back'**
  String get payDueCashBody;

  /// No description provided for @payDuePayOnline.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String payDuePayOnline(String amount);

  /// No description provided for @payDuePayCash.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} after delivery'**
  String payDuePayCash(String amount);

  /// Razorpay is a brand name; keep it in English.
  ///
  /// In en, this message translates to:
  /// **'Secure payment by Razorpay'**
  String get payDueSecure;

  /// No description provided for @payDueCashNote.
  ///
  /// In en, this message translates to:
  /// **'You pay when your clothes are delivered, in cash or by UPI'**
  String get payDueCashNote;

  /// Price unit after a rate: ₹15 per piece.
  ///
  /// In en, this message translates to:
  /// **'per piece'**
  String get quantitiesPerPiece;

  /// Price unit after a rate.
  ///
  /// In en, this message translates to:
  /// **'per pair'**
  String get quantitiesPerPair;

  /// Price unit after a rate.
  ///
  /// In en, this message translates to:
  /// **'per set'**
  String get quantitiesPerSet;

  /// Price unit after a rate; weight is rounded to whole kilos.
  ///
  /// In en, this message translates to:
  /// **'per kg (whole kg increments)'**
  String get quantitiesPerKg;

  /// Price unit after a rate, for an unknown unit.
  ///
  /// In en, this message translates to:
  /// **'per unit'**
  String get quantitiesPerUnit;

  /// Number of pieces. quantity is the number as text; count picks the form.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{quantity} item} other{{quantity} items}}'**
  String quantitiesItems(int count, String quantity);

  /// Number of pairs. quantity is the number as text.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{quantity} pair} other{{quantity} pairs}}'**
  String quantitiesPairs(int count, String quantity);

  /// Number of sets. quantity is the number as text.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{quantity} set} other{{quantity} sets}}'**
  String quantitiesSets(int count, String quantity);

  /// Weight: 3 kg, 2.5 kg.
  ///
  /// In en, this message translates to:
  /// **'{quantity} kg'**
  String quantitiesKg(String quantity);

  /// Count of an unknown unit.
  ///
  /// In en, this message translates to:
  /// **'{quantity} units'**
  String quantitiesUnits(String quantity);

  /// Order status chip.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get orderStatusBooked;

  /// Order status: our pickup team is assigned to the order.
  ///
  /// In en, this message translates to:
  /// **'Team assigned'**
  String get orderStatusPartnerAssigned;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get orderStatusPickedUp;

  /// Order status: clothes are being washed/ironed.
  ///
  /// In en, this message translates to:
  /// **'Being cleaned'**
  String get orderStatusBeingCleaned;

  /// Order status: checked by hand, ready for delivery.
  ///
  /// In en, this message translates to:
  /// **'Checked and ready'**
  String get orderStatusCheckedAndReady;

  /// Order status: our delivery team is assigned.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery soon'**
  String get orderStatusOutForDeliverySoon;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get orderStatusOutForDelivery;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderStatusDelivered;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderStatusCancelled;

  /// Order status the app does not know yet.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get orderStatusUpdating;

  /// Status chip: the pickup window passed and nothing was collected.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup'**
  String get orderMissedLabel;

  /// Home card headline for a missed pickup that can be moved.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup · pick a new time'**
  String get orderMissedHeadlinePickNewTime;

  /// Home card headline for a missed pickup that cannot be moved.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup · contact us'**
  String get orderMissedHeadlineContactUs;

  /// Button on a missed pickup card.
  ///
  /// In en, this message translates to:
  /// **'Pick a new time'**
  String get orderMissedPickNewTime;

  /// Button on an active order card: open the order.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get orderMissedTrack;

  /// Pickup slot name.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get slotsMorning;

  /// Pickup slot name.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get slotsAfternoon;

  /// Pickup slot name.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get slotsEvening;

  /// Pickup slot name when the app does not know it.
  ///
  /// In en, this message translates to:
  /// **'Slot'**
  String get slotsSlot;

  /// Lower-case "today" used in the middle of a sentence ("Pickup today, 4 – 8 PM").
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get slotsTodayInSentence;

  /// Lower-case "tomorrow" used in the middle of a sentence.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get slotsTomorrowInSentence;

  /// How a finished order was paid.
  ///
  /// In en, this message translates to:
  /// **'Paid online and in cash'**
  String get orderTextPaidOnlineAndCash;

  /// How a finished order was paid.
  ///
  /// In en, this message translates to:
  /// **'Paid in cash'**
  String get orderTextPaidInCash;

  /// How a finished order was paid.
  ///
  /// In en, this message translates to:
  /// **'Paid online'**
  String get orderTextPaidOnline;

  /// A paid order with no payment record to say how.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get orderTextPaymentReceived;

  /// Where a refund goes: back to the online payment.
  ///
  /// In en, this message translates to:
  /// **'Original online payment'**
  String get orderTextRefundMethodOnline;

  /// Where a refund goes.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get orderTextRefundMethodCash;

  /// Where a refund goes.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get orderTextRefundMethodBank;

  /// Where a refund goes, when unknown.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get orderTextRefundMethodOther;

  /// Refund row status.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get orderTextRefundPending;

  /// Refund row status.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get orderTextRefundCompleted;

  /// Refund row status.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get orderTextRefundFailed;

  /// Refund row status the app does not know.
  ///
  /// In en, this message translates to:
  /// **'Confirm with support'**
  String get orderTextRefundUnknown;

  /// amount is money like ₹120.
  ///
  /// In en, this message translates to:
  /// **'{amount} has no confirmed refund. Contact support for the current status.'**
  String orderTextRefundGap(String amount);

  /// Sentence in a refund summary. amount is money like ₹120.
  ///
  /// In en, this message translates to:
  /// **'{amount} refunded.'**
  String orderTextRefundedSentence(String amount);

  /// Sentence in a refund summary.
  ///
  /// In en, this message translates to:
  /// **'{amount} refund pending.'**
  String orderTextRefundPendingSentence(String amount);

  /// Money note on a cancelled order that was never paid.
  ///
  /// In en, this message translates to:
  /// **'Nothing charged'**
  String get orderTextNothingCharged;

  /// Money note on a cancelled order: our team had already travelled.
  ///
  /// In en, this message translates to:
  /// **'Travel charge kept'**
  String get orderTextTravelChargeKept;

  /// Short money note on an order card.
  ///
  /// In en, this message translates to:
  /// **'{amount} refunded'**
  String orderTextRefunded(String amount);

  /// Short money note on an order card.
  ///
  /// In en, this message translates to:
  /// **'Refund pending'**
  String get orderTextRefundPendingShort;

  /// Short money note: amount still to pay.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String orderTextDue(String amount);

  /// Short money note.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderTextPaid;

  /// Order timeline step 1.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get orderTimelineBooked;

  /// Order timeline step 2.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get orderTimelinePickedUp;

  /// Order timeline step 3.
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get orderTimelineCleaning;

  /// Order timeline step 4.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get orderTimelineOutForDelivery;

  /// Order timeline step 5.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderTimelineDelivered;

  /// day is like "Wed 4 Nov".
  ///
  /// In en, this message translates to:
  /// **'Pickup missed on {day}'**
  String orderTimelinePickupMissedOn(String day);

  /// time is like "Thu 1 Oct, 9:12 AM".
  ///
  /// In en, this message translates to:
  /// **'Scheduling your pickup since {time}'**
  String orderTimelineLookingSince(String time);

  /// No description provided for @orderTimelineFindingPartner.
  ///
  /// In en, this message translates to:
  /// **'Scheduling your pickup'**
  String get orderTimelineFindingPartner;

  /// Timeline note: our team is assigned to the order.
  ///
  /// In en, this message translates to:
  /// **'Team assigned'**
  String get orderTimelinePartnerAssigned;

  /// pieces is like "17 items".
  ///
  /// In en, this message translates to:
  /// **'{pieces} counted'**
  String orderTimelineCounted(String pieces);

  /// No description provided for @orderTimelineBeingCleaned.
  ///
  /// In en, this message translates to:
  /// **'Being cleaned'**
  String get orderTimelineBeingCleaned;

  /// No description provided for @orderTimelineCheckedReady.
  ///
  /// In en, this message translates to:
  /// **'Checked by hand · ready for delivery'**
  String get orderTimelineCheckedReady;

  /// time is like "Thu 1 Oct, 9:12 AM".
  ///
  /// In en, this message translates to:
  /// **'Checked by hand {time}'**
  String orderTimelineCheckedAt(String time);

  /// Timeline note: our team is on the way.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get orderTimelineOnTheWay;

  /// time is a clock time like "9:12 AM".
  ///
  /// In en, this message translates to:
  /// **'Our team left at {time}'**
  String orderTimelineYourPartnerLeftAt(String time);

  /// name is the team member's first name; time like "9:12 AM".
  ///
  /// In en, this message translates to:
  /// **'{name} left at {time}'**
  String orderTimelineNamedPartnerLeftAt(String name, String time);

  /// day is like "Wed 4 Nov".
  ///
  /// In en, this message translates to:
  /// **'We missed your pickup on {day}.'**
  String orderTimelineNowMissed(String day);

  /// No description provided for @orderTimelineNowStillFinding.
  ///
  /// In en, this message translates to:
  /// **'We\'re still arranging your pickup.'**
  String get orderTimelineNowStillFinding;

  /// No description provided for @orderTimelineNowLiningUp.
  ///
  /// In en, this message translates to:
  /// **'We\'re lining up your pickup.'**
  String get orderTimelineNowLiningUp;

  /// No description provided for @orderTimelineNowPartnerOnWay.
  ///
  /// In en, this message translates to:
  /// **'Our team is on the way to collect your clothes.'**
  String get orderTimelineNowPartnerOnWay;

  /// No description provided for @orderTimelineNowToWorkshop.
  ///
  /// In en, this message translates to:
  /// **'Your clothes are on their way to our workshop.'**
  String get orderTimelineNowToWorkshop;

  /// No description provided for @orderTimelineNowBeingWashed.
  ///
  /// In en, this message translates to:
  /// **'Your clothes are being washed, ironed and cared for.'**
  String get orderTimelineNowBeingWashed;

  /// No description provided for @orderTimelineNowCheckedPacked.
  ///
  /// In en, this message translates to:
  /// **'Every piece has been checked by hand and packed.'**
  String get orderTimelineNowCheckedPacked;

  /// No description provided for @orderTimelineNowBringingBack.
  ///
  /// In en, this message translates to:
  /// **'Our team will bring your clothes back soon.'**
  String get orderTimelineNowBringingBack;

  /// No description provided for @orderTimelineNowOnWayBack.
  ///
  /// In en, this message translates to:
  /// **'Your clothes are on their way back to you.'**
  String get orderTimelineNowOnWayBack;

  /// No description provided for @orderTimelineNowDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered: fresh clothes, ready to wear.'**
  String get orderTimelineNowDelivered;

  /// No description provided for @orderTimelineNowCancelled.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled.'**
  String get orderTimelineNowCancelled;

  /// No description provided for @orderTimelineNowUpdating.
  ///
  /// In en, this message translates to:
  /// **'We\'re updating this order.'**
  String get orderTimelineNowUpdating;

  /// Chip on the customer's main saved address.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get addressCardDefault;

  /// Chip on an address outside the service area.
  ///
  /// In en, this message translates to:
  /// **'Not in our area yet'**
  String get addressCardNotInArea;

  /// Pencil button. label is the address name the customer gave, e.g. Home.
  ///
  /// In en, this message translates to:
  /// **'Edit {label} address'**
  String addressCardEditTooltip(String label);

  /// Pieces in the basket, on the bar at the bottom.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String cartBarItemCount(int count);

  /// Button on the basket bar.
  ///
  /// In en, this message translates to:
  /// **'Review basket'**
  String get cartBarReviewBasket;

  /// Placeholder in an empty picker field.
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get idSelectFieldChooseOne;

  /// Screen reader label of the Add button. name is the item, e.g. Shirt.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String itemStepperAddName(String name);

  /// Screen reader label of the quantity control.
  ///
  /// In en, this message translates to:
  /// **'{name}, {quantity} in basket'**
  String itemStepperInBasket(String name, int quantity);

  /// Screen reader label of the minus button.
  ///
  /// In en, this message translates to:
  /// **'Remove one {name}'**
  String itemStepperRemoveOne(String name);

  /// Screen reader label of the plus button.
  ///
  /// In en, this message translates to:
  /// **'Add one {name}'**
  String itemStepperAddOne(String name);

  /// Summary line of a cancelled order card, before the date.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderCardCancelled;

  /// Summary line of an order cancelled before pickup, before the date.
  ///
  /// In en, this message translates to:
  /// **'Cancelled before pickup'**
  String get orderCardCancelledBeforePickup;

  /// Order card action for a missed pickup.
  ///
  /// In en, this message translates to:
  /// **'Pick a new time'**
  String get orderCardPickNewTime;

  /// Order card action.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get orderCardPayNow;

  /// Order card action on a finished order.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get orderCardDetails;

  /// Order card action on an active order.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get orderCardTrack;

  /// Label above the pickup date on an order card.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get orderCardPickedUp;

  /// Label above the pickup date on an order card.
  ///
  /// In en, this message translates to:
  /// **'Pickup missed'**
  String get orderCardPickupMissed;

  /// Label above the pickup date on an order card.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get orderCardPickup;

  /// Label above the delivery date on an order card.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get orderCardDelivery;

  /// Delivery date of a missed pickup.
  ///
  /// In en, this message translates to:
  /// **'After the new pickup'**
  String get orderCardAfterNewPickup;

  /// Label above a delivery window that has passed.
  ///
  /// In en, this message translates to:
  /// **'Delivery estimate missed'**
  String get orderCardDeliveryEstimateMissed;

  /// Order card action: same items in a new basket.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get orderCardBookAgain;

  /// Payment chip on an order card.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderCardPaid;

  /// Payment chip. amount is money like ₹180.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String orderCardDue(String amount);

  /// Payment chip on a cash order.
  ///
  /// In en, this message translates to:
  /// **'Pay after delivery'**
  String get orderCardPayAtDelivery;

  /// Screen reader label of the timeline when all steps are done.
  ///
  /// In en, this message translates to:
  /// **'Order progress, complete'**
  String get orderTimelineProgressComplete;

  /// Screen reader label of the timeline. title is the step name.
  ///
  /// In en, this message translates to:
  /// **'Order progress, step {step} of {total}: {title}'**
  String orderTimelineProgressStep(int step, int total, String title);

  /// Under a future timeline step. when is like "Sat 3 Oct, 4 – 8 PM".
  ///
  /// In en, this message translates to:
  /// **'Estimated · {when}'**
  String orderTimelineEstimated(String when);

  /// Screen reader label of the OTP boxes.
  ///
  /// In en, this message translates to:
  /// **'Verification code, {count} digits'**
  String otpInputLabel(int count);

  /// Above two links: Terms of service, Privacy policy.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our'**
  String get policyLinksAgree;

  /// Link to the terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get policyLinksTerms;

  /// Link to the privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get policyLinksPrivacy;

  /// Screen reader label of a row's change button. thing is the row label in lower case, e.g. "address".
  ///
  /// In en, this message translates to:
  /// **'Change {thing}'**
  String reviewRowChange(String thing);

  /// Screen reader label of today's date chip. date is like "Sat 3 Oct".
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String slotPickerTodayDate(String date);

  /// After the hours of a time window that cannot be booked.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get slotPickerClosed;

  /// Screen reader label of the logo with its tagline. Keep IronDost in English.
  ///
  /// In en, this message translates to:
  /// **'IronDost. Wash, iron, deliver.'**
  String get surfacesLogoTagline;

  /// Screen reader label of a busy button. label is the button text.
  ///
  /// In en, this message translates to:
  /// **'{label}, loading'**
  String idButtonLoading(String label);

  /// Problem type a customer can report.
  ///
  /// In en, this message translates to:
  /// **'Late delivery'**
  String get issuesLateDelivery;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Missed pickup'**
  String get issuesMissedPickup;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Damaged garment'**
  String get issuesDamaged;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Missing garment'**
  String get issuesMissing;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Cleaning or ironing quality'**
  String get issuesQuality;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Bill or payment'**
  String get issuesBilling;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Pickup or delivery team'**
  String get issuesPartner;

  /// Problem type.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get issuesOther;

  /// Status of a problem report.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get issuesStatusOpen;

  /// Status of a problem report.
  ///
  /// In en, this message translates to:
  /// **'Seen by our team'**
  String get issuesStatusSeen;

  /// Status of a problem report.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get issuesStatusResolved;

  /// Status of a problem report the team declined.
  ///
  /// In en, this message translates to:
  /// **'Closed with an explanation'**
  String get issuesStatusRejected;

  /// Status of a problem report the app does not know.
  ///
  /// In en, this message translates to:
  /// **'Check with support'**
  String get issuesStatusUnknown;

  /// "Your reports" is the name of a screen.
  ///
  /// In en, this message translates to:
  /// **'Your last report may have been sent. Retry the same report to confirm it, or check Your reports.'**
  String get issueScreensMaybeSent;

  /// No description provided for @issueScreensCouldNotOpenPhotos.
  ///
  /// In en, this message translates to:
  /// **'Could not open photos. You can still send a report without a photo.'**
  String get issueScreensCouldNotOpenPhotos;

  /// No description provided for @issueScreensPhotoTooBig.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo smaller than 8 MB.'**
  String get issueScreensPhotoTooBig;

  /// percent is 0–100.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo {percent}%'**
  String issueScreensUploadingPercent(int percent);

  /// No description provided for @issueScreensUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo…'**
  String get issueScreensUploading;

  /// No description provided for @issueScreensUploadStopped.
  ///
  /// In en, this message translates to:
  /// **'Photo upload stopped. Retry or remove the pending photo before sending.'**
  String get issueScreensUploadStopped;

  /// Field error.
  ///
  /// In en, this message translates to:
  /// **'Choose a problem type.'**
  String get issueScreensChooseType;

  /// Field error.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem.'**
  String get issueScreensDescribe;

  /// No description provided for @issueScreensNeedsCorrection.
  ///
  /// In en, this message translates to:
  /// **'The report needs a correction. Your draft is kept.'**
  String get issueScreensNeedsCorrection;

  /// No description provided for @issueScreensCouldNotConfirm.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm this report. Retry sends the same details without creating a duplicate. You can also check Your reports.'**
  String get issueScreensCouldNotConfirm;

  /// Screen title.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get issueScreensReportTitle;

  /// No description provided for @issueScreensOrderLoadTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this order'**
  String get issueScreensOrderLoadTitle;

  /// No description provided for @issueScreensOrderLoadBody.
  ///
  /// In en, this message translates to:
  /// **'Try again before sending a report.'**
  String get issueScreensOrderLoadBody;

  /// Heading of the report form.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened'**
  String get issueScreensTellUs;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Problem type'**
  String get issueScreensProblemType;

  /// Title of the sheet listing problem types.
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get issueScreensWhatWentWrong;

  /// Field label for the description.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get issueScreensWhatHappened;

  /// No description provided for @issueScreensWhatHappenedHelp.
  ///
  /// In en, this message translates to:
  /// **'Include the garment and any details that help us check.'**
  String get issueScreensWhatHappenedHelp;

  /// No description provided for @issueScreensPhotosLabel.
  ///
  /// In en, this message translates to:
  /// **'Photos (optional, up to 5)'**
  String get issueScreensPhotosLabel;

  /// Screen reader label of a photo thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Selected garment photo'**
  String get issueScreensSelectedPhoto;

  /// number counts from 1.
  ///
  /// In en, this message translates to:
  /// **'Uploaded photo {number}'**
  String issueScreensUploadedPhoto(int number);

  /// Button tooltip. number counts from 1.
  ///
  /// In en, this message translates to:
  /// **'Remove uploaded photo {number}'**
  String issueScreensRemoveUploadedPhoto(int number);

  /// fileName is the photo file name.
  ///
  /// In en, this message translates to:
  /// **'Pending photo: {fileName}'**
  String issueScreensPendingPhoto(String fileName);

  /// Button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove pending photo'**
  String get issueScreensRemovePendingPhoto;

  /// No description provided for @issueScreensAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get issueScreensAddPhotos;

  /// No description provided for @issueScreensStopUpload.
  ///
  /// In en, this message translates to:
  /// **'Stop upload'**
  String get issueScreensStopUpload;

  /// No description provided for @issueScreensRetryUpload.
  ///
  /// In en, this message translates to:
  /// **'Retry photo upload'**
  String get issueScreensRetryUpload;

  /// "Your reports" is the name of a screen.
  ///
  /// In en, this message translates to:
  /// **'You can follow replies and the status under Your reports.'**
  String get issueScreensFollowReplies;

  /// No description provided for @issueScreensPendingBlocksSend.
  ///
  /// In en, this message translates to:
  /// **'Upload or remove pending photos to send.'**
  String get issueScreensPendingBlocksSend;

  /// No description provided for @issueScreensSendReport.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get issueScreensSendReport;

  /// No description provided for @issueScreensRetrySameReport.
  ///
  /// In en, this message translates to:
  /// **'Retry same report'**
  String get issueScreensRetrySameReport;

  /// Screen title: the problems the customer reported.
  ///
  /// In en, this message translates to:
  /// **'Your reports'**
  String get issueScreensYourReports;

  /// No description provided for @issueScreensReportsLoadTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load reports'**
  String get issueScreensReportsLoadTitle;

  /// No description provided for @issueScreensNoReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'No reports yet'**
  String get issueScreensNoReportsTitle;

  /// "Report a problem" is a button name on the order.
  ///
  /// In en, this message translates to:
  /// **'Open an order and choose Report a problem if you need help with it.'**
  String get issueScreensNoReportsBody;

  /// Fallback name of a report with an unknown problem type.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get issueScreensReport;

  /// Button: previous page of reports.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get issueScreensPrevious;

  /// Button: next page of reports.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get issueScreensNext;

  /// No description provided for @issueScreensReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send your reply. Your text is kept. Try again.'**
  String get issueScreensReplyFailed;

  /// Screen title.
  ///
  /// In en, this message translates to:
  /// **'Report details'**
  String get issueScreensReportDetails;

  /// No description provided for @issueScreensReportLoadTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this report'**
  String get issueScreensReportLoadTitle;

  /// No description provided for @issueScreensReportLoadBody.
  ///
  /// In en, this message translates to:
  /// **'It may be unavailable or your connection may be offline.'**
  String get issueScreensReportLoadBody;

  /// id is the report's reference.
  ///
  /// In en, this message translates to:
  /// **'Report {id}'**
  String issueScreensReportId(String id);

  /// time is like "Thu 1 Oct, 9:12 AM".
  ///
  /// In en, this message translates to:
  /// **'First response target: {time}'**
  String issueScreensFirstResponse(String time);

  /// Screen reader label of a photo on a report.
  ///
  /// In en, this message translates to:
  /// **'Garment evidence photo'**
  String get issueScreensEvidencePhoto;

  /// No description provided for @issueScreensPhotoLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo could not load. Pull to refresh or try again later.'**
  String get issueScreensPhotoLoadFailed;

  /// No description provided for @issueScreensNoReplies.
  ///
  /// In en, this message translates to:
  /// **'No replies yet. Your report is saved.'**
  String get issueScreensNoReplies;

  /// Sender of a staff message. Keep IronDost in English.
  ///
  /// In en, this message translates to:
  /// **'IronDost team'**
  String get issueScreensTeam;

  /// Sender of the customer's own message.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get issueScreensYou;

  /// note is written by staff.
  ///
  /// In en, this message translates to:
  /// **'Resolution: {note}'**
  String issueScreensResolution(String note);

  /// amount is money like ₹120.
  ///
  /// In en, this message translates to:
  /// **'Agreed remedy: {amount}. Any refund shows under Refunds on the order.'**
  String issueScreensRemedy(String amount);

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Reply to the team'**
  String get issueScreensReplyLabel;

  /// No description provided for @issueScreensSendReply.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get issueScreensSendReply;

  /// No description provided for @issueScreensRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh report'**
  String get issueScreensRefresh;

  /// No description provided for @supportNoPhoneApp.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the phone app'**
  String get supportNoPhoneApp;

  /// No description provided for @supportNoEmailApp.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the email app'**
  String get supportNoEmailApp;

  /// Keep WhatsApp in English.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open WhatsApp'**
  String get supportNoWhatsapp;

  /// No description provided for @supportCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Copy the contact and use another app, or try the other support channel.'**
  String get supportCopyHint;

  /// Button: copies the phone number or email address.
  ///
  /// In en, this message translates to:
  /// **'Copy contact'**
  String get supportCopyContact;

  /// Snackbar after copying.
  ///
  /// In en, this message translates to:
  /// **'Contact copied'**
  String get supportContactCopied;

  /// No description provided for @supportEmailSupport.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get supportEmailSupport;

  /// No description provided for @supportCallSupport.
  ///
  /// In en, this message translates to:
  /// **'Call support'**
  String get supportCallSupport;

  /// Android notification channel name, shown in the phone's settings.
  ///
  /// In en, this message translates to:
  /// **'Order updates'**
  String get notificationChannelsOrderUpdates;

  /// Android notification channel description, shown in the phone's settings.
  ///
  /// In en, this message translates to:
  /// **'Pickup, ironing, delivery and payment updates for your orders.'**
  String get notificationChannelsOrderUpdatesDescription;

  /// Android notification channel name.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get notificationChannelsOffers;

  /// Android notification channel description. Keep IronDost in English.
  ///
  /// In en, this message translates to:
  /// **'Discounts and offers from IronDost.'**
  String get notificationChannelsOffersDescription;

  /// Heading of the screen asking to allow notifications.
  ///
  /// In en, this message translates to:
  /// **'Know when we\'re at your door'**
  String get notificationPermissionTitle;

  /// No description provided for @notificationPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Get pickup, delivery and order updates. Notifications may also include available offers. You can turn them off in your device settings.'**
  String get notificationPermissionBody;

  /// No description provided for @notificationPermissionTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notificationPermissionTurnOn;

  /// No description provided for @notificationPermissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notificationPermissionNotNow;

  /// Header of an example notification. Keep IronDost in English.
  ///
  /// In en, this message translates to:
  /// **'IronDost · now'**
  String get notificationPermissionPreviewApp;

  /// Text of an example notification.
  ///
  /// In en, this message translates to:
  /// **'Our team is on the way to collect your clothes.'**
  String get notificationPermissionPreviewBody;

  /// Bottom tab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get appShellHome;

  /// Bottom tab.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get appShellOrders;

  /// Bottom tab.
  ///
  /// In en, this message translates to:
  /// **'Basket'**
  String get appShellBasket;

  /// Bottom tab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get appShellProfile;

  /// Screen reader label of a bottom tab with a count badge. tab is the tab name.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{tab}, 1 item} other{{tab}, {count} items}}'**
  String appShellTabWithBadge(String tab, int count);

  /// Action on the banner for a notification that arrives while the app is open.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get appShellView;

  /// No description provided for @offlineBannerMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Some things may be out of date.'**
  String get offlineBannerMessage;

  /// Short button on the offline banner.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get offlineBannerRetry;

  /// No description provided for @systemScreensGettingReady.
  ///
  /// In en, this message translates to:
  /// **'Getting things ready. The first open can take a minute.'**
  String get systemScreensGettingReady;

  /// No description provided for @systemScreensOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get systemScreensOfflineTitle;

  /// No description provided for @systemScreensOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Check your Wi-Fi or mobile data, then try again.'**
  String get systemScreensOfflineBody;

  /// No description provided for @systemScreensDownTitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll be right back'**
  String get systemScreensDownTitle;

  /// No description provided for @systemScreensDownBody.
  ///
  /// In en, this message translates to:
  /// **'IronDost isn\'t responding right now. We can\'t check your order status. Please try again in a few minutes.'**
  String get systemScreensDownBody;

  /// phone is the support number, e.g. 79934 34932.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String systemScreensCall(String phone);

  /// No description provided for @systemScreensUpdateLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the update link. Contact support for help updating.'**
  String get systemScreensUpdateLinkFailed;

  /// No description provided for @systemScreensUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update to continue'**
  String get systemScreensUpdateTitle;

  /// No description provided for @systemScreensUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'This version of IronDost is no longer supported. Install the latest version to continue.'**
  String get systemScreensUpdateBody;

  /// No description provided for @systemScreensUpdateLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The update link is unavailable. Contact support for help.'**
  String get systemScreensUpdateLinkUnavailable;

  /// App version numbers, e.g. 2.1.0.
  ///
  /// In en, this message translates to:
  /// **'You have {installed} · Latest is {latest}'**
  String systemScreensVersions(String installed, String latest);

  /// No description provided for @systemScreensUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get systemScreensUpdateNow;

  /// No description provided for @systemScreensContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get systemScreensContactSupport;

  /// No description provided for @systemScreensPausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is paused'**
  String get systemScreensPausedTitle;

  /// No description provided for @systemScreensPausedBody.
  ///
  /// In en, this message translates to:
  /// **'You can\'t book pickups right now. Call or email us and we\'ll sort it out.'**
  String get systemScreensPausedBody;

  /// No description provided for @systemScreensEmailSupport.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get systemScreensEmailSupport;

  /// No description provided for @systemScreensLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get systemScreensLogOut;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Wash & Fold'**
  String get homeScreenWashFold;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Dry Cleaning'**
  String get homeScreenDryCleaning;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Wash & Iron'**
  String get homeScreenWashIron;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Blankets & curtains'**
  String get homeScreenHomeBulky;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Quilts, sofa covers, soft toys'**
  String get homeScreenQuiltsSofa;

  /// No description provided for @homeScreenShirtsKurtas.
  ///
  /// In en, this message translates to:
  /// **'Shirts, trousers, kurtas'**
  String get homeScreenShirtsKurtas;

  /// No description provided for @homeScreenEverydayClothes.
  ///
  /// In en, this message translates to:
  /// **'Everyday clothes, towels'**
  String get homeScreenEverydayClothes;

  /// No description provided for @homeScreenShirtsSarees.
  ///
  /// In en, this message translates to:
  /// **'Shirts, sarees, trousers'**
  String get homeScreenShirtsSarees;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Sarees, suits, sherwanis'**
  String get homeScreenSareesSuits;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Washed and ironed'**
  String get homeScreenWashedIroned;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'Washed and folded'**
  String get homeScreenWashedFolded;

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String homeScreenFromPrice(String price);

  /// Home service tile text (Wash & Fold and Dry Cleaning lead).
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Back tomorrow} other{Back in {days} days}}'**
  String homeScreenBackInDays(int days);

  /// Switch on the schedule step: book the order as Express (next day) for an extra charge.
  ///
  /// In en, this message translates to:
  /// **'Express · back the next day · +{percent}%'**
  String scheduleExpressTitle(int percent);

  /// Under the Express switch: how soon it comes back and what it costs.
  ///
  /// In en, this message translates to:
  /// **'Delivery from {hours} hours after pickup. The Express charge is {percent}% of your items, at least {minFee}.'**
  String scheduleExpressBody(int hours, int percent, String minFee);

  /// Bill line: the extra charge for an Express (next day) order.
  ///
  /// In en, this message translates to:
  /// **'Express charge'**
  String get quoteBillExpressCharge;

  /// Order bill line: the extra charge for an Express (next day) order.
  ///
  /// In en, this message translates to:
  /// **'Express charge'**
  String get orderBillExpressCharge;

  /// Price request line: the Express charge on the proposed total.
  ///
  /// In en, this message translates to:
  /// **'Express charge'**
  String get priceApprovalExpressCharge;

  /// Badge on an Express (next day) order.
  ///
  /// In en, this message translates to:
  /// **'Express'**
  String get orderExpressBadge;

  /// Screen reader label of the Express badge.
  ///
  /// In en, this message translates to:
  /// **'Express order, back the next day'**
  String get orderExpressBadgeSemantics;

  /// Order detail card heading above the customer's 4-digit delivery code, shown once the order is ready to come back.
  ///
  /// In en, this message translates to:
  /// **'Delivery code'**
  String get deliveryCodeTitle;

  /// Under the delivery code: our team enters this code to finish the delivery.
  ///
  /// In en, this message translates to:
  /// **'Share it with our team at the door.'**
  String get deliveryCodeHint;

  /// Screen reader label of the delivery code card; digits are read one by one.
  ///
  /// In en, this message translates to:
  /// **'Delivery code {digits}. Share it with our team at the door.'**
  String deliveryCodeSemantics(String digits);

  /// One line on the Home active-order card while the order is on its way back.
  ///
  /// In en, this message translates to:
  /// **'Delivery code {code} · share it at the door'**
  String deliveryCodeCompact(String code);

  /// Heading of the card on a delivered order with the photo our team took at handover. time: '7:42 PM' or 'Sat 3 Oct, 7:42 PM'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delivery photo} other{Delivery photos}} · {time}'**
  String deliveryPhotoHeadline(int count, String time);

  /// Under the delivery photo heading.
  ///
  /// In en, this message translates to:
  /// **'Taken by our team when handing over your clothes.'**
  String get deliveryPhotoHint;

  /// Screen-reader label of a photo our team took at handover.
  ///
  /// In en, this message translates to:
  /// **'Delivery photo {index} of {total}'**
  String deliveryPhotoLabel(int index, int total);

  /// Heading of the dismissible Home card shown when a newer app version is available in the store.
  ///
  /// In en, this message translates to:
  /// **'A new version is ready'**
  String get updatePromptTitle;

  /// Default body on the Home update card when the server does not send a custom message. Keep IronDost in English.
  ///
  /// In en, this message translates to:
  /// **'Update IronDost for the latest fixes and features.'**
  String get updatePromptBody;

  /// Primary button on the Home update card that opens the app store.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updatePromptAction;

  /// Screen-reader label and tooltip for the close button on the Home update card.
  ///
  /// In en, this message translates to:
  /// **'Dismiss update notice'**
  String get updatePromptDismiss;

  /// Shown beside the installed app version on the Account tab when a newer version is in the store.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get accountUpdateAvailable;

  /// Basket section header above the pickup and delivery time pickers.
  ///
  /// In en, this message translates to:
  /// **'Pickup and delivery'**
  String get basketScreenWhen;

  /// Basket footer button, step 1 of 2.
  ///
  /// In en, this message translates to:
  /// **'Continue to checkout'**
  String get basketScreenContinueCheckout;

  /// Muted line above the checkout button while no address is saved.
  ///
  /// In en, this message translates to:
  /// **'Add your pickup address to continue'**
  String get checkoutScreenAddAddressHint;

  /// Muted line above the basket button until a pickup time is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a pickup time to continue'**
  String get basketScreenPickTimeHint;

  /// Small caption under the basket and checkout titles.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String bookingStepOf(int step, int total);

  /// Banner on Home, Orders and the order: money still to pay after delivery.
  ///
  /// In en, this message translates to:
  /// **'{amount} is due for order {orderNumber}'**
  String duesBannerOne(String amount, String orderNumber);

  /// Banner when more than one delivered order is unpaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} is due across {count} orders'**
  String duesBannerMany(String amount, int count);

  /// No description provided for @duesBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Please pay before booking a new pickup.'**
  String get duesBannerBody;

  /// Button on the dues banner and the booking-blocked dialog.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get duesBannerPayNow;

  /// Title of the dialog shown when a new pickup cannot be booked until dues are paid.
  ///
  /// In en, this message translates to:
  /// **'Payment due'**
  String get duesBlockTitle;

  /// Dialog and basket message when dues block booking.
  ///
  /// In en, this message translates to:
  /// **'Please pay {amount} for order {orderNumber} before booking a new pickup'**
  String duesBlockBody(String amount, String orderNumber);

  /// Label of a payment made by UPI to our team or shop.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get paymentReceiptScreenUpi;

  /// What happened to the money on an order paid by UPI.
  ///
  /// In en, this message translates to:
  /// **'Paid by UPI'**
  String get orderTextPaidByUpi;

  /// Snackbar when Sign in with Apple is not available or not configured.
  ///
  /// In en, this message translates to:
  /// **'Apple sign-in isn\'t set up in this build yet. Sign in with your mobile number.'**
  String get appleSignInUnavailable;

  /// Snackbar when Sign in with Apple fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in with Apple. Try again, or use your mobile number.'**
  String get appleSignInFailed;

  /// Sign in with Apple button on Welcome and the mobile number screen (iPhone).
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get appleSignInContinue;

  /// On the cart bar under the total while the basket is below the free-travel amount. amount = rupees, e.g. ₹40.
  ///
  /// In en, this message translates to:
  /// **'{amount} more for free travel'**
  String cartBarFreePickupShortfall(String amount);

  /// Home card title when clothes are still in the basket.
  ///
  /// In en, this message translates to:
  /// **'Your basket is waiting'**
  String get homeScreenBasketWaiting;

  /// Home card title offering the last delivered order again.
  ///
  /// In en, this message translates to:
  /// **'Book the same again'**
  String get homeScreenBookSameAgain;

  /// Button on the Book the same again card.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get homeScreenBookAgainAction;

  /// Above the quick-pick chips under the stars (praise or problems).
  ///
  /// In en, this message translates to:
  /// **'Tap any that apply'**
  String get ratingCardPickTags;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get ratingTagOnTime;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'Well pressed'**
  String get ratingTagWellPressed;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get ratingTagClean;

  /// Rating chip: the partner was friendly.
  ///
  /// In en, this message translates to:
  /// **'Friendly'**
  String get ratingTagFriendly;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get ratingTagLate;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'Stain left'**
  String get ratingTagStainLeft;

  /// Rating chip: number of pieces was wrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong count'**
  String get ratingTagWrongCount;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get ratingTagDamaged;

  /// Rating chip.
  ///
  /// In en, this message translates to:
  /// **'Still creased'**
  String get ratingTagCreased;

  /// Button under a low rating: opens WhatsApp with the order and rating typed in.
  ///
  /// In en, this message translates to:
  /// **'Tell us on WhatsApp'**
  String get ratingCardWhatsApp;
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
      <String>['en', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
