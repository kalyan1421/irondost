// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get accountTitle => 'Profile';

  @override
  String get accountNoMobile => 'No mobile number yet';

  @override
  String get accountEditProfile => 'Edit profile';

  @override
  String get accountSavedAddresses => 'Saved addresses';

  @override
  String get accountNotifications => 'Notifications';

  @override
  String accountUnreadNew(int count) {
    return '$count new';
  }

  @override
  String get accountNotificationSettings => 'Notification settings';

  @override
  String get accountOffers => 'Offers and codes';

  @override
  String get accountInvite => 'Invite friends';

  @override
  String get accountInviteValue => 'Give ₹50, get ₹50';

  @override
  String get accountReports => 'Your reports';

  @override
  String get accountHelp => 'Help and support';

  @override
  String get accountLogOut => 'Log out';

  @override
  String get accountDeleteAccount => 'Delete account';

  @override
  String get accountLogOutTitle => 'Log out of IronDost?';

  @override
  String get accountLogOutBody =>
      'You\'ll need to sign in again to see your orders, and this phone stops getting order updates.';

  @override
  String get accountStaySignedIn => 'Stay signed in';

  @override
  String get accountAddPhoneTitle => 'Add mobile number';

  @override
  String get accountAddPhoneBody => 'We call this number if needed.';

  @override
  String get accountAddPhoneSemantics =>
      'Add mobile number. We call this number if needed.';

  @override
  String get deleteAccountOffline =>
      'You\'re offline. Your account has not been deleted. Check your connection and try again.';

  @override
  String get deleteAccountFailed =>
      'Couldn\'t delete your account. It\'s still active. Please try again.';

  @override
  String get deleteAccountBlockedTitle => 'Finish your orders first';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String deleteAccountBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count orders in progress. You can delete your account once they\'re delivered or cancelled.',
      one: 'You have 1 order in progress. You can delete your account once it\'s delivered or cancelled.',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountBody =>
      'This removes your name, phone number and addresses. Past orders stay in our records without your details.';

  @override
  String get deleteAccountEverywhere =>
      'You\'ll be signed out on every device. This can\'t be undone.';

  @override
  String get deleteAccountViewOrders => 'View orders';

  @override
  String get deleteAccountConfirm => 'Delete account';

  @override
  String get deleteAccountKeep => 'Keep my account';

  @override
  String get legalContentTerms => 'Terms of service';

  @override
  String get legalContentPrivacy => 'Privacy policy';

  @override
  String get legalContentCancellation => 'Cancellation & refunds';

  @override
  String get editProfileNameError => 'Enter your name.';

  @override
  String get editProfileEmailError =>
      'Enter a valid email, like you@example.com.';

  @override
  String get editProfileSaved => 'Profile saved';

  @override
  String get accountOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get editProfileSaveFailed => 'We couldn\'t save that. Try again.';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get editProfileFullName => 'Full name';

  @override
  String get editProfileEmailLabel => 'Email (optional)';

  @override
  String get editProfileEmailHelp => 'For receipts.';

  @override
  String get editProfileSaveChanges => 'Save changes';

  @override
  String get editProfileMobileNumber => 'Mobile number';

  @override
  String get editProfileNoPhone =>
      'Not added yet. We call this number at pickup, so it is needed before you book.';

  @override
  String get editProfilePartnerCalls => 'We call this number if needed.';

  @override
  String get editProfileAddMobile => 'Add mobile number';

  @override
  String get editProfileChangeMobile => 'Change mobile number';

  @override
  String editProfileLockedSemantics(String phone) {
    return 'Mobile number, $phone, cannot be changed';
  }

  @override
  String get editProfileLockedHelp =>
      'Your number signs you in. Contact support to change it.';

  @override
  String get editProfileContactSupport => 'Contact support';

  @override
  String get helpFaqReturnQ => 'When will my clothes come back?';

  @override
  String helpFaqReturnA(int hours) {
    return 'You choose an available delivery window at checkout. Delivery slots allow at least $hours hours after pickup.';
  }

  @override
  String helpFaqReturnByService(String note) {
    return 'It depends on the service. $note You pick the delivery window at checkout.';
  }

  @override
  String get helpFaqChangeQ => 'Can I change or cancel a pickup?';

  @override
  String get helpFaqChangeA =>
      'You can change the time or cancel in the app until your clothes are picked up: open the order and tap Change pickup time (up to two times) or Cancel order. After pickup, call us.';

  @override
  String get helpFaqDamageQ => 'What if an item is damaged or missing?';

  @override
  String get helpFaqDamageA =>
      'Tell us within 48 hours of delivery. Call or email with your order number and we\'ll look into it and offer a repair, a replacement or a refund.';

  @override
  String get helpFaqRefundQ => 'How do refunds work?';

  @override
  String get helpFaqRefundA =>
      'Contact support after cancellation or to report a service issue. Approved refunds go back to your original payment method, usually within 7–14 business days.';

  @override
  String get helpTitle => 'Help and support';

  @override
  String get helpTalkToUs => 'Talk to us';

  @override
  String get helpWhatsapp => 'Chat on WhatsApp';

  @override
  String get helpWhatsappDetail => 'Usually the quickest reply';

  @override
  String get helpCallUs => 'Call us';

  @override
  String get helpEmailUs => 'Email us';

  @override
  String get helpCommonQuestions => 'Common questions';

  @override
  String get helpHowItWorks => 'How it works';

  @override
  String get helpCancellation => 'Cancellation and refunds';

  @override
  String get addressFormHome => 'Home';

  @override
  String get addressFormWork => 'Work';

  @override
  String get addressFormOther => 'Other';

  @override
  String get addressFormHouseError => 'Enter your flat or house number.';

  @override
  String get addressFormStreetError => 'Enter your street or road.';

  @override
  String get addressFormCityError => 'Enter your city.';

  @override
  String get addressFormStateError => 'Enter your state.';

  @override
  String get addressFormPincodeError => 'Enter a 6-digit PIN code.';

  @override
  String get addressFormLabelError => 'Give this address a name, like Parents.';

  @override
  String addressFormSavedTellMe(String place) {
    return 'Address saved. We\'ll get in touch when we start picking up from $place.';
  }

  @override
  String addressFormSavedTellMeFailed(String problem) {
    return 'Address saved. $problem You can ask again from Home.';
  }

  @override
  String get addressFormSaveRejected =>
      'We couldn\'t save that address. Check the details and try again.';

  @override
  String get addressFormSomethingWrong =>
      'Something went wrong. Please try again.';

  @override
  String get addressFormDeleteTitle => 'Delete this address?';

  @override
  String get addressFormDeleteBody =>
      'Past orders keep it. You can add it again any time.';

  @override
  String get addressFormDelete => 'Delete address';

  @override
  String get addressFormKeep => 'Keep address';

  @override
  String get addressFormDeleteFailed =>
      'We couldn\'t delete that address. Try again.';

  @override
  String get addressFormEditTitle => 'Edit address';

  @override
  String get addressFormDetailsTitle => 'Address details';

  @override
  String get addressFormThisArea => 'this area';

  @override
  String get addressFormHouseNo => 'Flat or house number';

  @override
  String get addressFormBuilding => 'Building or apartment (optional)';

  @override
  String get addressFormLandmark => 'Landmark (optional)';

  @override
  String get addressFormLandmarkHelp => 'Helps us find you faster.';

  @override
  String get addressFormIncomplete =>
      'We couldn\'t read the full address. Fill in what\'s missing.';

  @override
  String get addressFormStreet => 'Street or road';

  @override
  String get addressFormCity => 'City';

  @override
  String get addressFormState => 'State';

  @override
  String get addressFormPincode => 'PIN code';

  @override
  String get addressFormSaveAs => 'Save as';

  @override
  String get addressFormNameThis => 'Name this address';

  @override
  String get addressFormNameHint => 'e.g. Parents';

  @override
  String get addressFormDefault => 'Use as my default address';

  @override
  String get addressFormDefaultLocked =>
      'This is your default pickup address. Choose another default from a different address.';

  @override
  String get addressFormSaveAddress => 'Save address';

  @override
  String get addressFormPickupLocation => 'Pickup location';

  @override
  String get addressFormChange => 'Change';

  @override
  String addressFormNotHereYet(String place, String consent) {
    return 'We\'re not in $place yet. $consent';
  }

  @override
  String get addressesTitle => 'Saved addresses';

  @override
  String get addressesOffline => 'You\'re offline. Check your connection.';

  @override
  String get addressesLoadFailed => 'Couldn\'t load your addresses.';

  @override
  String get addressesAddNew => 'Add new address';

  @override
  String get addressesPickUpFrom => 'Pick up from';

  @override
  String get mapPinTitle => 'Pickup address';

  @override
  String get mapPinUseLocation => 'Use my current location';

  @override
  String get mapPinSearchPlace => 'Search for a place';

  @override
  String get mapPinSearchHint => 'Search area, street or building';

  @override
  String get mapPinFinding => 'Finding you…';

  @override
  String get mapPinWhere => 'Where should we pick up?';

  @override
  String get mapPinServiceOff => 'Location services are off on this phone.';

  @override
  String get mapPinBlocked => 'Location is blocked for IronDost in Settings.';

  @override
  String get mapPinLocationOff =>
      'Location is off, so search for your address instead.';

  @override
  String get mapPinDenied => 'IronDost can\'t see where you are.';

  @override
  String get mapPinNotFound => 'We couldn\'t find where you are.';

  @override
  String get mapPinTurnOn => 'Turn on';

  @override
  String get mapPinIntro =>
      'Search for your address or use your current location.';

  @override
  String get mapPinIntroMap =>
      'Move the map until the pin sits on your building, or search for your address.';

  @override
  String get mapPinSearchAddress => 'Search address';

  @override
  String mapPinNotHereTitle(String place) {
    return 'We\'re not in $place yet';
  }

  @override
  String get mapPinNotHereBody =>
      'We can\'t pick up from here yet. Choose another location to book a pickup. You can still save this address for later.';

  @override
  String get mapPinChangeLocation => 'Change location';

  @override
  String get mapPinTellMe => 'Tell me when you\'re here';

  @override
  String get mapPinSaveForLater => 'Save for later';

  @override
  String get mapPinMoveMap => 'Move the map so the pin sits on your building.';

  @override
  String get mapPinSearchAgain =>
      'Not the right place? Search again to change it.';

  @override
  String get mapPinConfirm => 'Confirm location';

  @override
  String get placeSearchClear => 'Clear';

  @override
  String get placeSearchIdle =>
      'Type at least 3 letters of your area, street or building.';

  @override
  String get placeSearchFailed =>
      'Couldn’t search. Check your connection and try again.';

  @override
  String get placeSearchNoMatches =>
      'No matches. Try the nearest street or landmark, then move the pin.';

  @override
  String get placeSearchUseMap => 'Choose on the map';

  @override
  String get placeSelectedLocation => 'Selected location';

  @override
  String get welcomeHeadline => 'Dry cleaning and Wash & Fold, at your door.';

  @override
  String get welcomeBody =>
      'Sarees, suits and blankets dry cleaned. Everyday clothes washed and folded. Ironing too. Picked up and delivered.';

  @override
  String get welcomeCareTitle => 'Choose your pickup and delivery times.';

  @override
  String get welcomeCareBody => 'Pay online, or after delivery in cash or UPI.';

  @override
  String get welcomeGetStarted => 'Get started';

  @override
  String get welcomeSeePrices => 'See prices without signing in';

  @override
  String get googleSignInUnavailable =>
      'Google sign-in isn\'t available in this version yet. Use your mobile number instead.';

  @override
  String get googleSignInFailed =>
      'We couldn\'t sign you in with Google. Try again, or use your mobile number.';

  @override
  String get googleSignInContinue => 'Sign in with Google';

  @override
  String get googleSignInOr => 'or';

  @override
  String get phoneScreenInvalid => 'Enter a 10-digit mobile number.';

  @override
  String get phoneScreenSendFailed =>
      'We couldn\'t send a code. Try again in a minute.';

  @override
  String get phoneScreenTitle => 'Enter your mobile number';

  @override
  String get phoneScreenSubtitle => 'We\'ll send a 6-digit code to verify it.';

  @override
  String get phoneScreenFromBasketSubtitle =>
      'Sign in to book your pickup. Your basket is saved.';

  @override
  String get phoneScreenHelp => 'We call this number if needed.';

  @override
  String get phoneScreenSendCode => 'Send code';

  @override
  String get otpScreenStaff =>
      'This number belongs to an IronDost staff account. Sign in with another number.';

  @override
  String get otpScreenLockedTitle => 'Too many tries';

  @override
  String otpScreenLockedBody(String phone) {
    return 'To keep your account safe, we\'ve paused codes for $phone. You can ask for a new one in a little while.';
  }

  @override
  String get otpScreenDifferentNumber => 'Use a different number';

  @override
  String get otpScreenIncorrect =>
      'That code is incorrect. Check the SMS and try again.';

  @override
  String get otpScreenExpired =>
      'This code has expired. Tap Resend code for a new one.';

  @override
  String get otpScreenCheckFailed => 'We couldn\'t check the code. Try again.';

  @override
  String get otpScreenTitle => 'Enter the code';

  @override
  String otpScreenSentTo(String phone) {
    return 'Sent by SMS to $phone.';
  }

  @override
  String get otpScreenChange => 'Change';

  @override
  String get otpScreenCodeLabel => '6-digit code';

  @override
  String get otpScreenResend => 'Resend code';

  @override
  String otpScreenResendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get otpScreenHintIos =>
      'When the SMS arrives, tap the code above your keyboard.';

  @override
  String get otpScreenHintAndroid =>
      'We fill the code in for you when the SMS arrives.';

  @override
  String get otpScreenVerify => 'Verify';

  @override
  String get addPhoneSaveFailed => 'We couldn\'t save your number. Try again.';

  @override
  String get addPhoneChangeTitle => 'Change your mobile number';

  @override
  String get addPhoneAddTitle => 'Add your mobile number';

  @override
  String get addPhoneSubtitle => 'We call this number if needed.';

  @override
  String get addPhoneSave => 'Save number';

  @override
  String get nameScreenTitle => 'What should we call you?';

  @override
  String get nameScreenSubtitle => 'We use your name at pickup.';

  @override
  String get nameScreenEmailHelp =>
      'For receipts. We never send marketing without asking.';

  @override
  String get nameScreenDifferentAccount => 'Use a different account';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsLoadFailed => 'Couldn\'t load notifications';

  @override
  String get notificationsTryLater => 'Please try again in a moment.';

  @override
  String get notificationsEmptyTitle => 'You\'re all caught up';

  @override
  String get notificationsEmptyBody =>
      'Updates on your orders and payments will appear here.';

  @override
  String get notificationsEarlier => 'Earlier';

  @override
  String get notificationsLoadMoreFailed => 'Couldn\'t load more. Try again';

  @override
  String notificationsRowSemantics(
    String state,
    String title,
    String body,
    String time,
  ) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'unread': 'Unread. ',
      'other': '',
    });
    return '$_temp0$title. $body. $time';
  }

  @override
  String get notificationsLoading => 'Loading notifications';

  @override
  String get notificationSettingsTitle => 'Notification settings';

  @override
  String get notificationSettingsLoadFailed => 'Couldn\'t load your settings';

  @override
  String get notificationSettingsLoading => 'Loading your settings';

  @override
  String get notificationSettingsOffers => 'Offers and news';

  @override
  String get notificationSettingsOffersDetail => 'Discounts and new services.';

  @override
  String get notificationSettingsOrders => 'Order updates (always on)';

  @override
  String get notificationSettingsOrdersDetail =>
      'Pickup, delivery, payments and your reports. Needed to run your orders.';

  @override
  String get notificationSettingsAlwaysOn => 'Always on';

  @override
  String get notificationSettingsStopAll =>
      'To stop all notifications, turn them off for IronDost in your phone\'s settings.';

  @override
  String get quotePromoNotFound =>
      'We couldn\'t find that code. Check the spelling.';

  @override
  String get quotePromoExpired => 'This code has expired.';

  @override
  String get quotePromoLimitReached => 'You\'ve already used this code.';

  @override
  String get quotePromoBelowMin =>
      'Your basket is below the minimum for this code.';

  @override
  String quotePromoAddMore(String amount) {
    return 'Add $amount more to use this code.';
  }

  @override
  String get quotePromoUnusable => 'This code can\'t be used right now.';

  @override
  String get quoteBillWorkingOut => 'Working out the bill';

  @override
  String quoteBillSemantics(String amount) {
    return 'Bill, to pay $amount';
  }

  @override
  String quoteBillItemsCount(int count) {
    return 'Items ($count)';
  }

  @override
  String get quoteBillItems => 'Items';

  @override
  String get quoteBillFriendCodeApplied => 'Friend\'s code applied';

  @override
  String get quoteBillDiscount => 'Discount';

  @override
  String get quoteBillTravelCharge => 'Travel charge';

  @override
  String get quoteBillToPay => 'To pay';

  @override
  String get quoteBillReferralNote =>
      'Your friend\'s code takes ₹50 off when your first order is ₹200 or more.';

  @override
  String get promoSheetEnterCode => 'Enter a code.';

  @override
  String get promoSheetOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get promoSheetCheckFailed =>
      'Couldn\'t check the code. Please try again.';

  @override
  String get promoSheetTitle => 'Apply a code';

  @override
  String get promoSheetFieldLabel => 'Promo code';

  @override
  String get promoSheetApply => 'Apply';

  @override
  String promoSheetRemove(String code) {
    return 'Remove $code';
  }

  @override
  String get promoSheetAvailable => 'Available for you';

  @override
  String promoSheetAddMore(String amount) {
    return 'Add $amount more to use this';
  }

  @override
  String get basketScreenTitle => 'Basket';

  @override
  String get basketScreenFinalAmountNote =>
      'If our workshop finds a different number of pieces, you approve the new total first.';

  @override
  String basketScreenFreeTravelHint(String amount) {
    return 'Add $amount more of clothes and travel is free.';
  }

  @override
  String get basketScreenAddMoreItems => 'Add more items';

  @override
  String basketScreenRemoved(String name) {
    return 'Removed $name';
  }

  @override
  String get basketScreenUndo => 'Undo';

  @override
  String get basketScreenApplyPromo => 'Apply a promo code';

  @override
  String get basketScreenChange => 'Change';

  @override
  String basketScreenPromoApplied(String code, String amount) {
    return '$code applied. You save $amount.';
  }

  @override
  String basketScreenPromoChecking(String code) {
    return '$code · checking…';
  }

  @override
  String basketScreenMinOrder(String amount, String minimum) {
    return 'Add $amount more to book. The minimum order is $minimum.';
  }

  @override
  String get basketScreenQuoteFailed =>
      'Couldn\'t work out the total. Check your connection.';

  @override
  String basketScreenAddMore(String amount) {
    return 'Add $amount more';
  }

  @override
  String get basketScreenChoosePickupTime => 'Choose pickup time';

  @override
  String get basketScreenTotalUnknown => 'Total not known yet';

  @override
  String basketScreenTotalSemantics(String amount) {
    return 'Total $amount';
  }

  @override
  String get basketScreenTotal => 'Total';

  @override
  String get basketScreenEmptyTitle => 'Your basket is empty';

  @override
  String get basketScreenEmptyBody =>
      'Add the clothes you want ironed, washed or dry-cleaned. A rough count is fine.';

  @override
  String get basketScreenChooseItems => 'Choose items';

  @override
  String get careNoteStainOnGarment => 'Stain on a garment';

  @override
  String get careNoteDelicateFabric => 'Delicate fabric';

  @override
  String get careNoteEmbroidery => 'Embroidery or beadwork';

  @override
  String get careNoteColourMayRun => 'Colour may run';

  @override
  String get careNoteColoursMayRun => 'Colours may run';

  @override
  String get careNoteWashSeparately => 'Wash separately';

  @override
  String get careNoteWashWhitesSeparately => 'Wash whites separately';

  @override
  String get careNoteNoSoftener => 'No fabric softener';

  @override
  String get careNoteGentleWash => 'Gentle wash';

  @override
  String get careNoteHeavilySoiled => 'Heavily soiled';

  @override
  String get careNoteStarch => 'Starch';

  @override
  String get careNoteFoldNoHang => 'Fold, do not hang';

  @override
  String get careNotePhotosOpenFailed =>
      'Could not open your photos. You can still book without a photo.';

  @override
  String get careNotePhotoTooBig =>
      'That photo is bigger than 8 MB. Choose a smaller one.';

  @override
  String get careNotePhotoRejected =>
      'That photo could not be added. Choose another, or book without one.';

  @override
  String get careNoteUploadOffline =>
      'You\'re offline. Your photo is kept here. Reconnect, then try the upload again.';

  @override
  String get careNoteUploadFailed =>
      'The photo did not upload. Try again, or remove it.';

  @override
  String get careNotePhotosRefused =>
      'We couldn\'t use your photos, so they were taken off. Add them again if you still want them with this order.';

  @override
  String get careNoteSectionTitle =>
      'Anything we should know about your clothes?';

  @override
  String get careNoteSectionIntro =>
      'This is for the team who clean them. The pickup note below is for whoever picks them up.';

  @override
  String careNoteSectionAddPhrase(String phrase) {
    return 'Add \"$phrase\" to the care note';
  }

  @override
  String get careNoteSectionLabel => 'Care note (optional)';

  @override
  String get careNoteSectionHint => 'e.g. Red silk saree, stain on the sleeve';

  @override
  String careNoteSectionPhotosHeader(int max) {
    return 'Photos (optional, up to $max)';
  }

  @override
  String get careNoteSectionAddPhotos => 'Add photos';

  @override
  String get careNoteSectionAddMorePhotos => 'Add more photos';

  @override
  String get careNoteSectionUploading => 'Uploading your photo…';

  @override
  String get careNoteSectionRetryUpload => 'Try the upload again';

  @override
  String get careNoteSectionUploadOrRemove =>
      'Upload or remove this photo to book.';

  @override
  String get careNoteSectionStainDisclaimer =>
      'We will try to remove stains but cannot promise it.';

  @override
  String careNoteSectionPhoto(int number) {
    return 'Photo $number';
  }

  @override
  String careNoteSectionPhotoNotSent(int number) {
    return 'Photo $number, not sent yet';
  }

  @override
  String careNoteSectionRemove(String label) {
    return 'Remove $label';
  }

  @override
  String get checkoutScreenSlotClosedTitle => 'That time just closed';

  @override
  String get checkoutScreenSlotClosedBody =>
      'That pickup or delivery time isn\'t available any more. Pick another time. Your basket and code are kept, and you haven\'t been charged.';

  @override
  String get checkoutScreenPickAnotherTime => 'Pick another time';

  @override
  String get checkoutScreenSlotFullTitle => 'That pickup time just filled up';

  @override
  String get checkoutScreenSlotFullBody =>
      'Someone else booked the last place. Pick another time. Your basket and code are kept, and you haven\'t been charged.';

  @override
  String checkoutScreenNotServedTitle(String area) {
    return 'We\'re not in $area yet';
  }

  @override
  String get checkoutScreenNotServedTitleNoArea =>
      'We\'re not in this area yet';

  @override
  String get checkoutScreenNotServedBody =>
      'Choose another address to book. You have not been charged.';

  @override
  String get checkoutScreenChooseAnotherAddress => 'Choose another address';

  @override
  String get checkoutScreenItemsGoneTitle =>
      'Some items are no longer available';

  @override
  String get checkoutScreenItemsGoneBody =>
      'We\'ve taken them out of your basket. Have a look before you book. You haven\'t been charged.';

  @override
  String get checkoutScreenReviewBasket => 'Review basket';

  @override
  String get checkoutScreenBasketChangedTitle => 'Your basket changed';

  @override
  String get checkoutScreenBasketChangedBody =>
      'A price or code isn\'t the same as before. Have a look at your basket. You haven\'t been charged.';

  @override
  String get checkoutScreenPausedTitle => 'Your account is paused';

  @override
  String get checkoutScreenPausedBody =>
      'We can\'t take new orders right now. Please contact IronDost support.';

  @override
  String get checkoutScreenPhotosRefusedTitle => 'We couldn\'t use your photos';

  @override
  String get checkoutScreenPhotosRefusedBody =>
      'We took them off your booking. Add them again, or book without them. You have not been charged.';

  @override
  String get checkoutScreenTitle => 'Checkout';

  @override
  String get checkoutScreenEmptyTitle => 'Your basket is empty';

  @override
  String get checkoutScreenEmptyBody => 'Add something to book a pickup.';

  @override
  String get checkoutScreenChooseItems => 'Choose items';

  @override
  String get checkoutScreenNoScheduleTitle => 'Choose a pickup time first';

  @override
  String get checkoutScreenNoScheduleBody =>
      'We\'ll show your address, bill and payment options after that.';

  @override
  String get checkoutScreenChoosePickupTime => 'Choose pickup time';

  @override
  String get checkoutScreenEstimate => 'Your estimate';

  @override
  String get checkoutScreenFinalCountNote =>
      'We check the pieces at our workshop. Any change needs your OK.';

  @override
  String get checkoutScreenContactNumber => 'Contact number';

  @override
  String get checkoutScreenAddNumberFirst => 'Add a number before booking';

  @override
  String get checkoutScreenPartnerCalls => 'We call this number if needed.';

  @override
  String get checkoutScreenAddContactNumber => 'Add contact number';

  @override
  String get checkoutScreenChangeContactNumber => 'Change contact number';

  @override
  String get checkoutScreenAddNumber => 'Add number';

  @override
  String get checkoutScreenChange => 'Change';

  @override
  String get checkoutScreenPickupAddress => 'Pickup address';

  @override
  String get checkoutScreenPickup => 'Pickup';

  @override
  String get checkoutScreenDelivery => 'Delivery';

  @override
  String get checkoutScreenCallBeforeArriving => 'Call before arriving';

  @override
  String get checkoutScreenLeaveWithSecurity => 'Leave with security';

  @override
  String get checkoutScreenDontRingBell => 'Don\'t ring the bell';

  @override
  String get checkoutScreenNoteTitle => 'Note for your pickup (optional)';

  @override
  String get checkoutScreenNoteAdded => 'Note added';

  @override
  String get checkoutScreenNoteLabel => 'Pickup note';

  @override
  String get checkoutScreenNoteHint => 'e.g. Call before arriving';

  @override
  String get checkoutScreenNoteHelp => 'IronDost sees this with your order.';

  @override
  String checkoutScreenAddToNote(String phrase) {
    return 'Add \"$phrase\" to the note';
  }

  @override
  String checkoutScreenNotServed(String area) {
    return 'We\'re not in $area yet. Choose another address to book.';
  }

  @override
  String get checkoutScreenPayOnline => 'Pay online';

  @override
  String get checkoutScreenCashOnDelivery => 'Pay after delivery (cash or UPI)';

  @override
  String get checkoutScreenPay => 'Pay';

  @override
  String checkoutScreenPayAmount(String amount) {
    return 'Pay $amount';
  }

  @override
  String get checkoutScreenPlaceOrder => 'Place order';

  @override
  String checkoutScreenPlaceOrderAmount(String amount) {
    return 'Place order $amount';
  }

  @override
  String get checkoutScreenOffline =>
      'You\'re offline. Nothing was charged. Check your connection and try again.';

  @override
  String get checkoutScreenFailed =>
      'Couldn\'t place your order. Nothing was charged. Please try again.';

  @override
  String get checkoutScreenPayWith => 'Pay with';

  @override
  String get checkoutScreenSecureRazorpay => 'Secure payment by Razorpay';

  @override
  String get checkoutScreenCashNote =>
      'You pay when your clothes are delivered, in cash or by UPI';

  @override
  String scheduleAboutHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'about $hours hours',
      one: 'about 1 hour',
    );
    return '$_temp0';
  }

  @override
  String scheduleEverythingTakes(String duration) {
    return 'Everything takes $duration. Delivery times start after that.';
  }

  @override
  String scheduleServiceTakes(String service, String duration) {
    return '$service takes $duration';
  }

  @override
  String scheduleServiceHours(String service, int hours) {
    return '$service $hours hours';
  }

  @override
  String scheduleTurnaroundSummary(String parts) {
    return '$parts. Delivery times start after the slowest service in your basket.';
  }

  @override
  String get scheduleTodayFullOrClosed =>
      'Today\'s pickups are full or closed.';

  @override
  String get scheduleTodayClosed => 'Today\'s pickups have closed.';

  @override
  String get scheduleScreenTitle => 'Pickup and delivery';

  @override
  String get scheduleScreenWhenCollect => 'When should we collect?';

  @override
  String get scheduleScreenWindowNote =>
      'We arrive within the window you pick.';

  @override
  String get scheduleScreenPickupDate => 'Pickup date';

  @override
  String get scheduleScreenFull => 'Full';

  @override
  String get scheduleScreenClosed => 'Closed';

  @override
  String get scheduleScreenDelivery => 'Delivery';

  @override
  String scheduleScreenListAnd(String rest, String last) {
    return '$rest and $last';
  }

  @override
  String scheduleScreenClosedToday(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names are closed for today.',
      one: '$names is closed for today.',
    );
    return '$_temp0';
  }

  @override
  String scheduleScreenClosedOn(int count, String names, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names are closed for $day.',
      one: '$names is closed for $day.',
    );
    return '$_temp0';
  }

  @override
  String scheduleScreenDayFull(String day) {
    return 'Every pickup time on $day is full.';
  }

  @override
  String scheduleScreenDayNoneOpen(String day) {
    return 'No pickups are open on $day.';
  }

  @override
  String scheduleScreenCheckBack(String what) {
    return '$what We\'ll open more times soon. Please check back.';
  }

  @override
  String scheduleScreenEarliestIs(String what, String slot) {
    return '$what The earliest is $slot.';
  }

  @override
  String scheduleScreenPickEarliest(String day, String window) {
    return 'Pick $day, $window';
  }

  @override
  String get scheduleScreenFindingDelivery => 'Finding delivery times';

  @override
  String get scheduleScreenDeliveryLoadFailed =>
      'Couldn\'t load delivery times.';

  @override
  String get scheduleScreenNoDelivery =>
      'No delivery times are open after that pickup. Try another pickup time.';

  @override
  String get scheduleScreenEarliestDelivery => 'Earliest available delivery';

  @override
  String get scheduleScreenYourDelivery => 'Your delivery choice';

  @override
  String get scheduleScreenChange => 'Change';

  @override
  String scheduleScreenOrderTakes(String duration) {
    return 'This order takes $duration, so earlier windows aren\'t available.';
  }

  @override
  String scheduleScreenBasketTakes(String duration) {
    return 'Your basket takes $duration, so earlier windows aren\'t available.';
  }

  @override
  String get scheduleScreenDeliveryTime => 'Delivery time';

  @override
  String get scheduleScreenDeliveryDate => 'Delivery date';

  @override
  String get scheduleScreenTooSoon => 'Too soon';

  @override
  String get scheduleScreenLoading => 'Loading pickup times';

  @override
  String get scheduleScreenLoadFailed => 'Couldn\'t load pickup times';

  @override
  String get scheduleScreenOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get scheduleScreenTryLater => 'Please try again in a moment.';

  @override
  String get scheduleScreenNothingOpenTitle => 'No pickup times open right now';

  @override
  String get scheduleScreenNothingOpenBody =>
      'We\'ll open more times soon. Call us if you need a pickup today.';

  @override
  String scheduleScreenCall(String phone) {
    return 'Call $phone';
  }

  @override
  String get paymentScreenCashSnack =>
      'OK. You\'ll pay after delivery, in cash or by UPI.';

  @override
  String get paymentScreenCashFailed =>
      'Couldn\'t switch to pay after delivery. Please try again.';

  @override
  String get paymentScreenSecureRazorpay => 'Secure payment by Razorpay';

  @override
  String get paymentScreenOrder => 'Order';

  @override
  String get paymentScreenAmount => 'Amount';

  @override
  String get paymentScreenPreparingTitle => 'Getting your payment ready';

  @override
  String get paymentScreenPreparingBody =>
      'One moment. Please keep the app open.';

  @override
  String get paymentScreenInCheckoutTitle => 'Complete your payment';

  @override
  String get paymentScreenInCheckoutBody =>
      'Finish in the payment window. Please keep the app open.';

  @override
  String get paymentScreenConfirmingTitle => 'Confirming your payment';

  @override
  String get paymentScreenConfirmingBody =>
      'This takes a few seconds. Please keep the app open.';

  @override
  String get paymentScreenDeclinedTitle => 'Payment didn\'t go through';

  @override
  String get paymentScreenDeclinedBody =>
      'Your bank or Razorpay declined it. If money was debited, contact support before trying again.';

  @override
  String get paymentScreenCancelledTitle => 'Payment cancelled';

  @override
  String get paymentScreenCancelledBody =>
      'You closed the payment window. If money was debited, contact support.';

  @override
  String get paymentScreenOfflineTitle => 'No connection';

  @override
  String get paymentScreenOfflineBody =>
      'We couldn’t reach IronDost. Check your connection. If money was debited, contact support before trying again.';

  @override
  String get paymentScreenUnavailableTitle => 'Online payment isn\'t available';

  @override
  String get paymentScreenUnavailableBody =>
      'You can pay after delivery (cash or UPI) instead, or try again a little later.';

  @override
  String get paymentScreenOrderCancelledTitle => 'This order was cancelled';

  @override
  String get paymentScreenOrderCancelledBody => 'There\'s nothing to pay.';

  @override
  String get paymentScreenOtherTitle => 'We couldn\'t confirm the payment';

  @override
  String get paymentScreenOtherBody =>
      'If money was debited, contact support before trying again. You can try again or pay after delivery (cash or UPI).';

  @override
  String get paymentScreenBackToOrder => 'Back to order';

  @override
  String get paymentScreenBackToHome => 'Back to home';

  @override
  String get paymentScreenBackToBasket => 'Back to basket';

  @override
  String get paymentScreenNotPlacedTitle => 'Payment not completed';

  @override
  String get paymentScreenNotPlacedBody =>
      'Your order isn\'t placed yet. Try again, pay after delivery instead, or go back to your basket. If money was debited, contact support.';

  @override
  String get paymentScreenNotPlacedExpiredBody =>
      'This order wasn\'t placed because the payment wasn\'t completed. Your basket is ready to book again.';

  @override
  String paymentScreenTryAgainAmount(String amount) {
    return 'Try again · $amount';
  }

  @override
  String get paymentScreenPayCash => 'Pay after delivery (cash or UPI) instead';

  @override
  String paymentScreenStillBookedToday(String window, String order) {
    return 'Your pickup is still booked for today, $window. Order $order.';
  }

  @override
  String paymentScreenStillBookedOn(String day, String window, String order) {
    return 'Your pickup is still booked for $day, $window. Order $order.';
  }

  @override
  String get paymentScreenStillConfirmingTitle => 'We\'re still confirming';

  @override
  String get paymentScreenStillConfirmingBody =>
      'We haven’t confirmed this payment yet. Check again or contact support if it stays pending. Don’t pay again while we check.';

  @override
  String get paymentScreenCheckAgain => 'Check again';

  @override
  String get paymentScreenGoToOrders => 'Go to my orders';

  @override
  String get paymentReceiptScreenTitle => 'Payment receipt';

  @override
  String get paymentReceiptScreenBackToOrder => 'Back to order';

  @override
  String get paymentReceiptScreenCouldNotConfirm =>
      'Couldn\'t confirm this payment';

  @override
  String get paymentReceiptScreenCheckOrderFirst =>
      'Check the order before trying another payment.';

  @override
  String get paymentReceiptScreenCheckAgain => 'Check again';

  @override
  String get paymentReceiptScreenChecking => 'Checking payment';

  @override
  String get paymentReceiptScreenCheckPaymentTitle =>
      'Check your order payment';

  @override
  String get paymentReceiptScreenRefundActivity =>
      'This order has refund activity. Open the order for the current status.';

  @override
  String paymentReceiptScreenStillDue(String amount) {
    return '$amount is still due. This page does not confirm a completed payment.';
  }

  @override
  String get paymentReceiptScreenFullyPaid => 'Order fully paid';

  @override
  String paymentReceiptScreenAmountPaid(String amount) {
    return '$amount paid';
  }

  @override
  String paymentReceiptScreenThanks(String order) {
    return 'Thanks! Order $order is fully paid. Nothing to pay at the door.';
  }

  @override
  String paymentReceiptScreenTotalReceived(String amount) {
    return 'Total received: $amount';
  }

  @override
  String get paymentReceiptScreenCash => 'Cash';

  @override
  String get paymentReceiptScreenOnline => 'Online';

  @override
  String razorpayCheckoutDescription(String number) {
    return 'Order $number';
  }

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDone => 'Done';

  @override
  String get commonClose => 'Close';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonBack => 'Back';

  @override
  String get commonOk => 'OK';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonToday => 'Today';

  @override
  String get commonTomorrow => 'Tomorrow';

  @override
  String get commonCheckConnection => 'Check your connection and try again.';

  @override
  String get commonCouldNotSave =>
      'Couldn\'t save. Check your connection and try again.';

  @override
  String get commonFree => 'Free';

  @override
  String get commonAm => 'AM';

  @override
  String get commonPm => 'PM';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get languageIntro =>
      'Choose the language for the app. Order messages from our team, bills and policies stay in English for now.';

  @override
  String get languageCurrentEnglish => 'English';

  @override
  String get languageCurrentTelugu => 'తెలుగు';

  @override
  String get homeScreenNotifications => 'Notifications';

  @override
  String homeScreenNotificationsUnread(int count) {
    return 'Notifications, $count unread';
  }

  @override
  String homeScreenAddressSemantics(String label) {
    return 'Pickup address $label. Tap to change.';
  }

  @override
  String get homeScreenPickupAndDelivery => 'Pickup and delivery';

  @override
  String get homeScreenAddAddress => 'Add an address';

  @override
  String get homeScreenEverythingForClothes => 'Everything for your clothes';

  @override
  String homeScreenNotInAreaYet(String place) {
    return 'We’re not in $place yet';
  }

  @override
  String get homeScreenChangeAddress => 'Change address';

  @override
  String get homeScreenCouldNotLoadActive => 'Couldn’t load active orders.';

  @override
  String get homeScreenLoadingActive => 'Loading active orders';

  @override
  String get homeScreenMissedPickup => 'Missed pickup';

  @override
  String homeScreenWasDue(String when) {
    return 'Was due $when';
  }

  @override
  String homeScreenPickupWhen(String when) {
    return 'Pickup · $when';
  }

  @override
  String homeScreenDeliveryWhen(String when) {
    return 'Delivery · $when';
  }

  @override
  String homeScreenDeliveryMissedWhen(String when) {
    return 'Delivery estimate missed · $when';
  }

  @override
  String homeScreenMissedPickupSemantics(String orderNumber) {
    return 'Missed pickup for order $orderNumber. Pick a new time';
  }

  @override
  String homeScreenTrackOrderSemantics(String orderNumber) {
    return 'Track order $orderNumber';
  }

  @override
  String get homeScreenPickNewTime => 'Pick a new time';

  @override
  String get homeScreenTrack => 'Track';

  @override
  String homeScreenViewAllActive(int count) {
    return 'View all $count active orders';
  }

  @override
  String homeScreenRepeatLast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Repeat last order · $count items',
      one: 'Repeat last order · 1 item',
    );
    return '$_temp0';
  }

  @override
  String get homeScreenSearchSemantics => 'Search items and services';

  @override
  String get homeScreenSearchPrompt => 'What needs freshening today?';

  @override
  String get homeScreenWashedAndIroned => 'washed & ironed';

  @override
  String get homeScreenPerShirt => 'per shirt';

  @override
  String get homeScreenJustForYou => 'just for you';

  @override
  String get homeScreenUseCode => 'USE\nCODE';

  @override
  String get homeScreenTermsApply => '*T&C apply';

  @override
  String homeScreenPromoSemantics(String title, String terms, String code) {
    return '$title. $terms. Code $code';
  }

  @override
  String homeScreenPromoSemanticsShirt(
    String title,
    String terms,
    String code,
    String price,
  ) {
    return '$title. $terms. Code $code. Shirt $price';
  }

  @override
  String get homeScreenOffersOn => 'Offers on';

  @override
  String get homeScreenOwnMachines => 'Own machines';

  @override
  String get homeScreenLaundry => 'Laundry';

  @override
  String get homeScreenWashIronFold => 'Wash & iron, fold';

  @override
  String homeScreenAPiece(String price) {
    return '$price a piece';
  }

  @override
  String get homeScreenAtYourDoor => 'At your door';

  @override
  String get homeScreenCarpets => 'Carpets';

  @override
  String get homeScreenDeepClean => 'Deep clean';

  @override
  String get homeScreenPressedAndNeat => 'Pressed and neat';

  @override
  String get homeScreenIroning => 'Ironing';

  @override
  String get homeScreenShirtsTrousers => 'Shirts, trousers';

  @override
  String homeScreenShirtPrice(String price) {
    return 'Shirt $price';
  }

  @override
  String get homeScreenSilkAndCotton => 'Silk and cotton';

  @override
  String get homeScreenSaree => 'Saree';

  @override
  String get homeScreenPartyWearToo => 'Party wear too';

  @override
  String get homeScreenPopularPrices => 'Popular prices';

  @override
  String get homeScreenFullRateCard => 'Full rate card';

  @override
  String get homeScreenDoorstepSemantics =>
      'Book a pickup. Doorstep laundry, the price is shown first.';

  @override
  String get homeScreenDoorstepLaundry => 'Doorstep laundry';

  @override
  String get homeScreenPriceShownFirst => 'Price shown first';

  @override
  String get homeScreenBookPickup => 'Book a pickup';

  @override
  String get homeScreenOpensExplanation => 'Opens the full explanation';

  @override
  String get homeScreenHowItWorks => 'How it works';

  @override
  String get homeScreenStepBook => 'Book in the app';

  @override
  String get homeScreenStepPickUp => 'We pick up at your door';

  @override
  String get homeScreenStepDelivered => 'Delivered back, fresh';

  @override
  String get homeScreenMadeForHyderabad => 'Made for Hyderabad homes';

  @override
  String get homeScreenPickupsAroundLbNagar => 'Pickups around LB Nagar';

  @override
  String get offerBannersUnavailable =>
      'This offer link is unavailable. See Offers for current promotions.';

  @override
  String get offerBannersOffers => 'Offers';

  @override
  String get offerBannersViewAll => 'View all';

  @override
  String get offerBannersOffer => 'Offer';

  @override
  String offerBannersSlideSemantics(String title, int page, int count) {
    return '$title, $page of $count';
  }

  @override
  String offerBannersPosition(int page, int count) {
    return '$page of $count';
  }

  @override
  String get offerBannersViewOffer => 'View offer';

  @override
  String get offerBannersPrevious => 'Previous offer';

  @override
  String get offerBannersNext => 'Next offer';

  @override
  String get firstPickupTitle => 'Ready for your first pickup?';

  @override
  String get firstPickupAllSet => 'All set. Book whenever you like.';

  @override
  String firstPickupStepsToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps to go',
      one: '1 step to go',
    );
    return '$_temp0';
  }

  @override
  String get firstPickupReady => 'Ready for your first pickup';

  @override
  String firstPickupProgress(int done, int total) {
    return '$done of $total ready for your first pickup';
  }

  @override
  String get firstPickupActionAddress => 'Add address';

  @override
  String get firstPickupActionNotifications => 'Turn on';

  @override
  String get firstPickupActionBasket => 'Add items';

  @override
  String get firstPickupActionSlot => 'Pick a time';

  @override
  String get firstPickupActionCareNote => 'Add care note';

  @override
  String get firstPickupLabelAddress => 'Address saved';

  @override
  String get firstPickupLabelNotifications => 'Notifications on';

  @override
  String get firstPickupLabelBasket => 'Basket started';

  @override
  String get firstPickupLabelSlot => 'Time window picked';

  @override
  String get firstPickupLabelCareNote => 'Care note';

  @override
  String get firstPickupOptional => ' (optional)';

  @override
  String firstPickupRowDone(String name) {
    return '$name, done';
  }

  @override
  String firstPickupRowNotDone(String name) {
    return '$name, not done yet';
  }

  @override
  String firstPickupRowOptionalDone(String name) {
    return '$name, optional, done';
  }

  @override
  String firstPickupRowOptionalNotDone(String name) {
    return '$name, optional, not done yet';
  }

  @override
  String get howItWorksTitle => 'How it works';

  @override
  String get howItWorksPickupTitle => 'Pickup at your door';

  @override
  String get howItWorksPickupBody =>
      'We collect your clothes. If the workshop finds a different number of pieces, you approve the new bill in the app.';

  @override
  String get howItWorksWorkTitle => 'We do the work';

  @override
  String get howItWorksWorkBody =>
      'We iron, wash or dry-clean them as you chose.';

  @override
  String get howItWorksBackTitle => 'Back to you';

  @override
  String howItWorksBackBody(int hours) {
    return 'We bring them back in the window you picked. Delivery takes about $hours hours or more from pickup, depending on the service and our workload. The window is our target, not a guarantee.';
  }

  @override
  String get howItWorksCareHeading => 'Looking after your clothes';

  @override
  String get howItWorksCareBody => 'We take reasonable care of your garments.';

  @override
  String get howItWorksCareStains =>
      'Tell us about stains, delicate fabrics and expensive embellishments when you hand over your clothes.';

  @override
  String get howItWorksCareReport =>
      'Report any damage or missing item within 48 hours of delivery. We will inspect it and offer a repair, a replacement or a refund.';

  @override
  String get howItWorksMindHeading => 'Changing your mind';

  @override
  String get howItWorksMindBeforePickup =>
      'Before pickup: cancel free in the app.';

  @override
  String get howItWorksMindAfterPickup =>
      'After pickup, before ironing starts: call us.';

  @override
  String get howItWorksMindStarted =>
      'Once ironing has started, the order can\'t be cancelled or refunded.';

  @override
  String get howItWorksCancellationPolicy => 'Cancellation and refunds';

  @override
  String get howItWorksTerms => 'Terms of service';

  @override
  String bookingEntryNotInArea(String place) {
    return 'We’re not in $place yet. Choose another address to book.';
  }

  @override
  String catalogueBackIn(int hours) {
    return 'Back in about $hours h';
  }

  @override
  String get catalogueScreenTitle => 'Choose items';

  @override
  String get catalogueScreenSearch => 'Search items';

  @override
  String get catalogueScreenRoughCount => 'A rough count is fine.';

  @override
  String get catalogueScreenPartnerConfirms =>
      'We confirm the count at pickup.';

  @override
  String get catalogueStatesLoading => 'Loading prices';

  @override
  String get catalogueStatesCouldNotLoad => 'Couldn\'t load prices';

  @override
  String get catalogueStatesOfflineBody =>
      'Check your connection and try again. Items already in your basket are kept.';

  @override
  String get catalogueStatesErrorBody =>
      'Please try again in a moment. Items already in your basket are kept.';

  @override
  String get catalogueStatesEmptyTitle => 'No services right now';

  @override
  String get catalogueStatesEmptyBody =>
      'No services are available to book. Check again for the latest prices.';

  @override
  String get catalogueStatesCheckAgain => 'Check again';

  @override
  String itemRowItemLimit(int max) {
    return 'You can add up to $max of one item.';
  }

  @override
  String itemRowBasketFull(int max) {
    return 'A basket holds up to $max different items.';
  }

  @override
  String itemRowWas(String price) {
    return ' · was $price';
  }

  @override
  String itemRowWasSemantics(String price, String oldPrice) {
    return '$price, was $oldPrice';
  }

  @override
  String get searchScreenHint => 'Search shirt, saree, bedsheet…';

  @override
  String get searchScreenClear => 'Clear search';

  @override
  String get searchScreenLoading => 'Prices are loading…';

  @override
  String searchScreenNoMatch(String query) {
    return 'No items match \"$query\"';
  }

  @override
  String get searchScreenTryDifferent =>
      'Try a different word, like shirt or saree. Need something we don\'t list? Call us and we\'ll help.';

  @override
  String searchScreenCall(String phone) {
    return 'Call $phone';
  }

  @override
  String get searchScreenPopular => 'Popular';

  @override
  String get offersScreenTitle => 'Offers';

  @override
  String get offersScreenLoading => 'Loading offers';

  @override
  String get offersScreenCouldNotLoad => 'Couldn’t load offers';

  @override
  String get offersScreenTryLater => 'Please try again in a moment.';

  @override
  String get offersScreenEmptyTitle => 'No offers right now';

  @override
  String get offersScreenEmptyBody =>
      'Available offers will appear here. Pull down to check again.';

  @override
  String promoCodeCopied(String code) {
    return 'Code $code copied. Apply it in your basket.';
  }

  @override
  String promoCodeSemantics(String code) {
    return 'Code $code';
  }

  @override
  String promoCodeCopySemantics(String code) {
    return 'Copy code $code';
  }

  @override
  String promotionsUpTo(String amount) {
    return 'Up to $amount';
  }

  @override
  String promotionsMinOrder(String amount) {
    return 'Min. order $amount';
  }

  @override
  String promotionsValidTill(String date) {
    return 'Valid till $date';
  }

  @override
  String promotionsPerCustomer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times per customer',
      two: 'Twice per customer',
      one: 'Once per customer',
    );
    return '$_temp0';
  }

  @override
  String promotionsPercentOff(String value) {
    return '$value% off';
  }

  @override
  String promotionsAmountOff(String amount) {
    return '$amount off';
  }

  @override
  String get promotionsOffer => 'Offer';

  @override
  String get inviteScreenTitle => 'Invite friends';

  @override
  String get inviteScreenCouldNotLoad => 'Couldn\'t load your invite';

  @override
  String get inviteScreenLoading => 'Loading your invite';

  @override
  String inviteScreenCodeCopied(String code) {
    return 'Code $code copied';
  }

  @override
  String inviteScreenHeadline(String give, String get) {
    return 'Give $give, get $get';
  }

  @override
  String inviteScreenExplainer(String give, String minOrder, String get) {
    return 'Your friend gets $give off their first order of $minOrder or more. When that order is delivered, you get a $get code for your next order.';
  }

  @override
  String get inviteScreenYourCode => 'Your code';

  @override
  String get inviteScreenShare => 'Share invite';

  @override
  String get inviteScreenCopyCode => 'Copy code';

  @override
  String inviteScreenFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends',
      one: '1 friend',
    );
    return '$_temp0';
  }

  @override
  String inviteScreenRewards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rewards',
      one: '1 reward',
    );
    return '$_temp0';
  }

  @override
  String inviteScreenStats(String friends, String rewards) {
    return '$friends used your code · $rewards earned';
  }

  @override
  String get inviteScreenRewardCodes => 'Your reward codes';

  @override
  String get inviteScreenFinePrint =>
      'One reward per friend, for their first order only. Reward codes are for one order and are not exchangeable for cash.';

  @override
  String get inviteScreenUsed => 'Used';

  @override
  String get inviteScreenExpired => 'Expired';

  @override
  String inviteScreenRewardStatus(String amount, String date) {
    return '$amount off · use by $date';
  }

  @override
  String inviteScreenCopyRewardCode(String code) {
    return 'Copy code $code';
  }

  @override
  String get referralNotFound => 'We couldn\'t find your friend\'s code.';

  @override
  String get referralSelf =>
      'That\'s your own invite code. Share it with friends instead.';

  @override
  String get referralNotFirstOrder =>
      'A friend\'s code works on your first order only.';

  @override
  String get referralPhoneUsed =>
      'A friend\'s code has already been used with this mobile number.';

  @override
  String get referralUnknown =>
      'Your friend\'s code can\'t be used on this order.';

  @override
  String areaInterestConsent(String place) {
    return 'We\'ll use the mobile number on your account to get in touch when we start picking up from $place. Nothing else.';
  }

  @override
  String areaInterestConsentPhone(String phone, String place) {
    return 'We\'ll use the number you signed in with, $phone, to get in touch when we start picking up from $place. Nothing else.';
  }

  @override
  String get areaInterestOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get areaInterestPhoneRequired =>
      'Add your mobile number first, so we know where to reach you.';

  @override
  String get areaInterestNowServed =>
      'Good news: we pick up from this address now. You can book a pickup.';

  @override
  String get areaInterestFailed => 'We couldn\'t save that. Please try again.';

  @override
  String tellMeCardThanks(String place) {
    return 'Thanks. We\'ll get in touch when we start picking up from $place.';
  }

  @override
  String get tellMeCardAddMobile => 'Add your mobile number';

  @override
  String get tellMeCardTellMe => 'Tell me when you\'re here';

  @override
  String tellMeCardNeedMobile(String place) {
    return 'We need a mobile number to reach you when we start picking up from $place.';
  }

  @override
  String get orderStageReviewPrice => 'Review the new price';

  @override
  String get orderStageAddToCareNote => 'Add to your care note';

  @override
  String get orderStageAddCareNote => 'Add a care note';

  @override
  String get orderStageReportIssue => 'Report an issue';

  @override
  String get careNoteViewTitle => 'Your care note';

  @override
  String careNoteViewPhotoLabel(int index, int total) {
    return 'Photo $index of $total';
  }

  @override
  String careNoteViewTapToEnlarge(String label) {
    return '$label, tap to enlarge';
  }

  @override
  String get careNoteViewClosePhoto => 'Close photo';

  @override
  String intakeReceiptPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
    );
    return '$_temp0';
  }

  @override
  String intakeReceiptHeadline(String pieces, String time) {
    return 'Counted at pickup · $pieces · $time';
  }

  @override
  String intakeReceiptPhotoLabel(int index, int total) {
    return 'Pickup photo $index of $total';
  }

  @override
  String refundListTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Refunds',
      one: 'Refund',
    );
    return '$_temp0';
  }

  @override
  String get refundListFailed =>
      'The refund did not complete. Contact support.';

  @override
  String get orderBillTitle => 'Items and bill';

  @override
  String get orderBillLoadFailed => 'Couldn\'t load this bill';

  @override
  String get orderBillSavedCopy =>
      'Showing a saved bill. It may be out of date.';

  @override
  String get orderBillItems => 'Items';

  @override
  String get orderBillCountedAtPickup => 'Counted at pickup';

  @override
  String orderBillPickedUp(String day) {
    return 'Picked up $day';
  }

  @override
  String orderBillDelivered(String day) {
    return 'Delivered $day';
  }

  @override
  String orderBillPickupMissed(String day) {
    return 'Pickup missed on $day';
  }

  @override
  String orderBillDelivery(String day) {
    return 'Delivery $day';
  }

  @override
  String get orderBillPaid => 'Paid';

  @override
  String get orderBillRefundActivity => 'Refund activity';

  @override
  String orderBillAmountDue(String amount) {
    return '$amount due';
  }

  @override
  String get orderBillUnpaid => 'Unpaid';

  @override
  String orderBillItemsCount(int count) {
    return 'Items ($count)';
  }

  @override
  String get orderBillDiscount => 'Discount';

  @override
  String get orderBillTravelCharge => 'Travel charge';

  @override
  String get orderBillTravelKept => 'Kept: we had already travelled';

  @override
  String get orderBillTotal => 'Total';

  @override
  String get orderBillRefunded => 'Refunded';

  @override
  String get orderBillRefundPending => 'Refund pending';

  @override
  String get orderBillDue => 'Due';

  @override
  String get orderDetailTitle => 'Order';

  @override
  String orderDetailAppBarTitle(String number) {
    return 'Order $number';
  }

  @override
  String get orderDetailChangePickupTime => 'Change pickup time';

  @override
  String get orderDetailChatOnWhatsApp => 'Chat on WhatsApp';

  @override
  String get orderDetailReportProblem => 'Report a problem';

  @override
  String get orderDetailReports => 'Reports for this order';

  @override
  String get orderDetailHelpTooltip => 'Get help with this order';

  @override
  String get orderDetailBookAgain => 'Book again';

  @override
  String get orderDetailBookSameAgain => 'Book the same again';

  @override
  String orderDetailPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String orderDetailPayOnline(String amount) {
    return 'Pay $amount online';
  }

  @override
  String get orderDetailCancelOrder => 'Cancel order';

  @override
  String get orderDetailFreeToCancel =>
      'Free to cancel until your clothes are picked up.';

  @override
  String get orderDetailPickedUp => 'Picked up';

  @override
  String get orderDetailCount => 'Count';

  @override
  String get orderDetailPaid => 'Paid';

  @override
  String get orderDetailPaymentDue => 'Payment due';

  @override
  String orderDetailAmountDue(String amount) {
    return '$amount due';
  }

  @override
  String get orderDetailItemsAndBill => 'Items and bill';

  @override
  String get orderDetailSomethingWrong => 'Something wrong with an item?';

  @override
  String get orderDetailTravelKept =>
      'Travel charge kept: we had already travelled';

  @override
  String get orderDetailWasBookedFor => 'Was booked for';

  @override
  String get orderDetailAmount => 'Amount';

  @override
  String orderDetailNothingCharged(String amount) {
    return '$amount · nothing charged';
  }

  @override
  String get orderDetailKeptForTravel => 'Kept for travel';

  @override
  String get orderDetailDeliveryPartner => 'Delivery team';

  @override
  String get orderDetailPickupPartner => 'Pickup team';

  @override
  String get orderDetailPartnerComing => 'Coming to pick up your clothes';

  @override
  String get orderDetailPartnerWillBring => 'Will bring your clothes back';

  @override
  String get orderDetailPartnerBringing => 'Bringing your clothes back';

  @override
  String get orderDetailPartnerPickedUp => 'Picked up your clothes';

  @override
  String get orderDetailDueSwitchToCash =>
      'Not paid yet. You can also pay after delivery (cash or UPI).';

  @override
  String orderDetailDuePartPaid(String paid) {
    return '$paid paid. You can also pay the rest after delivery (cash or UPI).';
  }

  @override
  String orderDetailDuePayDriver(String name) {
    return 'Or pay $name at the door, in cash or by UPI.';
  }

  @override
  String get orderDetailDuePayPartner =>
      'Or pay when your clothes come back, in cash or by UPI.';

  @override
  String orderDetailCancelledSnack(String number) {
    return 'Order $number cancelled';
  }

  @override
  String get orderDetailReplaceBasketTitle => 'Replace your basket?';

  @override
  String get orderDetailReplaceBasketBody =>
      'Your basket already has items. This order\'s items will take their place.';

  @override
  String get orderDetailReplace => 'Replace';

  @override
  String get orderDetailHelpTitle => 'Need help with this order?';

  @override
  String orderDetailHelpBody(String number) {
    return 'Mention $number and we\'ll find it straight away.';
  }

  @override
  String orderDetailCallNumber(String phone) {
    return 'Call $phone';
  }

  @override
  String orderDetailEmail(String email) {
    return 'Email $email';
  }

  @override
  String get orderDetailDelivered => 'Delivered';

  @override
  String orderDetailDeliveredBy(String name) {
    return 'by $name';
  }

  @override
  String get orderDetailCancelledChip => 'Cancelled';

  @override
  String get orderDetailCancelledByStaff => 'This order was cancelled';

  @override
  String get orderDetailCancelledByYou => 'You cancelled this order';

  @override
  String get orderDetailPickupRunningLate => 'Pickup running late';

  @override
  String orderDetailEstimateMissed(String day, String window) {
    return 'Delivery estimate missed: $day, $window. Contact support for an update.';
  }

  @override
  String orderDetailWindow(String day, String window) {
    return 'Window $day, $window';
  }

  @override
  String orderDetailPickupWhen(String day, String window) {
    return 'Pickup $day, $window';
  }

  @override
  String orderDetailArriving(String day, String window) {
    return 'Arriving $day, $window';
  }

  @override
  String orderDetailBackBy(String day, String window) {
    return 'Back by $day, $window';
  }

  @override
  String orderDetailStep(int step) {
    return 'Step $step of 5';
  }

  @override
  String get orderDetailCallUs => 'Call us';

  @override
  String orderDetailDelayedNear(String time, String day) {
    return 'We\'re running late. We\'ll call you if we can\'t make it by $time $day.';
  }

  @override
  String orderDetailDelayedFar(String time, String day) {
    return 'We\'re running late. We\'ll call you if we can\'t make it by $time on $day.';
  }

  @override
  String get orderDetailMissedTitle => 'We missed your pickup';

  @override
  String orderDetailMissedWhen(String day, String window) {
    return 'on $day, $window';
  }

  @override
  String get orderDetailMissedCanReschedule =>
      'Sorry, we couldn\'t reach you in time. Pick a new time and we\'ll come then.';

  @override
  String get orderDetailMissedNoReschedule =>
      'Sorry, we couldn\'t reach you in time. Message or call us and we\'ll sort it out.';

  @override
  String get orderDetailPickNewTime => 'Pick a new time';

  @override
  String orderDetailCancelAndRefund(String amount) {
    return 'Cancel and refund $amount';
  }

  @override
  String get orderDetailWhatsAppUs => 'WhatsApp us';

  @override
  String get orderDetailYourPartner => 'IronDost team';

  @override
  String get orderDetailPartnerPendingBody =>
      'Our team handles your pickup and delivery.';

  @override
  String orderDetailCallPartner(String name) {
    return 'Call $name';
  }

  @override
  String orderDetailViewBillSemantics(String pieces, String total) {
    return 'View bill. $pieces, $total';
  }

  @override
  String get orderDetailViewBill => 'View bill';

  @override
  String get orderDetailLoadFailed => 'Couldn\'t load this order';

  @override
  String get orderDetailOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get orderDetailTryLater => 'Please try again in a moment.';

  @override
  String rescheduleOrderChangesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes left',
      one: '1 change left',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderErrorOffline =>
      'You\'re offline. Nothing was changed. Check your connection and try again.';

  @override
  String get rescheduleOrderErrorNotAllowed =>
      'This order can\'t be changed any more. Your clothes may already be picked up. Call us if you need help.';

  @override
  String get rescheduleOrderErrorLimit =>
      'You\'ve used all the changes for this order. Call us if you need another.';

  @override
  String get rescheduleOrderErrorUnchanged =>
      'That\'s already the time for this order.';

  @override
  String get rescheduleOrderErrorGeneric =>
      'Couldn\'t change the time. Please try again.';

  @override
  String get rescheduleOrderDeliveryChanged => 'Delivery time changed';

  @override
  String get rescheduleOrderPickupChanged => 'Pickup time changed';

  @override
  String get rescheduleOrderTimeRefused =>
      'That time isn\'t available any more. Please pick another.';

  @override
  String get rescheduleOrderSlotFull =>
      'That pickup time just filled up. Please pick another. Your current time is unchanged.';

  @override
  String get rescheduleOrderTitle => 'Change pickup time';

  @override
  String get rescheduleOrderBookedFor => 'Booked for';

  @override
  String rescheduleOrderCurrentPickup(String when) {
    return 'Pickup $when';
  }

  @override
  String rescheduleOrderCurrentDelivery(String when) {
    return 'Delivery $when';
  }

  @override
  String rescheduleOrderTimesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can change this time $count more times.',
      one: 'You can change this time 1 more time.',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderDeliveryKept =>
      'Your delivery time stays as booked.';

  @override
  String rescheduleOrderDeliveryMoved(String when) {
    return 'Your delivery moved to $when so it comes after the new pickup. You can pick another time.';
  }

  @override
  String get rescheduleOrderReview => 'Review change';

  @override
  String get rescheduleOrderPickDifferent =>
      'Pick a different time to continue.';

  @override
  String get rescheduleOrderStartedTitle => 'The time can\'t be changed now';

  @override
  String get rescheduleOrderStartedBody =>
      'The time can only be changed before your clothes are picked up. Call us if you need help.';

  @override
  String get rescheduleOrderUsedTitle => 'You\'ve used all your changes';

  @override
  String rescheduleOrderUsedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You\'ve already changed this time $count times. Call us if you need another change.',
      one: 'You\'ve already changed this time once. Call us if you need another change.',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderClosedTitle => 'The time can\'t be changed';

  @override
  String get rescheduleOrderClosedBody =>
      'Call us if you need help with this order.';

  @override
  String get rescheduleOrderCallUs => 'Call us';

  @override
  String get rescheduleOrderBackToOrder => 'Back to order';

  @override
  String get rescheduleOrderPickup => 'Pickup';

  @override
  String get rescheduleOrderDelivery => 'Delivery';

  @override
  String rescheduleOrderWas(String when) {
    return 'Was $when';
  }

  @override
  String get rescheduleOrderConfirmPickupTitle => 'Change your pickup time?';

  @override
  String get rescheduleOrderConfirmDeliveryTitle =>
      'Change your delivery time?';

  @override
  String get rescheduleOrderPricesSame => 'Your prices stay the same.';

  @override
  String rescheduleOrderDeliveryStays(String when) {
    return 'Delivery stays $when.';
  }

  @override
  String get rescheduleOrderPartnerAssigned =>
      'Our team is already scheduled for this pickup. We\'ll update them for the new time.';

  @override
  String get rescheduleOrderLastChange =>
      'This is your last change for this order.';

  @override
  String rescheduleOrderChangesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can change it $count more times after this.',
      one: 'You can change it once more after this.',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderConfirm => 'Confirm change';

  @override
  String get rescheduleOrderKeepCurrent => 'Keep current time';

  @override
  String get priceApprovalTitlePending => 'Your total needs your OK';

  @override
  String get priceApprovalTitleApproved => 'New total approved';

  @override
  String get priceApprovalTitleDeclined => 'New total declined';

  @override
  String get priceApprovalTitleExpired => 'Price request expired';

  @override
  String get priceApprovalTitleOther => 'Price request';

  @override
  String get priceApprovalBodyPending =>
      'Your accepted bill stays unchanged until you approve.';

  @override
  String get priceApprovalBodyApproved => 'The approved bill now applies.';

  @override
  String get priceApprovalBodyOther => 'Your original bill stands.';

  @override
  String get priceApprovalReviewButton => 'Review price change';

  @override
  String get priceApprovalErrorChanged =>
      'This request changed or expired. Close and refresh the order for the current bill.';

  @override
  String get priceApprovalErrorSave =>
      'Could not save your decision. Your accepted bill has not been changed by this screen. Try again.';

  @override
  String get priceApprovalSheetTitle => 'Review the new total';

  @override
  String get priceApprovalWhatChanged => 'What changed';

  @override
  String priceApprovalDecideBy(String deadline) {
    return 'Decide by $deadline. If you decline or do not respond, the original bill stands. Our team will contact you about the item count.';
  }

  @override
  String get priceApprovalStatusApproved =>
      'This request was approved. Open the order for your current bill.';

  @override
  String get priceApprovalStatusDeclined =>
      'This request was declined. Open the order for your current bill.';

  @override
  String get priceApprovalStatusExpired =>
      'This request expired. Open the order for your current bill.';

  @override
  String get priceApprovalStatusOther =>
      'This request is no longer waiting for your decision. Open the order for your current bill.';

  @override
  String priceApprovalApprove(String amount) {
    return 'Approve $amount';
  }

  @override
  String get priceApprovalDecline => 'Decline new total';

  @override
  String get priceApprovalUnitPairs => ' pairs';

  @override
  String get priceApprovalUnitSets => ' sets';

  @override
  String get priceApprovalTagNew => 'New';

  @override
  String get priceApprovalTagRemoved => 'Removed';

  @override
  String get priceApprovalItems => 'Items';

  @override
  String get priceApprovalDiscount => 'Discount';

  @override
  String get priceApprovalTravelCharge => 'Travel charge';

  @override
  String get priceApprovalAcceptedTotal => 'Accepted total';

  @override
  String get priceApprovalIncrease => 'Increase';

  @override
  String get priceApprovalDecrease => 'Decrease';

  @override
  String get priceApprovalNewTotal => 'New total';

  @override
  String priceApprovalAmountWas(String amount, String previous) {
    return '$amount, was $previous';
  }

  @override
  String get orderConfirmedTitle => 'Pickup booked';

  @override
  String orderConfirmedWhenToday(String window) {
    return 'Our team will come today between $window. We\'ll tell you when we\'re on the way.';
  }

  @override
  String orderConfirmedWhenDay(String day, String window) {
    return 'Our team will come on $day between $window. We\'ll tell you when we\'re on the way.';
  }

  @override
  String orderConfirmedWindow(String from, String to) {
    return '$from and $to';
  }

  @override
  String get orderConfirmedTrack => 'Track order';

  @override
  String get orderConfirmedBackHome => 'Back to home';

  @override
  String get orderConfirmedPickup => 'Pickup';

  @override
  String get orderConfirmedDelivery => 'Delivery';

  @override
  String get orderConfirmedStep1Title => 'Collected from your door';

  @override
  String get orderConfirmedStep1Body =>
      'We collect your clothes in the window you picked.';

  @override
  String get orderConfirmedStep2Title => 'Ironed at our workshop';

  @override
  String get orderConfirmedStep2Body => 'Track each step from the Orders tab.';

  @override
  String get orderConfirmedStep3Title => 'Brought back to you';

  @override
  String get orderConfirmedStep3Body => 'We deliver in the window you chose.';

  @override
  String get orderConfirmedNextTitle => 'What happens next';

  @override
  String orderConfirmedPaid(String amount) {
    return 'Paid $amount';
  }

  @override
  String orderConfirmedPayAtDelivery(String amount) {
    return 'Pay $amount after delivery (cash or UPI)';
  }

  @override
  String get orderConfirmedPaymentPending => 'Payment pending';

  @override
  String get ordersScreenTitle => 'Orders';

  @override
  String get ordersScreenFilterLabel => 'Order filter';

  @override
  String ordersScreenActiveCount(int count) {
    return 'Active ($count)';
  }

  @override
  String get ordersScreenActive => 'Active';

  @override
  String get ordersScreenPast => 'Past';

  @override
  String get ordersScreenLoadError => 'Couldn\'t load your orders';

  @override
  String get ordersScreenOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get ordersScreenTryLater => 'Please try again in a moment.';

  @override
  String get ordersScreenNoActiveTitle => 'Nothing on its way right now';

  @override
  String get ordersScreenNoActiveBody =>
      'Your ongoing pickups appear here. Start a new pickup from Home.';

  @override
  String get ordersScreenGoHome => 'Go to Home';

  @override
  String get ordersScreenNoPastTitle => 'No past orders yet';

  @override
  String get ordersScreenNoPastBody =>
      'Delivered and cancelled orders show up here.';

  @override
  String get ordersScreenLoadMoreFailed => 'Couldn\'t load more. Try again';

  @override
  String get ordersScreenLoading => 'Loading your orders';

  @override
  String ratingCardReport(int stars) {
    return 'Rated $stars★';
  }

  @override
  String ratingCardReportWithNote(int stars, String note) {
    return 'Rated $stars★: $note';
  }

  @override
  String ratingCardRateTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rate $count stars',
      one: 'Rate 1 star',
    );
    return '$_temp0';
  }

  @override
  String ratingCardRatedSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You rated this order $count stars',
      one: 'You rated this order 1 star',
    );
    return '$_temp0';
  }

  @override
  String get ratingCardErrorClosed => 'Ratings close 14 days after delivery.';

  @override
  String get ratingCardErrorOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get ratingCardErrorSave =>
      'Couldn\'t save your rating. Please try again.';

  @override
  String get ratingCardThanksLow => 'Thanks. Tell us what went wrong.';

  @override
  String get ratingCardThanks => 'Thanks for rating us!';

  @override
  String get ratingCardSaved => 'Thanks for rating this order.';

  @override
  String get ratingCardTitle => 'How did we do?';

  @override
  String get ratingCardSubtitle => 'Rate this order. It helps us improve.';

  @override
  String get ratingCardCommentLow => 'What went wrong? (optional)';

  @override
  String get ratingCardCommentHigh => 'Anything to add? (optional)';

  @override
  String get ratingCardSubmit => 'Submit rating';

  @override
  String get ratingCardYourRating => 'Your rating';

  @override
  String get cancelOrderReasonNotHome => 'I won\'t be at home';

  @override
  String get cancelOrderReasonMistake => 'I booked by mistake';

  @override
  String get cancelOrderReasonTime => 'The time doesn\'t suit me';

  @override
  String get cancelOrderReasonOther => 'Something else';

  @override
  String get cancelOrderErrorOffline =>
      'You\'re offline. Nothing was cancelled. Check your connection and try again.';

  @override
  String get cancelOrderErrorPickedUp =>
      'Your clothes have already been picked up, so this order can no longer be cancelled. Call us if you need help.';

  @override
  String get cancelOrderErrorGeneric =>
      'Couldn\'t cancel the order. Please try again.';

  @override
  String get cancelOrderTitle => 'Cancel this order?';

  @override
  String get cancelOrderSubtitle =>
      'Tell us why (optional). It helps us improve.';

  @override
  String cancelOrderPaidNote(String amount) {
    return 'You paid $amount online. After cancellation, contact support to confirm the refund status.';
  }

  @override
  String get cancelOrderNothingCharged =>
      'Nothing has been charged, so there\'s nothing to refund.';

  @override
  String get cancelOrderConfirm => 'Cancel order';

  @override
  String get cancelOrderKeep => 'Keep order';

  @override
  String get cancelOrderRescheduleInstead => 'Change the time instead';

  @override
  String payDueCashOk(String amount) {
    return 'OK. Pay $amount after delivery, in cash or by UPI.';
  }

  @override
  String get payDueErrorOffline => 'You\'re offline. Please try again.';

  @override
  String get payDueErrorCash =>
      'Couldn\'t switch to pay after delivery. Please try again.';

  @override
  String payDueTitle(String amount, String orderNumber) {
    return 'Pay $amount for $orderNumber';
  }

  @override
  String payDueSubtitle(String pieces, String when) {
    return '$pieces. Delivery $when.';
  }

  @override
  String get payDueOnlineTitle => 'Pay online now';

  @override
  String get payDueOnlineBody => 'UPI, cards and netbanking';

  @override
  String get payDueCashTitle => 'Pay after delivery (cash or UPI)';

  @override
  String get payDueCashBody => 'Pay our team when the clothes come back';

  @override
  String payDuePayOnline(String amount) {
    return 'Pay $amount';
  }

  @override
  String payDuePayCash(String amount) {
    return 'Pay $amount after delivery';
  }

  @override
  String get payDueSecure => 'Secure payment by Razorpay';

  @override
  String get payDueCashNote =>
      'You pay when your clothes are delivered, in cash or by UPI';

  @override
  String get quantitiesPerPiece => 'per piece';

  @override
  String get quantitiesPerPair => 'per pair';

  @override
  String get quantitiesPerSet => 'per set';

  @override
  String get quantitiesPerKg => 'per kg (whole kg increments)';

  @override
  String get quantitiesPerUnit => 'per unit';

  @override
  String quantitiesItems(int count, String quantity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$quantity items',
      one: '$quantity item',
    );
    return '$_temp0';
  }

  @override
  String quantitiesPairs(int count, String quantity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$quantity pairs',
      one: '$quantity pair',
    );
    return '$_temp0';
  }

  @override
  String quantitiesSets(int count, String quantity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$quantity sets',
      one: '$quantity set',
    );
    return '$_temp0';
  }

  @override
  String quantitiesKg(String quantity) {
    return '$quantity kg';
  }

  @override
  String quantitiesUnits(String quantity) {
    return '$quantity units';
  }

  @override
  String get orderStatusBooked => 'Booked';

  @override
  String get orderStatusPartnerAssigned => 'Team assigned';

  @override
  String get orderStatusPickedUp => 'Picked up';

  @override
  String get orderStatusBeingCleaned => 'Being cleaned';

  @override
  String get orderStatusCheckedAndReady => 'Checked and ready';

  @override
  String get orderStatusOutForDeliverySoon => 'Out for delivery soon';

  @override
  String get orderStatusOutForDelivery => 'Out for delivery';

  @override
  String get orderStatusDelivered => 'Delivered';

  @override
  String get orderStatusCancelled => 'Cancelled';

  @override
  String get orderStatusUpdating => 'Updating';

  @override
  String get orderMissedLabel => 'Missed pickup';

  @override
  String get orderMissedHeadlinePickNewTime =>
      'Missed pickup · pick a new time';

  @override
  String get orderMissedHeadlineContactUs => 'Missed pickup · contact us';

  @override
  String get orderMissedPickNewTime => 'Pick a new time';

  @override
  String get orderMissedTrack => 'Track';

  @override
  String get slotsMorning => 'Morning';

  @override
  String get slotsAfternoon => 'Afternoon';

  @override
  String get slotsEvening => 'Evening';

  @override
  String get slotsSlot => 'Slot';

  @override
  String get slotsTodayInSentence => 'today';

  @override
  String get slotsTomorrowInSentence => 'tomorrow';

  @override
  String get orderTextPaidOnlineAndCash => 'Paid online and in cash';

  @override
  String get orderTextPaidInCash => 'Paid in cash';

  @override
  String get orderTextPaidOnline => 'Paid online';

  @override
  String get orderTextPaymentReceived => 'Payment received';

  @override
  String get orderTextRefundMethodOnline => 'Original online payment';

  @override
  String get orderTextRefundMethodCash => 'Cash';

  @override
  String get orderTextRefundMethodBank => 'Bank transfer';

  @override
  String get orderTextRefundMethodOther => 'Refund';

  @override
  String get orderTextRefundPending => 'Pending';

  @override
  String get orderTextRefundCompleted => 'Completed';

  @override
  String get orderTextRefundFailed => 'Failed';

  @override
  String get orderTextRefundUnknown => 'Confirm with support';

  @override
  String orderTextRefundGap(String amount) {
    return '$amount has no confirmed refund. Contact support for the current status.';
  }

  @override
  String orderTextRefundedSentence(String amount) {
    return '$amount refunded.';
  }

  @override
  String orderTextRefundPendingSentence(String amount) {
    return '$amount refund pending.';
  }

  @override
  String get orderTextNothingCharged => 'Nothing charged';

  @override
  String get orderTextTravelChargeKept => 'Travel charge kept';

  @override
  String orderTextRefunded(String amount) {
    return '$amount refunded';
  }

  @override
  String get orderTextRefundPendingShort => 'Refund pending';

  @override
  String orderTextDue(String amount) {
    return '$amount due';
  }

  @override
  String get orderTextPaid => 'Paid';

  @override
  String get orderTimelineBooked => 'Booked';

  @override
  String get orderTimelinePickedUp => 'Picked up';

  @override
  String get orderTimelineCleaning => 'Cleaning';

  @override
  String get orderTimelineOutForDelivery => 'Out for delivery';

  @override
  String get orderTimelineDelivered => 'Delivered';

  @override
  String orderTimelinePickupMissedOn(String day) {
    return 'Pickup missed on $day';
  }

  @override
  String orderTimelineLookingSince(String time) {
    return 'Scheduling your pickup since $time';
  }

  @override
  String get orderTimelineFindingPartner => 'Scheduling your pickup';

  @override
  String get orderTimelinePartnerAssigned => 'Team assigned';

  @override
  String orderTimelineCounted(String pieces) {
    return '$pieces counted';
  }

  @override
  String get orderTimelineBeingCleaned => 'Being cleaned';

  @override
  String get orderTimelineCheckedReady =>
      'Checked by hand · ready for delivery';

  @override
  String orderTimelineCheckedAt(String time) {
    return 'Checked by hand $time';
  }

  @override
  String get orderTimelineOnTheWay => 'On the way';

  @override
  String orderTimelineYourPartnerLeftAt(String time) {
    return 'Our team left at $time';
  }

  @override
  String orderTimelineNamedPartnerLeftAt(String name, String time) {
    return '$name left at $time';
  }

  @override
  String orderTimelineNowMissed(String day) {
    return 'We missed your pickup on $day.';
  }

  @override
  String get orderTimelineNowStillFinding =>
      'We\'re still arranging your pickup.';

  @override
  String get orderTimelineNowLiningUp => 'We\'re lining up your pickup.';

  @override
  String get orderTimelineNowPartnerOnWay =>
      'Our team is on the way to collect your clothes.';

  @override
  String get orderTimelineNowToWorkshop =>
      'Your clothes are on their way to our workshop.';

  @override
  String get orderTimelineNowBeingWashed =>
      'Your clothes are being washed, ironed and cared for.';

  @override
  String get orderTimelineNowCheckedPacked =>
      'Every piece has been checked by hand and packed.';

  @override
  String get orderTimelineNowBringingBack =>
      'Our team will bring your clothes back soon.';

  @override
  String get orderTimelineNowOnWayBack =>
      'Your clothes are on their way back to you.';

  @override
  String get orderTimelineNowDelivered =>
      'Delivered: fresh clothes, ready to wear.';

  @override
  String get orderTimelineNowCancelled => 'This order was cancelled.';

  @override
  String get orderTimelineNowUpdating => 'We\'re updating this order.';

  @override
  String get addressCardDefault => 'Default';

  @override
  String get addressCardNotInArea => 'Not in our area yet';

  @override
  String addressCardEditTooltip(String label) {
    return 'Edit $label address';
  }

  @override
  String cartBarItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get cartBarReviewBasket => 'Review basket';

  @override
  String get idSelectFieldChooseOne => 'Choose one';

  @override
  String itemStepperAddName(String name) {
    return 'Add $name';
  }

  @override
  String itemStepperInBasket(String name, int quantity) {
    return '$name, $quantity in basket';
  }

  @override
  String itemStepperRemoveOne(String name) {
    return 'Remove one $name';
  }

  @override
  String itemStepperAddOne(String name) {
    return 'Add one $name';
  }

  @override
  String get orderCardCancelled => 'Cancelled';

  @override
  String get orderCardCancelledBeforePickup => 'Cancelled before pickup';

  @override
  String get orderCardPickNewTime => 'Pick a new time';

  @override
  String get orderCardPayNow => 'Pay now';

  @override
  String get orderCardDetails => 'Details';

  @override
  String get orderCardTrack => 'Track';

  @override
  String get orderCardPickedUp => 'Picked up';

  @override
  String get orderCardPickupMissed => 'Pickup missed';

  @override
  String get orderCardPickup => 'Pickup';

  @override
  String get orderCardDelivery => 'Delivery';

  @override
  String get orderCardAfterNewPickup => 'After the new pickup';

  @override
  String get orderCardDeliveryEstimateMissed => 'Delivery estimate missed';

  @override
  String get orderCardBookAgain => 'Book again';

  @override
  String get orderCardPaid => 'Paid';

  @override
  String orderCardDue(String amount) {
    return '$amount due';
  }

  @override
  String get orderCardPayAtDelivery => 'Pay after delivery';

  @override
  String get orderTimelineProgressComplete => 'Order progress, complete';

  @override
  String orderTimelineProgressStep(int step, int total, String title) {
    return 'Order progress, step $step of $total: $title';
  }

  @override
  String orderTimelineEstimated(String when) {
    return 'Estimated · $when';
  }

  @override
  String otpInputLabel(int count) {
    return 'Verification code, $count digits';
  }

  @override
  String get policyLinksAgree => 'By continuing, you agree to our';

  @override
  String get policyLinksTerms => 'Terms of service';

  @override
  String get policyLinksPrivacy => 'Privacy policy';

  @override
  String reviewRowChange(String thing) {
    return 'Change $thing';
  }

  @override
  String slotPickerTodayDate(String date) {
    return 'Today, $date';
  }

  @override
  String get slotPickerClosed => 'Closed';

  @override
  String get surfacesLogoTagline => 'IronDost. Wash, iron, deliver.';

  @override
  String idButtonLoading(String label) {
    return '$label, loading';
  }

  @override
  String get issuesLateDelivery => 'Late delivery';

  @override
  String get issuesMissedPickup => 'Missed pickup';

  @override
  String get issuesDamaged => 'Damaged garment';

  @override
  String get issuesMissing => 'Missing garment';

  @override
  String get issuesQuality => 'Cleaning or ironing quality';

  @override
  String get issuesBilling => 'Bill or payment';

  @override
  String get issuesPartner => 'Pickup or delivery team';

  @override
  String get issuesOther => 'Something else';

  @override
  String get issuesStatusOpen => 'Open';

  @override
  String get issuesStatusSeen => 'Seen by our team';

  @override
  String get issuesStatusResolved => 'Resolved';

  @override
  String get issuesStatusRejected => 'Closed with an explanation';

  @override
  String get issuesStatusUnknown => 'Check with support';

  @override
  String get issueScreensMaybeSent =>
      'Your last report may have been sent. Retry the same report to confirm it, or check Your reports.';

  @override
  String get issueScreensCouldNotOpenPhotos =>
      'Could not open photos. You can still send a report without a photo.';

  @override
  String get issueScreensPhotoTooBig => 'Choose a photo smaller than 8 MB.';

  @override
  String issueScreensUploadingPercent(int percent) {
    return 'Uploading photo $percent%';
  }

  @override
  String get issueScreensUploading => 'Uploading photo…';

  @override
  String get issueScreensUploadStopped =>
      'Photo upload stopped. Retry or remove the pending photo before sending.';

  @override
  String get issueScreensChooseType => 'Choose a problem type.';

  @override
  String get issueScreensDescribe => 'Describe the problem.';

  @override
  String get issueScreensNeedsCorrection =>
      'The report needs a correction. Your draft is kept.';

  @override
  String get issueScreensCouldNotConfirm =>
      'Could not confirm this report. Retry sends the same details without creating a duplicate. You can also check Your reports.';

  @override
  String get issueScreensReportTitle => 'Report a problem';

  @override
  String get issueScreensOrderLoadTitle => 'Couldn\'t load this order';

  @override
  String get issueScreensOrderLoadBody => 'Try again before sending a report.';

  @override
  String get issueScreensTellUs => 'Tell us what happened';

  @override
  String get issueScreensProblemType => 'Problem type';

  @override
  String get issueScreensWhatWentWrong => 'What went wrong?';

  @override
  String get issueScreensWhatHappened => 'What happened?';

  @override
  String get issueScreensWhatHappenedHelp =>
      'Include the garment and any details that help us check.';

  @override
  String get issueScreensPhotosLabel => 'Photos (optional, up to 5)';

  @override
  String get issueScreensSelectedPhoto => 'Selected garment photo';

  @override
  String issueScreensUploadedPhoto(int number) {
    return 'Uploaded photo $number';
  }

  @override
  String issueScreensRemoveUploadedPhoto(int number) {
    return 'Remove uploaded photo $number';
  }

  @override
  String issueScreensPendingPhoto(String fileName) {
    return 'Pending photo: $fileName';
  }

  @override
  String get issueScreensRemovePendingPhoto => 'Remove pending photo';

  @override
  String get issueScreensAddPhotos => 'Add photos';

  @override
  String get issueScreensStopUpload => 'Stop upload';

  @override
  String get issueScreensRetryUpload => 'Retry photo upload';

  @override
  String get issueScreensFollowReplies =>
      'You can follow replies and the status under Your reports.';

  @override
  String get issueScreensPendingBlocksSend =>
      'Upload or remove pending photos to send.';

  @override
  String get issueScreensSendReport => 'Send report';

  @override
  String get issueScreensRetrySameReport => 'Retry same report';

  @override
  String get issueScreensYourReports => 'Your reports';

  @override
  String get issueScreensReportsLoadTitle => 'Couldn\'t load reports';

  @override
  String get issueScreensNoReportsTitle => 'No reports yet';

  @override
  String get issueScreensNoReportsBody =>
      'Open an order and choose Report a problem if you need help with it.';

  @override
  String get issueScreensReport => 'Report';

  @override
  String get issueScreensPrevious => 'Previous';

  @override
  String get issueScreensNext => 'Next';

  @override
  String get issueScreensReplyFailed =>
      'Could not send your reply. Your text is kept. Try again.';

  @override
  String get issueScreensReportDetails => 'Report details';

  @override
  String get issueScreensReportLoadTitle => 'Couldn\'t load this report';

  @override
  String get issueScreensReportLoadBody =>
      'It may be unavailable or your connection may be offline.';

  @override
  String issueScreensReportId(String id) {
    return 'Report $id';
  }

  @override
  String issueScreensFirstResponse(String time) {
    return 'First response target: $time';
  }

  @override
  String get issueScreensEvidencePhoto => 'Garment evidence photo';

  @override
  String get issueScreensPhotoLoadFailed =>
      'Photo could not load. Pull to refresh or try again later.';

  @override
  String get issueScreensNoReplies => 'No replies yet. Your report is saved.';

  @override
  String get issueScreensTeam => 'IronDost team';

  @override
  String get issueScreensYou => 'You';

  @override
  String issueScreensResolution(String note) {
    return 'Resolution: $note';
  }

  @override
  String issueScreensRemedy(String amount) {
    return 'Agreed remedy: $amount. Any refund shows under Refunds on the order.';
  }

  @override
  String get issueScreensReplyLabel => 'Reply to the team';

  @override
  String get issueScreensSendReply => 'Send reply';

  @override
  String get issueScreensRefresh => 'Refresh report';

  @override
  String get supportNoPhoneApp => 'Couldn\'t open the phone app';

  @override
  String get supportNoEmailApp => 'Couldn\'t open the email app';

  @override
  String get supportNoWhatsapp => 'Couldn\'t open WhatsApp';

  @override
  String get supportCopyHint =>
      'Copy the contact and use another app, or try the other support channel.';

  @override
  String get supportCopyContact => 'Copy contact';

  @override
  String get supportContactCopied => 'Contact copied';

  @override
  String get supportEmailSupport => 'Email support';

  @override
  String get supportCallSupport => 'Call support';

  @override
  String get notificationChannelsOrderUpdates => 'Order updates';

  @override
  String get notificationChannelsOrderUpdatesDescription =>
      'Pickup, ironing, delivery and payment updates for your orders.';

  @override
  String get notificationChannelsOffers => 'Offers';

  @override
  String get notificationChannelsOffersDescription =>
      'Discounts and offers from IronDost.';

  @override
  String get notificationPermissionTitle => 'Know when we\'re at your door';

  @override
  String get notificationPermissionBody =>
      'Get pickup, delivery and order updates. Notifications may also include available offers. You can turn them off in your device settings.';

  @override
  String get notificationPermissionTurnOn => 'Turn on notifications';

  @override
  String get notificationPermissionNotNow => 'Not now';

  @override
  String get notificationPermissionPreviewApp => 'IronDost · now';

  @override
  String get notificationPermissionPreviewBody =>
      'Our team is on the way to collect your clothes.';

  @override
  String get appShellHome => 'Home';

  @override
  String get appShellOrders => 'Orders';

  @override
  String get appShellBasket => 'Basket';

  @override
  String get appShellProfile => 'Profile';

  @override
  String appShellTabWithBadge(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tab, $count items',
      one: '$tab, 1 item',
    );
    return '$_temp0';
  }

  @override
  String get appShellView => 'View';

  @override
  String get offlineBannerMessage =>
      'You\'re offline. Some things may be out of date.';

  @override
  String get offlineBannerRetry => 'Retry';

  @override
  String get systemScreensGettingReady =>
      'Getting things ready. The first open can take a minute.';

  @override
  String get systemScreensOfflineTitle => 'You\'re offline';

  @override
  String get systemScreensOfflineBody =>
      'Check your Wi-Fi or mobile data, then try again.';

  @override
  String get systemScreensDownTitle => 'We\'ll be right back';

  @override
  String get systemScreensDownBody =>
      'IronDost isn\'t responding right now. We can\'t check your order status. Please try again in a few minutes.';

  @override
  String systemScreensCall(String phone) {
    return 'Call $phone';
  }

  @override
  String get systemScreensUpdateLinkFailed =>
      'Couldn’t open the update link. Contact support for help updating.';

  @override
  String get systemScreensUpdateTitle => 'Update to continue';

  @override
  String get systemScreensUpdateBody =>
      'This version of IronDost is no longer supported. Install the latest version to continue.';

  @override
  String get systemScreensUpdateLinkUnavailable =>
      'The update link is unavailable. Contact support for help.';

  @override
  String systemScreensVersions(String installed, String latest) {
    return 'You have $installed · Latest is $latest';
  }

  @override
  String get systemScreensUpdateNow => 'Update now';

  @override
  String get systemScreensContactSupport => 'Contact support';

  @override
  String get systemScreensPausedTitle => 'Your account is paused';

  @override
  String get systemScreensPausedBody =>
      'You can\'t book pickups right now. Call or email us and we\'ll sort it out.';

  @override
  String get systemScreensEmailSupport => 'Email support';

  @override
  String get systemScreensLogOut => 'Log out';

  @override
  String get homeScreenWashFold => 'Wash & Fold';

  @override
  String get homeScreenDryCleaning => 'Dry Cleaning';

  @override
  String get homeScreenWashIron => 'Wash & Iron';

  @override
  String get homeScreenHomeBulky => 'Blankets & curtains';

  @override
  String get homeScreenQuiltsSofa => 'Quilts, sofa covers, soft toys';

  @override
  String get homeScreenShirtsKurtas => 'Shirts, trousers, kurtas';

  @override
  String get homeScreenEverydayClothes => 'Everyday clothes, towels';

  @override
  String get homeScreenShirtsSarees => 'Shirts, sarees, trousers';

  @override
  String get homeScreenSareesSuits => 'Sarees, suits, sherwanis';

  @override
  String get homeScreenWashedIroned => 'Washed and ironed';

  @override
  String get homeScreenWashedFolded => 'Washed and folded';

  @override
  String homeScreenFromPrice(String price) {
    return 'From $price';
  }

  @override
  String homeScreenBackInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Back in $days days',
      one: 'Back tomorrow',
    );
    return '$_temp0';
  }

  @override
  String scheduleExpressTitle(int percent) {
    return 'Express · back the next day · +$percent%';
  }

  @override
  String scheduleExpressBody(int hours, int percent, String minFee) {
    return 'Delivery from $hours hours after pickup. The Express charge is $percent% of your items, at least $minFee.';
  }

  @override
  String get quoteBillExpressCharge => 'Express charge';

  @override
  String get orderBillExpressCharge => 'Express charge';

  @override
  String get priceApprovalExpressCharge => 'Express charge';

  @override
  String get orderExpressBadge => 'Express';

  @override
  String get orderExpressBadgeSemantics => 'Express order, back the next day';

  @override
  String get deliveryCodeTitle => 'Delivery code';

  @override
  String get deliveryCodeHint => 'Share it with our team at the door.';

  @override
  String deliveryCodeSemantics(String digits) {
    return 'Delivery code $digits. Share it with our team at the door.';
  }

  @override
  String deliveryCodeCompact(String code) {
    return 'Delivery code $code · share it at the door';
  }

  @override
  String deliveryPhotoHeadline(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delivery photos',
      one: 'Delivery photo',
    );
    return '$_temp0 · $time';
  }

  @override
  String get deliveryPhotoHint =>
      'Taken by our team when handing over your clothes.';

  @override
  String deliveryPhotoLabel(int index, int total) {
    return 'Delivery photo $index of $total';
  }

  @override
  String get updatePromptTitle => 'A new version is ready';

  @override
  String get updatePromptBody =>
      'Update IronDost for the latest fixes and features.';

  @override
  String get updatePromptAction => 'Update';

  @override
  String get updatePromptDismiss => 'Dismiss update notice';

  @override
  String get accountUpdateAvailable => 'Update available';

  @override
  String get basketScreenWhen => 'Pickup and delivery';

  @override
  String get basketScreenContinueCheckout => 'Continue to checkout';

  @override
  String get checkoutScreenAddAddressHint =>
      'Add your pickup address to continue';

  @override
  String get basketScreenPickTimeHint => 'Choose a pickup time to continue';

  @override
  String bookingStepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String duesBannerOne(String amount, String orderNumber) {
    return '$amount is due for order $orderNumber';
  }

  @override
  String duesBannerMany(String amount, int count) {
    return '$amount is due across $count orders';
  }

  @override
  String get duesBannerBody => 'Please pay before booking a new pickup.';

  @override
  String get duesBannerPayNow => 'Pay now';

  @override
  String get duesBlockTitle => 'Payment due';

  @override
  String duesBlockBody(String amount, String orderNumber) {
    return 'Please pay $amount for order $orderNumber before booking a new pickup';
  }

  @override
  String get paymentReceiptScreenUpi => 'UPI';

  @override
  String get orderTextPaidByUpi => 'Paid by UPI';

  @override
  String get appleSignInUnavailable =>
      'Apple sign-in isn\'t set up in this build yet. Sign in with your mobile number.';

  @override
  String get appleSignInFailed =>
      'Couldn\'t sign in with Apple. Try again, or use your mobile number.';

  @override
  String get appleSignInContinue => 'Sign in with Apple';

  @override
  String cartBarFreePickupShortfall(String amount) {
    return '$amount more for free travel';
  }

  @override
  String get homeScreenBasketWaiting => 'Your basket is waiting';

  @override
  String get homeScreenBookSameAgain => 'Book the same again';

  @override
  String get homeScreenBookAgainAction => 'Book';

  @override
  String get ratingCardPickTags => 'Tap any that apply';

  @override
  String get ratingTagOnTime => 'On time';

  @override
  String get ratingTagWellPressed => 'Well pressed';

  @override
  String get ratingTagClean => 'Clean';

  @override
  String get ratingTagFriendly => 'Friendly';

  @override
  String get ratingTagLate => 'Late';

  @override
  String get ratingTagStainLeft => 'Stain left';

  @override
  String get ratingTagWrongCount => 'Wrong count';

  @override
  String get ratingTagDamaged => 'Damaged';

  @override
  String get ratingTagCreased => 'Still creased';

  @override
  String get ratingCardWhatsApp => 'Tell us on WhatsApp';
}
