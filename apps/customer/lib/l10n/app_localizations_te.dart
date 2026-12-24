// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get accountTitle => 'ప్రొఫైల్';

  @override
  String get accountNoMobile => 'ఇంకా మొబైల్ నంబర్ లేదు';

  @override
  String get accountEditProfile => 'ప్రొఫైల్ మార్చండి';

  @override
  String get accountSavedAddresses => 'సేవ్ చేసిన అడ్రస్‌లు';

  @override
  String get accountNotifications => 'నోటిఫికేషన్లు';

  @override
  String accountUnreadNew(int count) {
    return '$count కొత్తవి';
  }

  @override
  String get accountNotificationSettings => 'నోటిఫికేషన్ సెట్టింగ్స్';

  @override
  String get accountOffers => 'ఆఫర్లు, కోడ్‌లు';

  @override
  String get accountInvite => 'ఫ్రెండ్స్‌ని ఆహ్వానించండి';

  @override
  String get accountInviteValue => '₹50 ఇవ్వండి, ₹50 పొందండి';

  @override
  String get accountReports => 'మీరు చెప్పిన సమస్యలు';

  @override
  String get accountHelp => 'సహాయం, సపోర్ట్';

  @override
  String get accountLogOut => 'లాగ్ అవుట్';

  @override
  String get accountDeleteAccount => 'అకౌంట్ డిలీట్ చేయండి';

  @override
  String get accountLogOutTitle => 'IronDost నుండి లాగ్ అవుట్ అవ్వాలా?';

  @override
  String get accountLogOutBody =>
      'మీ ఆర్డర్లు చూడటానికి మళ్ళీ సైన్ ఇన్ చేయాలి. ఈ ఫోన్‌కి ఆర్డర్ అప్‌డేట్స్ ఇక రావు.';

  @override
  String get accountStaySignedIn => 'సైన్ ఇన్‌లోనే ఉండండి';

  @override
  String get accountAddPhoneTitle => 'మొబైల్ నంబర్ ఇవ్వండి';

  @override
  String get accountAddPhoneBody => 'అవసరమైతే మేము ఈ నంబర్‌కి కాల్ చేస్తాం.';

  @override
  String get accountAddPhoneSemantics =>
      'మొబైల్ నంబర్ ఇవ్వండి. అవసరమైతే మేము ఈ నంబర్‌కి కాల్ చేస్తాం.';

  @override
  String get deleteAccountOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ అకౌంట్ డిలీట్ కాలేదు. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get deleteAccountFailed =>
      'మీ అకౌంట్ డిలీట్ కాలేదు. అది ఇంకా యాక్టివ్‌గానే ఉంది. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get deleteAccountBlockedTitle => 'ముందు మీ ఆర్డర్లు పూర్తి కావాలి';

  @override
  String get deleteAccountTitle => 'మీ అకౌంట్ డిలీట్ చేయాలా?';

  @override
  String deleteAccountBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'మీ $count ఆర్డర్లు ఇంకా జరుగుతున్నాయి. అవి డెలివరీ అయ్యాక లేదా రద్దయ్యాక మీ అకౌంట్ డిలీట్ చేయొచ్చు.',
      one: 'మీ 1 ఆర్డర్ ఇంకా జరుగుతోంది. అది డెలివరీ అయ్యాక లేదా రద్దయ్యాక మీ అకౌంట్ డిలీట్ చేయొచ్చు.',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountBody =>
      'దీనితో మీ పేరు, ఫోన్ నంబర్, అడ్రస్‌లు తీసేస్తాం. పాత ఆర్డర్లు మీ వివరాలు లేకుండా మా రికార్డుల్లో ఉంటాయి.';

  @override
  String get deleteAccountEverywhere =>
      'అన్ని ఫోన్‌లలో మీరు సైన్ అవుట్ అవుతారు. దీన్ని మళ్ళీ వెనక్కి తీసుకోలేం.';

  @override
  String get deleteAccountViewOrders => 'ఆర్డర్లు చూడండి';

  @override
  String get deleteAccountConfirm => 'అకౌంట్ డిలీట్ చేయండి';

  @override
  String get deleteAccountKeep => 'నా అకౌంట్ ఉంచండి';

  @override
  String get legalContentTerms => 'సర్వీస్ నిబంధనలు';

  @override
  String get legalContentPrivacy => 'ప్రైవసీ పాలసీ';

  @override
  String get legalContentCancellation => 'రద్దు & రీఫండ్‌లు';

  @override
  String get editProfileNameError => 'మీ పేరు ఇవ్వండి.';

  @override
  String get editProfileEmailError =>
      'సరైన ఈమెయిల్ ఇవ్వండి, ఉదా. you@example.com.';

  @override
  String get editProfileSaved => 'ప్రొఫైల్ సేవ్ అయింది';

  @override
  String get accountOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get editProfileSaveFailed => 'సేవ్ కాలేదు. మళ్ళీ ప్రయత్నించండి.';

  @override
  String get editProfileTitle => 'ప్రొఫైల్ మార్చండి';

  @override
  String get editProfileFullName => 'పూర్తి పేరు';

  @override
  String get editProfileEmailLabel => 'ఈమెయిల్ (ఇష్టమైతే)';

  @override
  String get editProfileEmailHelp => 'రసీదుల కోసం.';

  @override
  String get editProfileSaveChanges => 'మార్పులు సేవ్ చేయండి';

  @override
  String get editProfileMobileNumber => 'మొబైల్ నంబర్';

  @override
  String get editProfileNoPhone =>
      'ఇంకా ఇవ్వలేదు. పికప్ సమయంలో మేము ఈ నంబర్‌కే కాల్ చేస్తాం, కాబట్టి బుక్ చేసే ముందు ఇది కావాలి.';

  @override
  String get editProfilePartnerCalls =>
      'అవసరమైతే మేము ఈ నంబర్‌కి కాల్ చేస్తాం.';

  @override
  String get editProfileAddMobile => 'మొబైల్ నంబర్ ఇవ్వండి';

  @override
  String get editProfileChangeMobile => 'మొబైల్ నంబర్ మార్చండి';

  @override
  String editProfileLockedSemantics(String phone) {
    return 'మొబైల్ నంబర్, $phone, మార్చలేరు';
  }

  @override
  String get editProfileLockedHelp =>
      'ఈ నంబర్‌తోనే మీరు సైన్ ఇన్ అవుతారు. మార్చాలంటే సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get editProfileContactSupport => 'సపోర్ట్‌ని సంప్రదించండి';

  @override
  String get helpFaqReturnQ => 'నా బట్టలు ఎప్పుడు తిరిగి వస్తాయి?';

  @override
  String helpFaqReturnA(int hours) {
    return 'చెక్‌అవుట్‌లో మీకు వీలైన డెలివరీ సమయం ఎంచుకోండి. పికప్ అయ్యాక కనీసం $hours గంటల తర్వాతే డెలివరీ స్లాట్లు ఉంటాయి.';
  }

  @override
  String helpFaqReturnByService(String note) {
    return 'ఇది సర్వీస్‌పై ఆధారపడి ఉంటుంది. $note డెలివరీ సమయాన్ని చెక్‌అవుట్‌లో ఎంచుకోండి.';
  }

  @override
  String get helpFaqChangeQ => 'పికప్ మార్చొచ్చా లేదా రద్దు చేయొచ్చా?';

  @override
  String get helpFaqChangeA =>
      'మీ బట్టలు పికప్ అయ్యే వరకు యాప్‌లోనే సమయం మార్చొచ్చు లేదా రద్దు చేయొచ్చు: ఆర్డర్ తెరిచి, పికప్ సమయం మార్చండి (రెండు సార్ల వరకు) లేదా ఆర్డర్ రద్దు చేయండి నొక్కండి. పికప్ అయ్యాక మాకు కాల్ చేయండి.';

  @override
  String get helpFaqDamageQ => 'ఏదైనా ఐటమ్ పాడైతే లేదా కనిపించకపోతే?';

  @override
  String get helpFaqDamageA =>
      'డెలివరీ అయిన 48 గంటల్లోపు మాకు చెప్పండి. మీ ఆర్డర్ నంబర్‌తో కాల్ లేదా ఈమెయిల్ చేయండి. మేము చూసి, రిపేర్, బదులు వేరేది లేదా రీఫండ్ ఇస్తాం.';

  @override
  String get helpFaqRefundQ => 'రీఫండ్ ఎలా వస్తుంది?';

  @override
  String get helpFaqRefundA =>
      'రద్దు చేశాక లేదా సర్వీస్‌లో సమస్య ఉంటే సపోర్ట్‌ని సంప్రదించండి. ఆమోదించిన రీఫండ్ మీరు చెల్లించిన పద్ధతికే తిరిగి వస్తుంది, సాధారణంగా 7–14 పని దినాల్లో.';

  @override
  String get helpTitle => 'సహాయం, సపోర్ట్';

  @override
  String get helpTalkToUs => 'మాతో మాట్లాడండి';

  @override
  String get helpWhatsapp => 'WhatsAppలో చాట్ చేయండి';

  @override
  String get helpWhatsappDetail => 'సాధారణంగా ఇక్కడే త్వరగా రిప్లై వస్తుంది';

  @override
  String get helpCallUs => 'కాల్ చేయండి';

  @override
  String get helpEmailUs => 'ఈమెయిల్ చేయండి';

  @override
  String get helpCommonQuestions => 'తరచుగా అడిగే ప్రశ్నలు';

  @override
  String get helpHowItWorks => 'ఇది ఎలా పనిచేస్తుంది';

  @override
  String get helpCancellation => 'రద్దు, రీఫండ్‌లు';

  @override
  String get addressFormHome => 'ఇల్లు';

  @override
  String get addressFormWork => 'ఆఫీస్';

  @override
  String get addressFormOther => 'ఇతర';

  @override
  String get addressFormHouseError => 'మీ ఫ్లాట్ లేదా ఇంటి నంబర్ ఇవ్వండి.';

  @override
  String get addressFormStreetError => 'మీ వీధి లేదా రోడ్డు పేరు ఇవ్వండి.';

  @override
  String get addressFormCityError => 'మీ సిటీ పేరు ఇవ్వండి.';

  @override
  String get addressFormStateError => 'మీ రాష్ట్రం పేరు ఇవ్వండి.';

  @override
  String get addressFormPincodeError => '6 అంకెల PIN కోడ్ ఇవ్వండి.';

  @override
  String get addressFormLabelError =>
      'ఈ అడ్రస్‌కి ఒక పేరు పెట్టండి, ఉదా. అమ్మానాన్న ఇల్లు.';

  @override
  String addressFormSavedTellMe(String place) {
    return 'అడ్రస్ సేవ్ అయింది. $placeలో పికప్ మొదలుపెట్టగానే మీకు తెలియజేస్తాం.';
  }

  @override
  String addressFormSavedTellMeFailed(String problem) {
    return 'అడ్రస్ సేవ్ అయింది. $problem హోమ్ నుండి మళ్ళీ అడగొచ్చు.';
  }

  @override
  String get addressFormSaveRejected =>
      'ఆ అడ్రస్ సేవ్ కాలేదు. వివరాలు చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get addressFormSomethingWrong =>
      'ఏదో తప్పు జరిగింది. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get addressFormDeleteTitle => 'ఈ అడ్రస్ డిలీట్ చేయాలా?';

  @override
  String get addressFormDeleteBody =>
      'పాత ఆర్డర్లలో ఇది అలాగే ఉంటుంది. ఎప్పుడైనా మళ్ళీ యాడ్ చేయొచ్చు.';

  @override
  String get addressFormDelete => 'అడ్రస్ డిలీట్ చేయండి';

  @override
  String get addressFormKeep => 'అడ్రస్ ఉంచండి';

  @override
  String get addressFormDeleteFailed =>
      'ఆ అడ్రస్ డిలీట్ కాలేదు. మళ్ళీ ప్రయత్నించండి.';

  @override
  String get addressFormEditTitle => 'అడ్రస్ మార్చండి';

  @override
  String get addressFormDetailsTitle => 'అడ్రస్ వివరాలు';

  @override
  String get addressFormThisArea => 'ఈ ఏరియా';

  @override
  String get addressFormHouseNo => 'ఫ్లాట్ లేదా ఇంటి నంబర్';

  @override
  String get addressFormBuilding => 'బిల్డింగ్ లేదా అపార్ట్‌మెంట్ (ఇష్టమైతే)';

  @override
  String get addressFormLandmark => 'ల్యాండ్‌మార్క్ (ఇష్టమైతే)';

  @override
  String get addressFormLandmarkHelp =>
      'మేము మిమ్మల్ని త్వరగా కనుక్కోవడానికి సహాయపడుతుంది.';

  @override
  String get addressFormIncomplete =>
      'పూర్తి అడ్రస్ తెలియలేదు. లేనివి నింపండి.';

  @override
  String get addressFormStreet => 'వీధి లేదా రోడ్డు';

  @override
  String get addressFormCity => 'సిటీ';

  @override
  String get addressFormState => 'రాష్ట్రం';

  @override
  String get addressFormPincode => 'PIN కోడ్';

  @override
  String get addressFormSaveAs => 'ఇలా సేవ్ చేయండి';

  @override
  String get addressFormNameThis => 'ఈ అడ్రస్‌కి పేరు';

  @override
  String get addressFormNameHint => 'ఉదా. అమ్మానాన్న ఇల్లు';

  @override
  String get addressFormDefault => 'దీన్నే నా డిఫాల్ట్ అడ్రస్‌గా వాడండి';

  @override
  String get addressFormDefaultLocked =>
      'ఇది మీ డిఫాల్ట్ పికప్ అడ్రస్. వేరే అడ్రస్ తెరిచి దాన్ని డిఫాల్ట్‌గా ఎంచుకోండి.';

  @override
  String get addressFormSaveAddress => 'అడ్రస్ సేవ్ చేయండి';

  @override
  String get addressFormPickupLocation => 'పికప్ లొకేషన్';

  @override
  String get addressFormChange => 'మార్చండి';

  @override
  String addressFormNotHereYet(String place, String consent) {
    return 'మేము ఇంకా $placeకి రాలేదు. $consent';
  }

  @override
  String get addressesTitle => 'సేవ్ చేసిన అడ్రస్‌లు';

  @override
  String get addressesOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చెక్ చేయండి.';

  @override
  String get addressesLoadFailed => 'మీ అడ్రస్‌లు లోడ్ కాలేదు.';

  @override
  String get addressesAddNew => 'కొత్త అడ్రస్ యాడ్ చేయండి';

  @override
  String get addressesPickUpFrom => 'ఎక్కడి నుండి పికప్';

  @override
  String get mapPinTitle => 'పికప్ అడ్రస్';

  @override
  String get mapPinUseLocation => 'నా ప్రస్తుత లొకేషన్ వాడండి';

  @override
  String get mapPinSearchPlace => 'ప్లేస్ వెతకండి';

  @override
  String get mapPinSearchHint => 'ఏరియా, వీధి లేదా బిల్డింగ్ వెతకండి';

  @override
  String get mapPinFinding => 'మీ లొకేషన్ చూస్తున్నాం…';

  @override
  String get mapPinWhere => 'ఎక్కడ పికప్ చేయాలి?';

  @override
  String get mapPinServiceOff => 'ఈ ఫోన్‌లో లొకేషన్ ఆఫ్‌లో ఉంది.';

  @override
  String get mapPinBlocked =>
      'సెట్టింగ్స్‌లో IronDostకి లొకేషన్ బ్లాక్ అయింది.';

  @override
  String get mapPinLocationOff =>
      'లొకేషన్ ఆఫ్‌లో ఉంది, కాబట్టి మీ అడ్రస్ వెతకండి.';

  @override
  String get mapPinDenied => 'మీరు ఎక్కడ ఉన్నారో IronDostకి కనిపించట్లేదు.';

  @override
  String get mapPinNotFound => 'మీరు ఎక్కడ ఉన్నారో కనుక్కోలేకపోయాం.';

  @override
  String get mapPinTurnOn => 'ఆన్ చేయండి';

  @override
  String get mapPinIntro =>
      'మీ అడ్రస్ వెతకండి లేదా మీ ప్రస్తుత లొకేషన్ వాడండి.';

  @override
  String get mapPinIntroMap =>
      'పిన్ మీ బిల్డింగ్ మీదకి వచ్చేలా మ్యాప్ జరపండి, లేదా మీ అడ్రస్ వెతకండి.';

  @override
  String get mapPinSearchAddress => 'అడ్రస్ వెతకండి';

  @override
  String mapPinNotHereTitle(String place) {
    return 'మేము ఇంకా $placeకి రాలేదు';
  }

  @override
  String get mapPinNotHereBody =>
      'ఇక్కడి నుండి ఇంకా పికప్ చేయట్లేదు. పికప్ బుక్ చేయడానికి వేరే లొకేషన్ ఎంచుకోండి. ఈ అడ్రస్‌ని తర్వాత కోసం సేవ్ చేసుకోవచ్చు.';

  @override
  String get mapPinChangeLocation => 'లొకేషన్ మార్చండి';

  @override
  String get mapPinTellMe => 'మీరు ఇక్కడికి వచ్చాక నాకు చెప్పండి';

  @override
  String get mapPinSaveForLater => 'తర్వాత కోసం సేవ్ చేయండి';

  @override
  String get mapPinMoveMap => 'పిన్ మీ బిల్డింగ్ మీద ఉండేలా మ్యాప్ జరపండి.';

  @override
  String get mapPinSearchAgain =>
      'ఇది సరైన చోటు కాదా? మార్చడానికి మళ్ళీ వెతకండి.';

  @override
  String get mapPinConfirm => 'లొకేషన్ కన్ఫర్మ్ చేయండి';

  @override
  String get placeSearchClear => 'క్లియర్';

  @override
  String get placeSearchIdle =>
      'మీ ఏరియా, వీధి లేదా బిల్డింగ్ పేరులో కనీసం 3 అక్షరాలు టైప్ చేయండి.';

  @override
  String get placeSearchFailed =>
      'వెతకలేకపోయాం. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get placeSearchNoMatches =>
      'ఏమీ దొరకలేదు. దగ్గర్లోని వీధి లేదా ల్యాండ్‌మార్క్ వెతికి, తర్వాత పిన్ జరపండి.';

  @override
  String get placeSearchUseMap => 'మ్యాప్‌లో ఎంచుకోండి';

  @override
  String get placeSelectedLocation => 'ఎంచుకున్న లొకేషన్';

  @override
  String get welcomeHeadline => 'డ్రై క్లీనింగ్, ఉతికి మడత, మీ ఇంటి వద్దకే.';

  @override
  String get welcomeBody =>
      'చీరలు, సూట్లు, దుప్పట్లు డ్రై క్లీనింగ్. రోజువారీ బట్టలు ఉతికి మడత. ఇస్త్రీ కూడా. ఇంటి నుంచి తీసుకెళ్లి, తిరిగి ఇస్తాం.';

  @override
  String get welcomeCareTitle => 'పికప్, డెలివరీ సమయాలు మీరే ఎంచుకోండి.';

  @override
  String get welcomeCareBody =>
      'ఆన్‌లైన్‌లో, లేదా డెలివరీ తర్వాత క్యాష్ / UPI ద్వారా చెల్లించండి.';

  @override
  String get welcomeGetStarted => 'మొదలుపెట్టండి';

  @override
  String get welcomeSeePrices => 'సైన్ ఇన్ చేయకుండా ధరలు చూడండి';

  @override
  String get googleSignInUnavailable =>
      'ఈ వెర్షన్‌లో Google సైన్ ఇన్ ఇంకా లేదు. మీ మొబైల్ నంబర్‌తో సైన్ ఇన్ చేయండి.';

  @override
  String get googleSignInFailed =>
      'Googleతో సైన్ ఇన్ కాలేదు. మళ్ళీ ప్రయత్నించండి, లేదా మీ మొబైల్ నంబర్ వాడండి.';

  @override
  String get googleSignInContinue => 'Googleతో సైన్ ఇన్ చేయండి';

  @override
  String get googleSignInOr => 'లేదా';

  @override
  String get phoneScreenInvalid => '10 అంకెల మొబైల్ నంబర్ ఇవ్వండి.';

  @override
  String get phoneScreenSendFailed =>
      'కోడ్ పంపలేకపోయాం. ఒక నిమిషం తర్వాత మళ్ళీ ప్రయత్నించండి.';

  @override
  String get phoneScreenTitle => 'మీ మొబైల్ నంబర్ ఇవ్వండి';

  @override
  String get phoneScreenSubtitle =>
      'దాన్ని చెక్ చేయడానికి 6 అంకెల కోడ్ పంపుతాం.';

  @override
  String get phoneScreenFromBasketSubtitle =>
      'పికప్ బుక్ చేయడానికి సైన్ ఇన్ చేయండి. మీ బాస్కెట్ సేవ్ అయి ఉంటుంది.';

  @override
  String get phoneScreenHelp => 'అవసరమైతే మేము ఈ నంబర్‌కి కాల్ చేస్తాం.';

  @override
  String get phoneScreenSendCode => 'కోడ్ పంపండి';

  @override
  String get otpScreenStaff =>
      'ఈ నంబర్ IronDost స్టాఫ్ అకౌంట్‌ది. వేరే నంబర్‌తో సైన్ ఇన్ చేయండి.';

  @override
  String get otpScreenLockedTitle => 'చాలా సార్లు ప్రయత్నించారు';

  @override
  String otpScreenLockedBody(String phone) {
    return 'మీ అకౌంట్ భద్రత కోసం $phoneకి కోడ్‌లు కాసేపు ఆపాం. కొద్దిసేపటి తర్వాత కొత్త కోడ్ అడగొచ్చు.';
  }

  @override
  String get otpScreenDifferentNumber => 'వేరే నంబర్ వాడండి';

  @override
  String get otpScreenIncorrect =>
      'ఆ కోడ్ తప్పు. SMS చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get otpScreenExpired =>
      'ఈ కోడ్ గడువు అయిపోయింది. కొత్త కోడ్ కోసం \'కోడ్ మళ్ళీ పంపండి\' నొక్కండి.';

  @override
  String get otpScreenCheckFailed =>
      'కోడ్ చెక్ చేయలేకపోయాం. మళ్ళీ ప్రయత్నించండి.';

  @override
  String get otpScreenTitle => 'కోడ్ ఇవ్వండి';

  @override
  String otpScreenSentTo(String phone) {
    return '$phoneకి SMS పంపాం.';
  }

  @override
  String get otpScreenChange => 'మార్చండి';

  @override
  String get otpScreenCodeLabel => '6 అంకెల కోడ్';

  @override
  String get otpScreenResend => 'కోడ్ మళ్ళీ పంపండి';

  @override
  String otpScreenResendIn(String time) {
    return '$timeలో కోడ్ మళ్ళీ పంపొచ్చు';
  }

  @override
  String get otpScreenHintIos =>
      'SMS రాగానే, కీబోర్డ్ పైన కనిపించే కోడ్‌ని నొక్కండి.';

  @override
  String get otpScreenHintAndroid => 'SMS రాగానే కోడ్ మేమే నింపుతాం.';

  @override
  String get otpScreenVerify => 'వెరిఫై చేయండి';

  @override
  String get addPhoneSaveFailed => 'మీ నంబర్ సేవ్ కాలేదు. మళ్ళీ ప్రయత్నించండి.';

  @override
  String get addPhoneChangeTitle => 'మీ మొబైల్ నంబర్ మార్చండి';

  @override
  String get addPhoneAddTitle => 'మీ మొబైల్ నంబర్ ఇవ్వండి';

  @override
  String get addPhoneSubtitle => 'అవసరమైతే మేము ఈ నంబర్‌కి కాల్ చేస్తాం.';

  @override
  String get addPhoneSave => 'నంబర్ సేవ్ చేయండి';

  @override
  String get nameScreenTitle => 'మిమ్మల్ని ఏమని పిలవాలి?';

  @override
  String get nameScreenSubtitle => 'పికప్ సమయంలో మేము ఈ పేరు వాడతాం.';

  @override
  String get nameScreenEmailHelp =>
      'రసీదుల కోసం. మిమ్మల్ని అడగకుండా ప్రకటనలు పంపం.';

  @override
  String get nameScreenDifferentAccount => 'వేరే అకౌంట్ వాడండి';

  @override
  String get notificationsTitle => 'నోటిఫికేషన్లు';

  @override
  String get notificationsMarkAllRead => 'అన్నీ చదివినట్లు గుర్తించండి';

  @override
  String get notificationsLoadFailed => 'నోటిఫికేషన్లు లోడ్ కాలేదు';

  @override
  String get notificationsTryLater => 'దయచేసి కాసేపట్లో మళ్ళీ ప్రయత్నించండి.';

  @override
  String get notificationsEmptyTitle => 'కొత్తవి ఏమీ లేవు';

  @override
  String get notificationsEmptyBody =>
      'మీ ఆర్డర్లు, పేమెంట్ల అప్‌డేట్స్ ఇక్కడ కనిపిస్తాయి.';

  @override
  String get notificationsEarlier => 'ఇంతకు ముందు';

  @override
  String get notificationsLoadMoreFailed =>
      'ఇంకా లోడ్ కాలేదు. మళ్ళీ ప్రయత్నించండి';

  @override
  String notificationsRowSemantics(
    String state,
    String title,
    String body,
    String time,
  ) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'unread': 'చదవలేదు. ',
      'other': '',
    });
    return '$_temp0$title. $body. $time';
  }

  @override
  String get notificationsLoading => 'నోటిఫికేషన్లు లోడ్ అవుతున్నాయి';

  @override
  String get notificationSettingsTitle => 'నోటిఫికేషన్ సెట్టింగ్స్';

  @override
  String get notificationSettingsLoadFailed => 'మీ సెట్టింగ్స్ లోడ్ కాలేదు';

  @override
  String get notificationSettingsLoading => 'మీ సెట్టింగ్స్ లోడ్ అవుతున్నాయి';

  @override
  String get notificationSettingsOffers => 'ఆఫర్లు, కొత్త వార్తలు';

  @override
  String get notificationSettingsOffersDetail =>
      'డిస్కౌంట్లు, కొత్త సర్వీస్‌లు.';

  @override
  String get notificationSettingsOrders => 'ఆర్డర్ అప్‌డేట్స్ (ఎప్పుడూ ఆన్)';

  @override
  String get notificationSettingsOrdersDetail =>
      'పికప్, డెలివరీ, పేమెంట్లు, మీరు చెప్పిన సమస్యలు. మీ ఆర్డర్లు నడవడానికి ఇవి అవసరం.';

  @override
  String get notificationSettingsAlwaysOn => 'ఎప్పుడూ ఆన్';

  @override
  String get notificationSettingsStopAll =>
      'అన్ని నోటిఫికేషన్లు ఆపాలంటే, మీ ఫోన్ సెట్టింగ్స్‌లో IronDostకి వాటిని ఆఫ్ చేయండి.';

  @override
  String get quotePromoNotFound => 'ఆ కోడ్ దొరకలేదు. స్పెల్లింగ్ చెక్ చేయండి.';

  @override
  String get quotePromoExpired => 'ఈ కోడ్ గడువు అయిపోయింది.';

  @override
  String get quotePromoLimitReached => 'మీరు ఈ కోడ్‌ని ఇప్పటికే వాడారు.';

  @override
  String get quotePromoBelowMin =>
      'ఈ కోడ్‌కి కావలసిన కనీస మొత్తం కంటే మీ బాస్కెట్ తక్కువగా ఉంది.';

  @override
  String quotePromoAddMore(String amount) {
    return 'ఈ కోడ్ వాడటానికి ఇంకా $amount జోడించండి.';
  }

  @override
  String get quotePromoUnusable => 'ఈ కోడ్‌ని ఇప్పుడు వాడలేరు.';

  @override
  String get quoteBillWorkingOut => 'బిల్లు లెక్కిస్తున్నాం';

  @override
  String quoteBillSemantics(String amount) {
    return 'బిల్లు, చెల్లించాల్సింది $amount';
  }

  @override
  String quoteBillItemsCount(int count) {
    return 'ఐటమ్స్ ($count)';
  }

  @override
  String get quoteBillItems => 'ఐటమ్స్';

  @override
  String get quoteBillFriendCodeApplied => 'ఫ్రెండ్ కోడ్ అప్లై అయింది';

  @override
  String get quoteBillDiscount => 'డిస్కౌంట్';

  @override
  String get quoteBillTravelCharge => 'ట్రావెల్ ఛార్జ్';

  @override
  String get quoteBillToPay => 'చెల్లించాల్సింది';

  @override
  String get quoteBillReferralNote =>
      'మీ మొదటి ఆర్డర్ ₹200 లేదా అంతకంటే ఎక్కువ ఉంటే, మీ ఫ్రెండ్ కోడ్‌తో ₹50 తగ్గుతుంది.';

  @override
  String get promoSheetEnterCode => 'కోడ్ ఎంటర్ చేయండి.';

  @override
  String get promoSheetOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get promoSheetCheckFailed =>
      'కోడ్ చెక్ చేయలేకపోయాం. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get promoSheetTitle => 'కోడ్ అప్లై చేయండి';

  @override
  String get promoSheetFieldLabel => 'ప్రోమో కోడ్';

  @override
  String get promoSheetApply => 'అప్లై';

  @override
  String promoSheetRemove(String code) {
    return '$code తీసేయండి';
  }

  @override
  String get promoSheetAvailable => 'మీ కోసం ఉన్నవి';

  @override
  String promoSheetAddMore(String amount) {
    return 'ఇది వాడటానికి ఇంకా $amount జోడించండి';
  }

  @override
  String get basketScreenTitle => 'బాస్కెట్';

  @override
  String get basketScreenFinalAmountNote =>
      'వర్క్‌షాప్‌లో పీసుల సంఖ్య మారితే, కొత్త మొత్తాన్ని మీరు ముందు ఆమోదిస్తారు.';

  @override
  String basketScreenFreeTravelHint(String amount) {
    return 'ఇంకా $amount విలువైన బట్టలు జోడిస్తే ట్రావెల్ ఛార్జ్ ఉండదు.';
  }

  @override
  String get basketScreenAddMoreItems => 'ఇంకా ఐటమ్స్ జోడించండి';

  @override
  String basketScreenRemoved(String name) {
    return '$name తీసేశాం';
  }

  @override
  String get basketScreenUndo => 'అన్‌డూ';

  @override
  String get basketScreenApplyPromo => 'ప్రోమో కోడ్ అప్లై చేయండి';

  @override
  String get basketScreenChange => 'మార్చండి';

  @override
  String basketScreenPromoApplied(String code, String amount) {
    return '$code అప్లై అయింది. మీకు $amount ఆదా.';
  }

  @override
  String basketScreenPromoChecking(String code) {
    return '$code · చెక్ చేస్తున్నాం…';
  }

  @override
  String basketScreenMinOrder(String amount, String minimum) {
    return 'బుక్ చేయడానికి ఇంకా $amount జోడించండి. కనీస ఆర్డర్ $minimum.';
  }

  @override
  String get basketScreenQuoteFailed =>
      'మొత్తం లెక్కించలేకపోయాం. ఇంటర్నెట్ చెక్ చేయండి.';

  @override
  String basketScreenAddMore(String amount) {
    return 'ఇంకా $amount జోడించండి';
  }

  @override
  String get basketScreenChoosePickupTime => 'పికప్ సమయం ఎంచుకోండి';

  @override
  String get basketScreenTotalUnknown => 'మొత్తం ఇంకా తెలియదు';

  @override
  String basketScreenTotalSemantics(String amount) {
    return 'మొత్తం $amount';
  }

  @override
  String get basketScreenTotal => 'మొత్తం';

  @override
  String get basketScreenEmptyTitle => 'మీ బాస్కెట్ ఖాళీగా ఉంది';

  @override
  String get basketScreenEmptyBody =>
      'ఇస్త్రీ, ఉతకడం లేదా డ్రై క్లీన్ చేయాల్సిన బట్టలు జోడించండి. సుమారు లెక్క చాలు.';

  @override
  String get basketScreenChooseItems => 'ఐటమ్స్ ఎంచుకోండి';

  @override
  String get careNoteStainOnGarment => 'బట్ట మీద మరక ఉంది';

  @override
  String get careNoteDelicateFabric => 'సున్నితమైన బట్ట';

  @override
  String get careNoteEmbroidery => 'ఎంబ్రాయిడరీ లేదా పూసల పని';

  @override
  String get careNoteColourMayRun => 'రంగు పోవచ్చు';

  @override
  String get careNoteColoursMayRun => 'రంగులు పోవచ్చు';

  @override
  String get careNoteWashSeparately => 'విడిగా ఉతకండి';

  @override
  String get careNoteWashWhitesSeparately => 'తెల్ల బట్టలు విడిగా ఉతకండి';

  @override
  String get careNoteNoSoftener => 'ఫ్యాబ్రిక్ సాఫ్ట్‌నర్ వద్దు';

  @override
  String get careNoteGentleWash => 'నెమ్మదిగా ఉతకండి';

  @override
  String get careNoteHeavilySoiled => 'బాగా మురికిగా ఉంది';

  @override
  String get careNoteStarch => 'స్టార్చ్';

  @override
  String get careNoteFoldNoHang => 'మడత పెట్టండి, హ్యాంగర్ వద్దు';

  @override
  String get careNotePhotosOpenFailed =>
      'మీ ఫోటోలు ఓపెన్ చేయలేకపోయాం. ఫోటో లేకుండానే బుక్ చేయవచ్చు.';

  @override
  String get careNotePhotoTooBig =>
      'ఆ ఫోటో 8 MB కంటే పెద్దది. చిన్న ఫోటో ఎంచుకోండి.';

  @override
  String get careNotePhotoRejected =>
      'ఆ ఫోటో జోడించలేకపోయాం. వేరేది ఎంచుకోండి, లేదా ఫోటో లేకుండా బుక్ చేయండి.';

  @override
  String get careNoteUploadOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ ఫోటో ఇక్కడే ఉంది. ఇంటర్నెట్ వచ్చాక మళ్ళీ అప్‌లోడ్ చేయండి.';

  @override
  String get careNoteUploadFailed =>
      'ఫోటో అప్‌లోడ్ కాలేదు. మళ్ళీ ప్రయత్నించండి, లేదా దాన్ని తీసేయండి.';

  @override
  String get careNotePhotosRefused =>
      'మీ ఫోటోలను వాడలేకపోయాం, అందుకే తీసేశాం. ఈ ఆర్డర్‌తో ఇంకా కావాలంటే మళ్ళీ జోడించండి.';

  @override
  String get careNoteSectionTitle => 'మీ బట్టల గురించి మాకు ఏమైనా చెప్పాలా?';

  @override
  String get careNoteSectionIntro =>
      'ఇది బట్టలు క్లీన్ చేసే టీమ్ కోసం. కింద ఉన్న పికప్ నోట్ బట్టలు తీసుకెళ్లే మా టీమ్ కోసం.';

  @override
  String careNoteSectionAddPhrase(String phrase) {
    return 'కేర్ నోట్‌లో \"$phrase\" జోడించండి';
  }

  @override
  String get careNoteSectionLabel => 'కేర్ నోట్ (ఆప్షనల్)';

  @override
  String get careNoteSectionHint => 'ఉదా: ఎరుపు పట్టు చీర, చేతి మీద మరక';

  @override
  String careNoteSectionPhotosHeader(int max) {
    return 'ఫోటోలు (ఆప్షనల్, $max వరకు)';
  }

  @override
  String get careNoteSectionAddPhotos => 'ఫోటోలు జోడించండి';

  @override
  String get careNoteSectionAddMorePhotos => 'ఇంకా ఫోటోలు జోడించండి';

  @override
  String get careNoteSectionUploading => 'మీ ఫోటో అప్‌లోడ్ అవుతోంది…';

  @override
  String get careNoteSectionRetryUpload => 'మళ్ళీ అప్‌లోడ్ చేయండి';

  @override
  String get careNoteSectionUploadOrRemove =>
      'బుక్ చేయడానికి ఈ ఫోటోని అప్‌లోడ్ చేయండి లేదా తీసేయండి.';

  @override
  String get careNoteSectionStainDisclaimer =>
      'మరకలు తీయడానికి ప్రయత్నిస్తాం, కానీ పూర్తిగా పోతాయని మాట ఇవ్వలేం.';

  @override
  String careNoteSectionPhoto(int number) {
    return 'ఫోటో $number';
  }

  @override
  String careNoteSectionPhotoNotSent(int number) {
    return 'ఫోటో $number, ఇంకా పంపలేదు';
  }

  @override
  String careNoteSectionRemove(String label) {
    return '$label తీసేయండి';
  }

  @override
  String get checkoutScreenSlotClosedTitle => 'ఆ సమయం ఇప్పుడే క్లోజ్ అయింది';

  @override
  String get checkoutScreenSlotClosedBody =>
      'ఆ పికప్ లేదా డెలివరీ సమయం ఇప్పుడు అందుబాటులో లేదు. వేరే సమయం ఎంచుకోండి. మీ బాస్కెట్, కోడ్ అలాగే ఉన్నాయి. మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు.';

  @override
  String get checkoutScreenPickAnotherTime => 'వేరే సమయం ఎంచుకోండి';

  @override
  String get checkoutScreenSlotFullTitle => 'ఆ పికప్ సమయం ఇప్పుడే ఫుల్ అయింది';

  @override
  String get checkoutScreenSlotFullBody =>
      'చివరి స్లాట్‌ని వేరొకరు బుక్ చేశారు. వేరే సమయం ఎంచుకోండి. మీ బాస్కెట్, కోడ్ అలాగే ఉన్నాయి. మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు.';

  @override
  String checkoutScreenNotServedTitle(String area) {
    return 'మేము ఇంకా $areaలో సర్వీస్ ఇవ్వడం లేదు';
  }

  @override
  String get checkoutScreenNotServedTitleNoArea =>
      'మేము ఇంకా ఈ ఏరియాలో సర్వీస్ ఇవ్వడం లేదు';

  @override
  String get checkoutScreenNotServedBody =>
      'బుక్ చేయడానికి వేరే అడ్రస్ ఎంచుకోండి. మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు.';

  @override
  String get checkoutScreenChooseAnotherAddress => 'వేరే అడ్రస్ ఎంచుకోండి';

  @override
  String get checkoutScreenItemsGoneTitle =>
      'కొన్ని ఐటమ్స్ ఇప్పుడు అందుబాటులో లేవు';

  @override
  String get checkoutScreenItemsGoneBody =>
      'వాటిని మీ బాస్కెట్ నుండి తీసేశాం. బుక్ చేసే ముందు ఒకసారి చూడండి. మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు.';

  @override
  String get checkoutScreenReviewBasket => 'బాస్కెట్ చూడండి';

  @override
  String get checkoutScreenBasketChangedTitle => 'మీ బాస్కెట్ మారింది';

  @override
  String get checkoutScreenBasketChangedBody =>
      'ఒక ధర లేదా కోడ్ ముందులా లేదు. మీ బాస్కెట్ ఒకసారి చూడండి. మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు.';

  @override
  String get checkoutScreenPausedTitle => 'మీ అకౌంట్ పాజ్ అయింది';

  @override
  String get checkoutScreenPausedBody =>
      'ప్రస్తుతం కొత్త ఆర్డర్లు తీసుకోలేము. దయచేసి IronDost సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get checkoutScreenPhotosRefusedTitle => 'మీ ఫోటోలను వాడలేకపోయాం';

  @override
  String get checkoutScreenPhotosRefusedBody =>
      'వాటిని మీ బుకింగ్ నుండి తీసేశాం. మళ్ళీ జోడించండి, లేదా అవి లేకుండా బుక్ చేయండి. మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు.';

  @override
  String get checkoutScreenTitle => 'చెక్‌అవుట్';

  @override
  String get checkoutScreenEmptyTitle => 'మీ బాస్కెట్ ఖాళీగా ఉంది';

  @override
  String get checkoutScreenEmptyBody => 'పికప్ బుక్ చేయడానికి ఏదైనా జోడించండి.';

  @override
  String get checkoutScreenChooseItems => 'ఐటమ్స్ ఎంచుకోండి';

  @override
  String get checkoutScreenNoScheduleTitle => 'ముందు పికప్ సమయం ఎంచుకోండి';

  @override
  String get checkoutScreenNoScheduleBody =>
      'ఆ తర్వాత మీ అడ్రస్, బిల్లు, పేమెంట్ ఆప్షన్లు చూపిస్తాం.';

  @override
  String get checkoutScreenChoosePickupTime => 'పికప్ సమయం ఎంచుకోండి';

  @override
  String get checkoutScreenEstimate => 'మీ అంచనా బిల్లు';

  @override
  String get checkoutScreenFinalCountNote =>
      'పీసులను మా వర్క్‌షాప్‌లో చూస్తాం. ఏ మార్పైనా మీ అనుమతితోనే.';

  @override
  String get checkoutScreenContactNumber => 'కాంటాక్ట్ నంబర్';

  @override
  String get checkoutScreenAddNumberFirst => 'బుక్ చేసే ముందు నంబర్ జోడించండి';

  @override
  String get checkoutScreenPartnerCalls =>
      'అవసరమైతే మేము ఈ నంబర్‌కి కాల్ చేస్తాం.';

  @override
  String get checkoutScreenAddContactNumber => 'కాంటాక్ట్ నంబర్ జోడించండి';

  @override
  String get checkoutScreenChangeContactNumber => 'కాంటాక్ట్ నంబర్ మార్చండి';

  @override
  String get checkoutScreenAddNumber => 'నంబర్ జోడించండి';

  @override
  String get checkoutScreenChange => 'మార్చండి';

  @override
  String get checkoutScreenPickupAddress => 'పికప్ అడ్రస్';

  @override
  String get checkoutScreenPickup => 'పికప్';

  @override
  String get checkoutScreenDelivery => 'డెలివరీ';

  @override
  String get checkoutScreenCallBeforeArriving => 'వచ్చే ముందు కాల్ చేయండి';

  @override
  String get checkoutScreenLeaveWithSecurity => 'సెక్యూరిటీ దగ్గర ఇవ్వండి';

  @override
  String get checkoutScreenDontRingBell => 'బెల్ కొట్టకండి';

  @override
  String get checkoutScreenNoteTitle => 'పికప్ కోసం నోట్ (ఆప్షనల్)';

  @override
  String get checkoutScreenNoteAdded => 'నోట్ జోడించారు';

  @override
  String get checkoutScreenNoteLabel => 'పికప్ నోట్';

  @override
  String get checkoutScreenNoteHint => 'ఉదా: వచ్చే ముందు కాల్ చేయండి';

  @override
  String get checkoutScreenNoteHelp =>
      'మీ ఆర్డర్‌తో పాటు IronDost దీన్ని చూస్తుంది.';

  @override
  String checkoutScreenAddToNote(String phrase) {
    return 'నోట్‌లో \"$phrase\" జోడించండి';
  }

  @override
  String checkoutScreenNotServed(String area) {
    return 'మేము ఇంకా $areaలో సర్వీస్ ఇవ్వడం లేదు. బుక్ చేయడానికి వేరే అడ్రస్ ఎంచుకోండి.';
  }

  @override
  String get checkoutScreenPayOnline => 'ఆన్‌లైన్‌లో చెల్లించండి';

  @override
  String get checkoutScreenCashOnDelivery =>
      'డెలివరీ తర్వాత చెల్లించండి (క్యాష్ లేదా UPI)';

  @override
  String get checkoutScreenPay => 'చెల్లించండి';

  @override
  String checkoutScreenPayAmount(String amount) {
    return '$amount చెల్లించండి';
  }

  @override
  String get checkoutScreenPlaceOrder => 'ఆర్డర్ చేయండి';

  @override
  String checkoutScreenPlaceOrderAmount(String amount) {
    return 'ఆర్డర్ చేయండి $amount';
  }

  @override
  String get checkoutScreenOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. డబ్బులు ఏమీ కట్ అవ్వలేదు. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get checkoutScreenFailed =>
      'మీ ఆర్డర్ చేయలేకపోయాం. డబ్బులు ఏమీ కట్ అవ్వలేదు. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get checkoutScreenPayWith => 'ఎలా చెల్లిస్తారు';

  @override
  String get checkoutScreenSecureRazorpay => 'Razorpay ద్వారా సురక్షిత పేమెంట్';

  @override
  String get checkoutScreenCashNote =>
      'మీ బట్టలు డెలివరీ అయిన తర్వాత క్యాష్ లేదా UPI ద్వారా చెల్లించండి';

  @override
  String scheduleAboutHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'సుమారు $hours గంటలు',
      one: 'సుమారు 1 గంట',
    );
    return '$_temp0';
  }

  @override
  String scheduleEverythingTakes(String duration) {
    return 'అన్నింటికీ $duration పడుతుంది. ఆ తర్వాతే డెలివరీ సమయాలు మొదలవుతాయి.';
  }

  @override
  String scheduleServiceTakes(String service, String duration) {
    return '$serviceకి $duration పడుతుంది';
  }

  @override
  String scheduleServiceHours(String service, int hours) {
    return '$serviceకి $hours గంటలు';
  }

  @override
  String scheduleTurnaroundSummary(String parts) {
    return '$parts. మీ బాస్కెట్‌లో ఎక్కువ సమయం పట్టే సర్వీస్ తర్వాతే డెలివరీ సమయాలు మొదలవుతాయి.';
  }

  @override
  String get scheduleTodayFullOrClosed =>
      'ఈరోజు పికప్‌లు ఫుల్ అయ్యాయి లేదా క్లోజ్ అయ్యాయి.';

  @override
  String get scheduleTodayClosed => 'ఈరోజు పికప్‌లు క్లోజ్ అయ్యాయి.';

  @override
  String get scheduleScreenTitle => 'పికప్, డెలివరీ';

  @override
  String get scheduleScreenWhenCollect => 'బట్టలు ఎప్పుడు తీసుకెళ్ళాలి?';

  @override
  String get scheduleScreenWindowNote => 'మీరు ఎంచుకున్న సమయంలోపు మేము వస్తాం.';

  @override
  String get scheduleScreenPickupDate => 'పికప్ తేదీ';

  @override
  String get scheduleScreenFull => 'ఫుల్';

  @override
  String get scheduleScreenClosed => 'క్లోజ్';

  @override
  String get scheduleScreenDelivery => 'డెలివరీ';

  @override
  String scheduleScreenListAnd(String rest, String last) {
    return '$rest, $last';
  }

  @override
  String scheduleScreenClosedToday(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఈరోజు $names క్లోజ్ అయ్యాయి.',
      one: 'ఈరోజు $names క్లోజ్ అయింది.',
    );
    return '$_temp0';
  }

  @override
  String scheduleScreenClosedOn(int count, String names, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day: $names క్లోజ్ అయ్యాయి.',
      one: '$day: $names క్లోజ్ అయింది.',
    );
    return '$_temp0';
  }

  @override
  String scheduleScreenDayFull(String day) {
    return '$day: పికప్ సమయాలన్నీ ఫుల్ అయ్యాయి.';
  }

  @override
  String scheduleScreenDayNoneOpen(String day) {
    return '$day: పికప్‌లు ఏవీ ఓపెన్‌గా లేవు.';
  }

  @override
  String scheduleScreenCheckBack(String what) {
    return '$what త్వరలో మరిన్ని సమయాలు ఓపెన్ చేస్తాం. కాసేపటి తర్వాత చూడండి.';
  }

  @override
  String scheduleScreenEarliestIs(String what, String slot) {
    return '$what అన్నింటికంటే ముందు ఉన్నది $slot.';
  }

  @override
  String scheduleScreenPickEarliest(String day, String window) {
    return '$day, $window ఎంచుకోండి';
  }

  @override
  String get scheduleScreenFindingDelivery => 'డెలివరీ సమయాలు చూస్తున్నాం';

  @override
  String get scheduleScreenDeliveryLoadFailed => 'డెలివరీ సమయాలు లోడ్ కాలేదు.';

  @override
  String get scheduleScreenNoDelivery =>
      'ఆ పికప్ తర్వాత డెలివరీ సమయాలు ఏవీ లేవు. వేరే పికప్ సమయం ఎంచుకోండి.';

  @override
  String get scheduleScreenEarliestDelivery => 'అన్నింటికంటే ముందు డెలివరీ';

  @override
  String get scheduleScreenYourDelivery => 'మీరు ఎంచుకున్న డెలివరీ';

  @override
  String get scheduleScreenChange => 'మార్చండి';

  @override
  String scheduleScreenOrderTakes(String duration) {
    return 'ఈ ఆర్డర్‌కి $duration పడుతుంది, అందుకే అంతకంటే ముందు సమయాలు అందుబాటులో లేవు.';
  }

  @override
  String scheduleScreenBasketTakes(String duration) {
    return 'మీ బాస్కెట్‌కి $duration పడుతుంది, అందుకే అంతకంటే ముందు సమయాలు అందుబాటులో లేవు.';
  }

  @override
  String get scheduleScreenDeliveryTime => 'డెలివరీ సమయం';

  @override
  String get scheduleScreenDeliveryDate => 'డెలివరీ తేదీ';

  @override
  String get scheduleScreenTooSoon => 'మరీ ముందు';

  @override
  String get scheduleScreenLoading => 'పికప్ సమయాలు లోడ్ అవుతున్నాయి';

  @override
  String get scheduleScreenLoadFailed => 'పికప్ సమయాలు లోడ్ కాలేదు';

  @override
  String get scheduleScreenOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get scheduleScreenTryLater => 'కాసేపాగి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get scheduleScreenNothingOpenTitle =>
      'ప్రస్తుతం పికప్ సమయాలు ఏవీ ఓపెన్‌గా లేవు';

  @override
  String get scheduleScreenNothingOpenBody =>
      'త్వరలో మరిన్ని సమయాలు ఓపెన్ చేస్తాం. ఈరోజే పికప్ కావాలంటే మాకు కాల్ చేయండి.';

  @override
  String scheduleScreenCall(String phone) {
    return '$phoneకి కాల్ చేయండి';
  }

  @override
  String get paymentScreenCashSnack =>
      'సరే. డెలివరీ తర్వాత క్యాష్ లేదా UPI ద్వారా చెల్లించవచ్చు.';

  @override
  String get paymentScreenCashFailed =>
      'డెలివరీ తర్వాత చెల్లింపుకి మార్చలేకపోయాం. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get paymentScreenSecureRazorpay => 'Razorpay ద్వారా సురక్షిత పేమెంట్';

  @override
  String get paymentScreenOrder => 'ఆర్డర్';

  @override
  String get paymentScreenAmount => 'మొత్తం';

  @override
  String get paymentScreenPreparingTitle => 'మీ పేమెంట్ సిద్ధం చేస్తున్నాం';

  @override
  String get paymentScreenPreparingBody =>
      'ఒక్క నిమిషం. దయచేసి యాప్ ఓపెన్‌లోనే ఉంచండి.';

  @override
  String get paymentScreenInCheckoutTitle => 'మీ పేమెంట్ పూర్తి చేయండి';

  @override
  String get paymentScreenInCheckoutBody =>
      'పేమెంట్ విండోలో పూర్తి చేయండి. దయచేసి యాప్ ఓపెన్‌లోనే ఉంచండి.';

  @override
  String get paymentScreenConfirmingTitle => 'మీ పేమెంట్ కన్ఫర్మ్ చేస్తున్నాం';

  @override
  String get paymentScreenConfirmingBody =>
      'కొన్ని సెకన్లు పడుతుంది. దయచేసి యాప్ ఓపెన్‌లోనే ఉంచండి.';

  @override
  String get paymentScreenDeclinedTitle => 'పేమెంట్ జరగలేదు';

  @override
  String get paymentScreenDeclinedBody =>
      'మీ బ్యాంక్ లేదా Razorpay దీన్ని తిరస్కరించింది. డబ్బులు కట్ అయితే, మళ్ళీ ప్రయత్నించే ముందు సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get paymentScreenCancelledTitle => 'పేమెంట్ రద్దయింది';

  @override
  String get paymentScreenCancelledBody =>
      'మీరు పేమెంట్ విండో మూసేశారు. డబ్బులు కట్ అయితే, సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get paymentScreenOfflineTitle => 'ఇంటర్నెట్ లేదు';

  @override
  String get paymentScreenOfflineBody =>
      'IronDostని చేరుకోలేకపోయాం. ఇంటర్నెట్ చెక్ చేయండి. డబ్బులు కట్ అయితే, మళ్ళీ ప్రయత్నించే ముందు సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get paymentScreenUnavailableTitle =>
      'ఆన్‌లైన్ పేమెంట్ అందుబాటులో లేదు';

  @override
  String get paymentScreenUnavailableBody =>
      'బదులుగా డెలివరీ తర్వాత (క్యాష్ లేదా UPI) చెల్లించవచ్చు, లేదా కాసేపాగి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get paymentScreenOrderCancelledTitle => 'ఈ ఆర్డర్ రద్దయింది';

  @override
  String get paymentScreenOrderCancelledBody => 'చెల్లించాల్సింది ఏమీ లేదు.';

  @override
  String get paymentScreenOtherTitle => 'పేమెంట్ కన్ఫర్మ్ చేయలేకపోయాం';

  @override
  String get paymentScreenOtherBody =>
      'డబ్బులు కట్ అయితే, మళ్ళీ ప్రయత్నించే ముందు సపోర్ట్‌ని సంప్రదించండి. మళ్ళీ ప్రయత్నించవచ్చు లేదా డెలివరీ తర్వాత (క్యాష్ లేదా UPI) చెల్లించవచ్చు.';

  @override
  String get paymentScreenBackToOrder => 'ఆర్డర్‌కి వెనక్కి';

  @override
  String get paymentScreenBackToHome => 'హోమ్‌కి వెనక్కి';

  @override
  String get paymentScreenBackToBasket => 'బాస్కెట్‌కి వెనక్కి';

  @override
  String get paymentScreenNotPlacedTitle => 'పేమెంట్ పూర్తి కాలేదు';

  @override
  String get paymentScreenNotPlacedBody =>
      'మీ ఆర్డర్ ఇంకా ప్లేస్ కాలేదు. మళ్ళీ ప్రయత్నించండి, లేదా డెలివరీ తర్వాత చెల్లించండి, లేదా బాస్కెట్‌కి వెనక్కి వెళ్ళండి. డబ్బు కట్ అయితే సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get paymentScreenNotPlacedExpiredBody =>
      'పేమెంట్ పూర్తి కాలేదు కాబట్టి ఈ ఆర్డర్ ప్లేస్ కాలేదు. మీ బాస్కెట్ మళ్ళీ బుక్ చేయడానికి సిద్ధంగా ఉంది.';

  @override
  String paymentScreenTryAgainAmount(String amount) {
    return 'మళ్ళీ ప్రయత్నించండి · $amount';
  }

  @override
  String get paymentScreenPayCash =>
      'బదులుగా డెలివరీ తర్వాత చెల్లిస్తాను (క్యాష్ లేదా UPI)';

  @override
  String paymentScreenStillBookedToday(String window, String order) {
    return 'మీ పికప్ ఇంకా బుక్ అయే ఉంది: ఈరోజు, $window. ఆర్డర్ $order.';
  }

  @override
  String paymentScreenStillBookedOn(String day, String window, String order) {
    return 'మీ పికప్ ఇంకా బుక్ అయే ఉంది: $day, $window. ఆర్డర్ $order.';
  }

  @override
  String get paymentScreenStillConfirmingTitle => 'ఇంకా కన్ఫర్మ్ చేస్తున్నాం';

  @override
  String get paymentScreenStillConfirmingBody =>
      'ఈ పేమెంట్ ఇంకా కన్ఫర్మ్ కాలేదు. మళ్ళీ చెక్ చేయండి, ఇంకా పెండింగ్‌లోనే ఉంటే సపోర్ట్‌ని సంప్రదించండి. మేము చెక్ చేస్తున్నప్పుడు మళ్ళీ చెల్లించకండి.';

  @override
  String get paymentScreenCheckAgain => 'మళ్ళీ చెక్ చేయండి';

  @override
  String get paymentScreenGoToOrders => 'నా ఆర్డర్లకు వెళ్ళండి';

  @override
  String get paymentReceiptScreenTitle => 'పేమెంట్ రసీదు';

  @override
  String get paymentReceiptScreenBackToOrder => 'ఆర్డర్‌కి వెనక్కి';

  @override
  String get paymentReceiptScreenCouldNotConfirm =>
      'ఈ పేమెంట్ కన్ఫర్మ్ చేయలేకపోయాం';

  @override
  String get paymentReceiptScreenCheckOrderFirst =>
      'ఇంకో పేమెంట్ చేసే ముందు ఆర్డర్ చెక్ చేయండి.';

  @override
  String get paymentReceiptScreenCheckAgain => 'మళ్ళీ చెక్ చేయండి';

  @override
  String get paymentReceiptScreenChecking => 'పేమెంట్ చెక్ చేస్తున్నాం';

  @override
  String get paymentReceiptScreenCheckPaymentTitle =>
      'మీ ఆర్డర్ పేమెంట్ చెక్ చేయండి';

  @override
  String get paymentReceiptScreenRefundActivity =>
      'ఈ ఆర్డర్‌లో రీఫండ్ జరిగింది. ప్రస్తుత స్టేటస్ కోసం ఆర్డర్ ఓపెన్ చేయండి.';

  @override
  String paymentReceiptScreenStillDue(String amount) {
    return '$amount ఇంకా బాకీ ఉంది. పేమెంట్ పూర్తయిందని ఈ పేజీ కన్ఫర్మ్ చేయదు.';
  }

  @override
  String get paymentReceiptScreenFullyPaid => 'ఆర్డర్ పూర్తిగా చెల్లించారు';

  @override
  String paymentReceiptScreenAmountPaid(String amount) {
    return '$amount చెల్లించారు';
  }

  @override
  String paymentReceiptScreenThanks(String order) {
    return 'థ్యాంక్స్! ఆర్డర్ $order పూర్తిగా చెల్లించారు. డోర్ దగ్గర ఏమీ చెల్లించక్కర్లేదు.';
  }

  @override
  String paymentReceiptScreenTotalReceived(String amount) {
    return 'మొత్తం అందింది: $amount';
  }

  @override
  String get paymentReceiptScreenCash => 'క్యాష్';

  @override
  String get paymentReceiptScreenOnline => 'ఆన్‌లైన్';

  @override
  String razorpayCheckoutDescription(String number) {
    return 'ఆర్డర్ $number';
  }

  @override
  String get commonTryAgain => 'మళ్ళీ ప్రయత్నించండి';

  @override
  String get commonLoading => 'లోడ్ అవుతోంది';

  @override
  String get commonCancel => 'రద్దు చేయండి';

  @override
  String get commonSave => 'సేవ్ చేయండి';

  @override
  String get commonDone => 'పూర్తయింది';

  @override
  String get commonClose => 'మూసివేయండి';

  @override
  String get commonContinue => 'కొనసాగించండి';

  @override
  String get commonAdd => 'జోడించండి';

  @override
  String get commonEdit => 'మార్చండి';

  @override
  String get commonRemove => 'తీసివేయండి';

  @override
  String get commonBack => 'వెనక్కి';

  @override
  String get commonOk => 'సరే';

  @override
  String get commonYes => 'అవును';

  @override
  String get commonNo => 'వద్దు';

  @override
  String get commonToday => 'ఈరోజు';

  @override
  String get commonTomorrow => 'రేపు';

  @override
  String get commonCheckConnection =>
      'మీ ఇంటర్నెట్ కనెక్షన్ చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get commonCouldNotSave =>
      'సేవ్ కాలేదు. మీ ఇంటర్నెట్ కనెక్షన్ చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get commonFree => 'ఉచితం';

  @override
  String get commonAm => 'AM';

  @override
  String get commonPm => 'PM';

  @override
  String get languageTitle => 'భాష';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get languageIntro =>
      'యాప్ ఏ భాషలో ఉండాలో ఎంచుకోండి. మా టీమ్ నుండి వచ్చే ఆర్డర్ మెసేజ్‌లు, బిల్లులు, పాలసీలు ప్రస్తుతానికి ఇంగ్లీష్‌లోనే ఉంటాయి.';

  @override
  String get languageCurrentEnglish => 'English';

  @override
  String get languageCurrentTelugu => 'తెలుగు';

  @override
  String get homeScreenNotifications => 'నోటిఫికేషన్లు';

  @override
  String homeScreenNotificationsUnread(int count) {
    return 'నోటిఫికేషన్లు, $count చదవనివి';
  }

  @override
  String homeScreenAddressSemantics(String label) {
    return 'పికప్ అడ్రస్ $label. మార్చడానికి ట్యాప్ చేయండి.';
  }

  @override
  String get homeScreenPickupAndDelivery => 'పికప్ & డెలివరీ';

  @override
  String get homeScreenAddAddress => 'అడ్రస్ యాడ్ చేయండి';

  @override
  String get homeScreenEverythingForClothes => 'మీ బట్టలకు కావాల్సినవన్నీ';

  @override
  String homeScreenNotInAreaYet(String place) {
    return '$placeకి మేము ఇంకా రాలేదు';
  }

  @override
  String get homeScreenChangeAddress => 'అడ్రస్ మార్చండి';

  @override
  String get homeScreenCouldNotLoadActive =>
      'నడుస్తున్న ఆర్డర్లు చూపించలేకపోయాం.';

  @override
  String get homeScreenLoadingActive => 'నడుస్తున్న ఆర్డర్లు వస్తున్నాయి';

  @override
  String get homeScreenMissedPickup => 'పికప్ మిస్ అయింది';

  @override
  String homeScreenWasDue(String when) {
    return 'రావాల్సింది $when';
  }

  @override
  String homeScreenPickupWhen(String when) {
    return 'పికప్ · $when';
  }

  @override
  String homeScreenDeliveryWhen(String when) {
    return 'డెలివరీ · $when';
  }

  @override
  String homeScreenDeliveryMissedWhen(String when) {
    return 'డెలివరీ ఆలస్యమైంది · $when';
  }

  @override
  String homeScreenMissedPickupSemantics(String orderNumber) {
    return 'ఆర్డర్ $orderNumber పికప్ మిస్ అయింది. కొత్త సమయం ఎంచుకోండి';
  }

  @override
  String homeScreenTrackOrderSemantics(String orderNumber) {
    return 'ఆర్డర్ $orderNumber ట్రాక్ చేయండి';
  }

  @override
  String get homeScreenPickNewTime => 'కొత్త సమయం ఎంచుకోండి';

  @override
  String get homeScreenTrack => 'ట్రాక్';

  @override
  String homeScreenViewAllActive(int count) {
    return 'నడుస్తున్న $count ఆర్డర్లూ చూడండి';
  }

  @override
  String homeScreenRepeatLast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'గత ఆర్డర్ మళ్ళీ · $count ఐటమ్స్',
      one: 'గత ఆర్డర్ మళ్ళీ · 1 ఐటమ్',
    );
    return '$_temp0';
  }

  @override
  String get homeScreenSearchSemantics => 'ఐటమ్స్, సర్వీసులు వెతకండి';

  @override
  String get homeScreenSearchPrompt => 'ఈరోజు ఏ బట్టలు ఫ్రెష్ చేయాలి?';

  @override
  String get homeScreenWashedAndIroned => 'ఉతికి ఇస్త్రీ';

  @override
  String get homeScreenPerShirt => 'ఒక్క షర్ట్‌కి';

  @override
  String get homeScreenJustForYou => 'మీ కోసమే';

  @override
  String get homeScreenUseCode => 'ఈ కోడ్\nవాడండి';

  @override
  String get homeScreenTermsApply => '*షరతులు వర్తిస్తాయి';

  @override
  String homeScreenPromoSemantics(String title, String terms, String code) {
    return '$title. $terms. కోడ్ $code';
  }

  @override
  String homeScreenPromoSemanticsShirt(
    String title,
    String terms,
    String code,
    String price,
  ) {
    return '$title. $terms. కోడ్ $code. షర్ట్ $price';
  }

  @override
  String get homeScreenOffersOn => 'ఆఫర్లు ఉన్నాయి';

  @override
  String get homeScreenOwnMachines => 'మా సొంత మెషీన్లు';

  @override
  String get homeScreenLaundry => 'లాండ్రీ';

  @override
  String get homeScreenWashIronFold => 'ఉతికి ఇస్త్రీ, మడత';

  @override
  String homeScreenAPiece(String price) {
    return 'ఒక్కోటి $price';
  }

  @override
  String get homeScreenAtYourDoor => 'మీ ఇంటి దగ్గరే';

  @override
  String get homeScreenCarpets => 'కార్పెట్లు';

  @override
  String get homeScreenDeepClean => 'పూర్తి శుభ్రం';

  @override
  String get homeScreenPressedAndNeat => 'నీట్‌గా ఇస్త్రీ';

  @override
  String get homeScreenIroning => 'ఇస్త్రీ';

  @override
  String get homeScreenShirtsTrousers => 'షర్ట్‌లు, ప్యాంట్లు';

  @override
  String homeScreenShirtPrice(String price) {
    return 'షర్ట్ $price';
  }

  @override
  String get homeScreenSilkAndCotton => 'పట్టు, కాటన్';

  @override
  String get homeScreenSaree => 'చీర';

  @override
  String get homeScreenPartyWearToo => 'పార్టీ వేర్ కూడా';

  @override
  String get homeScreenPopularPrices => 'పాపులర్ ధరలు';

  @override
  String get homeScreenFullRateCard => 'పూర్తి రేట్ కార్డ్';

  @override
  String get homeScreenDoorstepSemantics =>
      'పికప్ బుక్ చేయండి. ఇంటి దగ్గరే లాండ్రీ, ముందే ధర చూపిస్తాం.';

  @override
  String get homeScreenDoorstepLaundry => 'ఇంటి దగ్గరే లాండ్రీ';

  @override
  String get homeScreenPriceShownFirst => 'ధర ముందే చూపిస్తాం!';

  @override
  String get homeScreenBookPickup => 'పికప్ బుక్ చేయండి';

  @override
  String get homeScreenOpensExplanation => 'పూర్తి వివరాలు తెరుస్తుంది';

  @override
  String get homeScreenHowItWorks => 'ఎలా పనిచేస్తుంది';

  @override
  String get homeScreenStepBook => 'యాప్‌లో బుక్ చేయండి';

  @override
  String get homeScreenStepPickUp => 'మీ ఇంటి దగ్గర పికప్ చేస్తాం';

  @override
  String get homeScreenStepDelivered => 'ఫ్రెష్‌గా తిరిగి ఇస్తాం';

  @override
  String get homeScreenMadeForHyderabad => 'హైదరాబాద్ ఇళ్ల కోసం';

  @override
  String get homeScreenPickupsAroundLbNagar => 'ఎల్‌బీ నగర్ చుట్టుపక్కల పికప్';

  @override
  String get offerBannersUnavailable =>
      'ఈ ఆఫర్ లింక్ పనిచేయడం లేదు. ఇప్పుడున్న ఆఫర్ల కోసం ఆఫర్లు చూడండి.';

  @override
  String get offerBannersOffers => 'ఆఫర్లు';

  @override
  String get offerBannersViewAll => 'అన్నీ చూడండి';

  @override
  String get offerBannersOffer => 'ఆఫర్';

  @override
  String offerBannersSlideSemantics(String title, int page, int count) {
    return '$title, $countలో $page';
  }

  @override
  String offerBannersPosition(int page, int count) {
    return '$countలో $page';
  }

  @override
  String get offerBannersViewOffer => 'ఆఫర్ చూడండి';

  @override
  String get offerBannersPrevious => 'ముందు ఆఫర్';

  @override
  String get offerBannersNext => 'తర్వాత ఆఫర్';

  @override
  String get firstPickupTitle => 'మీ మొదటి పికప్‌కి రెడీనా?';

  @override
  String get firstPickupAllSet =>
      'అంతా రెడీ. మీకు ఎప్పుడు కావాలంటే అప్పుడు బుక్ చేయండి.';

  @override
  String firstPickupStepsToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఇంకా $count స్టెప్స్ ఉన్నాయి',
      one: 'ఇంకా 1 స్టెప్ ఉంది',
    );
    return '$_temp0';
  }

  @override
  String get firstPickupReady => 'మొదటి పికప్‌కి రెడీ';

  @override
  String firstPickupProgress(int done, int total) {
    return 'మొదటి పికప్‌కి $totalలో $done రెడీ';
  }

  @override
  String get firstPickupActionAddress => 'అడ్రస్ యాడ్ చేయండి';

  @override
  String get firstPickupActionNotifications => 'ఆన్ చేయండి';

  @override
  String get firstPickupActionBasket => 'ఐటమ్స్ యాడ్ చేయండి';

  @override
  String get firstPickupActionSlot => 'సమయం ఎంచుకోండి';

  @override
  String get firstPickupActionCareNote => 'కేర్ నోట్ రాయండి';

  @override
  String get firstPickupLabelAddress => 'అడ్రస్ సేవ్ అయింది';

  @override
  String get firstPickupLabelNotifications => 'నోటిఫికేషన్లు ఆన్';

  @override
  String get firstPickupLabelBasket => 'బాస్కెట్ మొదలైంది';

  @override
  String get firstPickupLabelSlot => 'సమయం ఎంచుకున్నారు';

  @override
  String get firstPickupLabelCareNote => 'కేర్ నోట్';

  @override
  String get firstPickupOptional => ' (ఐచ్ఛికం)';

  @override
  String firstPickupRowDone(String name) {
    return '$name, అయిపోయింది';
  }

  @override
  String firstPickupRowNotDone(String name) {
    return '$name, ఇంకా కాలేదు';
  }

  @override
  String firstPickupRowOptionalDone(String name) {
    return '$name, ఐచ్ఛికం, అయిపోయింది';
  }

  @override
  String firstPickupRowOptionalNotDone(String name) {
    return '$name, ఐచ్ఛికం, ఇంకా కాలేదు';
  }

  @override
  String get howItWorksTitle => 'ఎలా పనిచేస్తుంది';

  @override
  String get howItWorksPickupTitle => 'మీ ఇంటి వద్ద పికప్';

  @override
  String get howItWorksPickupBody =>
      'మేము మీ బట్టలు తీసుకెళ్తాం. వర్క్‌షాప్‌లో పీసుల సంఖ్య మారితే, కొత్త బిల్లును యాప్‌లో మీరు ఆమోదిస్తారు.';

  @override
  String get howItWorksWorkTitle => 'పని మేము చూసుకుంటాం';

  @override
  String get howItWorksWorkBody =>
      'మీరు ఎంచుకున్నట్టు ఇస్త్రీ, ఉతుకు లేదా డ్రై క్లీన్ చేస్తాం.';

  @override
  String get howItWorksBackTitle => 'తిరిగి మీకు';

  @override
  String howItWorksBackBody(int hours) {
    return 'మీరు ఎంచుకున్న సమయంలో మేము వాటిని తిరిగి తెస్తాం. సర్వీస్, మా పని ఒత్తిడిని బట్టి పికప్ నుంచి డెలివరీకి దాదాపు $hours గంటలు లేదా అంతకంటే ఎక్కువ పడుతుంది. ఆ సమయం మా లక్ష్యం మాత్రమే, గ్యారంటీ కాదు.';
  }

  @override
  String get howItWorksCareHeading => 'మీ బట్టల జాగ్రత్త';

  @override
  String get howItWorksCareBody =>
      'మీ బట్టలను మేము తగిన జాగ్రత్తగా చూసుకుంటాం.';

  @override
  String get howItWorksCareStains =>
      'బట్టలు ఇచ్చేటప్పుడే మరకలు, సున్నితమైన బట్టలు, ఖరీదైన వర్క్ (ఎంబ్రాయిడరీ, జరీ) గురించి మాకు చెప్పండి.';

  @override
  String get howItWorksCareReport =>
      'డెలివరీ అయిన 48 గంటల్లోపు ఏదైనా డ్యామేజ్ లేదా ఐటమ్ మిస్ అయితే చెప్పండి. మేము చెక్ చేసి రిపేర్, బదులు ఐటమ్ లేదా రీఫండ్ ఇస్తాం.';

  @override
  String get howItWorksMindHeading => 'మనసు మారితే';

  @override
  String get howItWorksMindBeforePickup =>
      'పికప్ ముందు: యాప్‌లోనే ఫ్రీగా రద్దు చేయండి.';

  @override
  String get howItWorksMindAfterPickup =>
      'పికప్ తర్వాత, ఇస్త్రీ మొదలయ్యే ముందు: మాకు కాల్ చేయండి.';

  @override
  String get howItWorksMindStarted =>
      'ఇస్త్రీ మొదలయ్యాక ఆర్డర్ రద్దు చేయలేం, రీఫండ్ కూడా ఉండదు.';

  @override
  String get howItWorksCancellationPolicy => 'రద్దు, రీఫండ్లు';

  @override
  String get howItWorksTerms => 'సర్వీస్ నిబంధనలు';

  @override
  String bookingEntryNotInArea(String place) {
    return '$placeకి మేము ఇంకా రాలేదు. బుక్ చేయడానికి వేరే అడ్రస్ ఎంచుకోండి.';
  }

  @override
  String catalogueBackIn(int hours) {
    return 'దాదాపు $hours గంటల్లో తిరిగి';
  }

  @override
  String get catalogueScreenTitle => 'ఐటమ్స్ ఎంచుకోండి';

  @override
  String get catalogueScreenSearch => 'ఐటమ్స్ వెతకండి';

  @override
  String get catalogueScreenRoughCount => 'సుమారు లెక్క చాలు.';

  @override
  String get catalogueScreenPartnerConfirms =>
      'పికప్ దగ్గర మేము లెక్క కన్ఫర్మ్ చేస్తాం.';

  @override
  String get catalogueStatesLoading => 'ధరలు వస్తున్నాయి';

  @override
  String get catalogueStatesCouldNotLoad => 'ధరలు చూపించలేకపోయాం';

  @override
  String get catalogueStatesOfflineBody =>
      'మీ ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి. మీ బాస్కెట్‌లో ఉన్న ఐటమ్స్ అలాగే ఉంటాయి.';

  @override
  String get catalogueStatesErrorBody =>
      'కాసేపాగి మళ్ళీ ప్రయత్నించండి. మీ బాస్కెట్‌లో ఉన్న ఐటమ్స్ అలాగే ఉంటాయి.';

  @override
  String get catalogueStatesEmptyTitle => 'ఇప్పుడు సర్వీసులు లేవు';

  @override
  String get catalogueStatesEmptyBody =>
      'ఇప్పుడు బుక్ చేయడానికి సర్వీసులు లేవు. కొత్త ధరల కోసం మళ్ళీ చూడండి.';

  @override
  String get catalogueStatesCheckAgain => 'మళ్ళీ చూడండి';

  @override
  String itemRowItemLimit(int max) {
    return 'ఒక్క ఐటమ్ $max వరకే యాడ్ చేయగలరు.';
  }

  @override
  String itemRowBasketFull(int max) {
    return 'ఒక బాస్కెట్‌లో $max రకాల ఐటమ్స్ వరకే పడతాయి.';
  }

  @override
  String itemRowWas(String price) {
    return ' · ముందు $price';
  }

  @override
  String itemRowWasSemantics(String price, String oldPrice) {
    return '$price, ముందు $oldPrice';
  }

  @override
  String get searchScreenHint => 'షర్ట్, చీర, బెడ్‌షీట్ వెతకండి…';

  @override
  String get searchScreenClear => 'వెతకడం క్లియర్ చేయండి';

  @override
  String get searchScreenLoading => 'ధరలు వస్తున్నాయి…';

  @override
  String searchScreenNoMatch(String query) {
    return '\"$query\"కి ఐటమ్స్ ఏమీ దొరకలేదు';
  }

  @override
  String get searchScreenTryDifferent =>
      'షర్ట్, చీర లాంటి వేరే పదం ట్రై చేయండి. మా లిస్ట్‌లో లేనిది కావాలా? మాకు కాల్ చేయండి, సహాయం చేస్తాం.';

  @override
  String searchScreenCall(String phone) {
    return '$phoneకి కాల్ చేయండి';
  }

  @override
  String get searchScreenPopular => 'పాపులర్';

  @override
  String get offersScreenTitle => 'ఆఫర్లు';

  @override
  String get offersScreenLoading => 'ఆఫర్లు వస్తున్నాయి';

  @override
  String get offersScreenCouldNotLoad => 'ఆఫర్లు చూపించలేకపోయాం';

  @override
  String get offersScreenTryLater => 'కాసేపాగి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get offersScreenEmptyTitle => 'ఇప్పుడు ఆఫర్లు లేవు';

  @override
  String get offersScreenEmptyBody =>
      'ఆఫర్లు వచ్చినప్పుడు ఇక్కడ కనిపిస్తాయి. మళ్ళీ చూడడానికి కిందకి లాగండి.';

  @override
  String promoCodeCopied(String code) {
    return 'కోడ్ $code కాపీ అయింది. మీ బాస్కెట్‌లో వాడండి.';
  }

  @override
  String promoCodeSemantics(String code) {
    return 'కోడ్ $code';
  }

  @override
  String promoCodeCopySemantics(String code) {
    return 'కోడ్ $code కాపీ చేయండి';
  }

  @override
  String promotionsUpTo(String amount) {
    return '$amount వరకు';
  }

  @override
  String promotionsMinOrder(String amount) {
    return 'కనీస ఆర్డర్ $amount';
  }

  @override
  String promotionsValidTill(String date) {
    return '$date వరకు';
  }

  @override
  String promotionsPerCustomer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఒక్కొక్కరికి $count సార్లు',
      two: 'ఒక్కొక్కరికి రెండుసార్లు',
      one: 'ఒక్కొక్కరికి ఒక్కసారి',
    );
    return '$_temp0';
  }

  @override
  String promotionsPercentOff(String value) {
    return '$value% తగ్గింపు';
  }

  @override
  String promotionsAmountOff(String amount) {
    return '$amount తగ్గింపు';
  }

  @override
  String get promotionsOffer => 'ఆఫర్';

  @override
  String get inviteScreenTitle => 'ఫ్రెండ్స్‌ని ఆహ్వానించండి';

  @override
  String get inviteScreenCouldNotLoad => 'మీ ఇన్వైట్ చూపించలేకపోయాం';

  @override
  String get inviteScreenLoading => 'మీ ఇన్వైట్ వస్తోంది';

  @override
  String inviteScreenCodeCopied(String code) {
    return 'కోడ్ $code కాపీ అయింది';
  }

  @override
  String inviteScreenHeadline(String give, String get) {
    return '$give ఇవ్వండి, $get పొందండి';
  }

  @override
  String inviteScreenExplainer(String give, String minOrder, String get) {
    return 'మీ ఫ్రెండ్‌కి $minOrder లేదా అంతకంటే ఎక్కువ ఉన్న మొదటి ఆర్డర్‌పై $give తగ్గుతుంది. ఆ ఆర్డర్ డెలివరీ అయ్యాక, మీ తర్వాతి ఆర్డర్ కోసం మీకు $get కోడ్ వస్తుంది.';
  }

  @override
  String get inviteScreenYourCode => 'మీ కోడ్';

  @override
  String get inviteScreenShare => 'ఇన్వైట్ షేర్ చేయండి';

  @override
  String get inviteScreenCopyCode => 'కోడ్ కాపీ చేయండి';

  @override
  String inviteScreenFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count మంది ఫ్రెండ్స్',
      one: '1 ఫ్రెండ్',
    );
    return '$_temp0';
  }

  @override
  String inviteScreenRewards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count రివార్డ్స్',
      one: '1 రివార్డ్',
    );
    return '$_temp0';
  }

  @override
  String inviteScreenStats(String friends, String rewards) {
    return '$friends మీ కోడ్ వాడారు · $rewards వచ్చాయి';
  }

  @override
  String get inviteScreenRewardCodes => 'మీ రివార్డ్ కోడ్లు';

  @override
  String get inviteScreenFinePrint =>
      'ఒక్కో ఫ్రెండ్‌కి ఒక్క రివార్డ్, అది కూడా వాళ్ల మొదటి ఆర్డర్‌కి మాత్రమే. రివార్డ్ కోడ్ ఒక్క ఆర్డర్‌కే పనిచేస్తుంది, క్యాష్‌గా మార్చుకోలేరు.';

  @override
  String get inviteScreenUsed => 'వాడేశారు';

  @override
  String get inviteScreenExpired => 'గడువు ముగిసింది';

  @override
  String inviteScreenRewardStatus(String amount, String date) {
    return '$amount తగ్గింపు · $date లోపు వాడండి';
  }

  @override
  String inviteScreenCopyRewardCode(String code) {
    return 'కోడ్ $code కాపీ చేయండి';
  }

  @override
  String get referralNotFound => 'మీ ఫ్రెండ్ కోడ్ మాకు దొరకలేదు.';

  @override
  String get referralSelf =>
      'ఇది మీ సొంత ఇన్వైట్ కోడ్. దీన్ని ఫ్రెండ్స్‌తో షేర్ చేయండి.';

  @override
  String get referralNotFirstOrder =>
      'ఫ్రెండ్ కోడ్ మీ మొదటి ఆర్డర్‌కి మాత్రమే పనిచేస్తుంది.';

  @override
  String get referralPhoneUsed =>
      'ఈ మొబైల్ నంబర్‌తో ఇప్పటికే ఫ్రెండ్ కోడ్ వాడారు.';

  @override
  String get referralUnknown => 'మీ ఫ్రెండ్ కోడ్ ఈ ఆర్డర్‌కి పనిచేయదు.';

  @override
  String areaInterestConsent(String place) {
    return '$placeలో పికప్ మొదలుపెట్టినప్పుడు మీకు చెప్పడానికి మీ అకౌంట్‌లోని మొబైల్ నంబర్ వాడతాం. ఇంకెందుకూ వాడం.';
  }

  @override
  String areaInterestConsentPhone(String phone, String place) {
    return '$placeలో పికప్ మొదలుపెట్టినప్పుడు మీకు చెప్పడానికి మీరు సైన్ ఇన్ చేసిన నంబర్ $phone వాడతాం. ఇంకెందుకూ వాడం.';
  }

  @override
  String get areaInterestOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get areaInterestPhoneRequired =>
      'ముందు మీ మొబైల్ నంబర్ యాడ్ చేయండి, మిమ్మల్ని ఎక్కడ సంప్రదించాలో మాకు తెలుస్తుంది.';

  @override
  String get areaInterestNowServed =>
      'మంచి వార్త: ఈ అడ్రస్ నుంచి ఇప్పుడు పికప్ చేస్తున్నాం. మీరు పికప్ బుక్ చేయొచ్చు.';

  @override
  String get areaInterestFailed => 'సేవ్ చేయలేకపోయాం. మళ్ళీ ప్రయత్నించండి.';

  @override
  String tellMeCardThanks(String place) {
    return 'థ్యాంక్స్. $placeలో పికప్ మొదలుపెట్టగానే మీకు చెబుతాం.';
  }

  @override
  String get tellMeCardAddMobile => 'మీ మొబైల్ నంబర్ యాడ్ చేయండి';

  @override
  String get tellMeCardTellMe => 'మీరు ఇక్కడికి వచ్చినప్పుడు చెప్పండి';

  @override
  String tellMeCardNeedMobile(String place) {
    return '$placeలో పికప్ మొదలుపెట్టినప్పుడు మిమ్మల్ని సంప్రదించడానికి మాకు మొబైల్ నంబర్ కావాలి.';
  }

  @override
  String get orderStageReviewPrice => 'కొత్త ధర చూడండి';

  @override
  String get orderStageAddToCareNote => 'మీ కేర్ నోట్‌కి జోడించండి';

  @override
  String get orderStageAddCareNote => 'కేర్ నోట్ రాయండి';

  @override
  String get orderStageReportIssue => 'సమస్య చెప్పండి';

  @override
  String get careNoteViewTitle => 'మీ కేర్ నోట్';

  @override
  String careNoteViewPhotoLabel(int index, int total) {
    return '$totalలో $indexవ ఫోటో';
  }

  @override
  String careNoteViewTapToEnlarge(String label) {
    return '$label, పెద్దగా చూడటానికి ట్యాప్ చేయండి';
  }

  @override
  String get careNoteViewClosePhoto => 'ఫోటో మూసేయండి';

  @override
  String intakeReceiptPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count పీసులు',
      one: '1 పీస్',
    );
    return '$_temp0';
  }

  @override
  String intakeReceiptHeadline(String pieces, String time) {
    return 'పికప్‌లో లెక్కించారు · $pieces · $time';
  }

  @override
  String intakeReceiptPhotoLabel(int index, int total) {
    return '$totalలో $indexవ పికప్ ఫోటో';
  }

  @override
  String refundListTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'రీఫండ్‌లు',
      one: 'రీఫండ్',
    );
    return '$_temp0';
  }

  @override
  String get refundListFailed =>
      'రీఫండ్ పూర్తి కాలేదు. సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get orderBillTitle => 'ఐటమ్స్, బిల్లు';

  @override
  String get orderBillLoadFailed => 'ఈ బిల్లు లోడ్ కాలేదు';

  @override
  String get orderBillSavedCopy =>
      'సేవ్ చేసిన బిల్లు చూపిస్తున్నాం. ఇది పాతది కావచ్చు.';

  @override
  String get orderBillItems => 'ఐటమ్స్';

  @override
  String get orderBillCountedAtPickup => 'పికప్‌లో లెక్కించారు';

  @override
  String orderBillPickedUp(String day) {
    return '$day పికప్ అయింది';
  }

  @override
  String orderBillDelivered(String day) {
    return '$day డెలివరీ అయింది';
  }

  @override
  String orderBillPickupMissed(String day) {
    return '$day పికప్ మిస్ అయింది';
  }

  @override
  String orderBillDelivery(String day) {
    return 'డెలివరీ $day';
  }

  @override
  String get orderBillPaid => 'చెల్లించారు';

  @override
  String get orderBillRefundActivity => 'రీఫండ్ వివరాలు';

  @override
  String orderBillAmountDue(String amount) {
    return '$amount బాకీ';
  }

  @override
  String get orderBillUnpaid => 'చెల్లించలేదు';

  @override
  String orderBillItemsCount(int count) {
    return 'ఐటమ్స్ ($count)';
  }

  @override
  String get orderBillDiscount => 'డిస్కౌంట్';

  @override
  String get orderBillTravelCharge => 'ట్రావెల్ ఛార్జ్';

  @override
  String get orderBillTravelKept => 'ఉంచుకున్నాం: మా టీమ్ అప్పటికే బయలుదేరింది';

  @override
  String get orderBillTotal => 'మొత్తం';

  @override
  String get orderBillRefunded => 'రీఫండ్ అయింది';

  @override
  String get orderBillRefundPending => 'రీఫండ్ రావాల్సి ఉంది';

  @override
  String get orderBillDue => 'బాకీ';

  @override
  String get orderDetailTitle => 'ఆర్డర్';

  @override
  String orderDetailAppBarTitle(String number) {
    return 'ఆర్డర్ $number';
  }

  @override
  String get orderDetailChangePickupTime => 'పికప్ సమయం మార్చండి';

  @override
  String get orderDetailChatOnWhatsApp => 'WhatsAppలో చాట్ చేయండి';

  @override
  String get orderDetailReportProblem => 'సమస్య చెప్పండి';

  @override
  String get orderDetailReports => 'ఈ ఆర్డర్‌పై చెప్పిన సమస్యలు';

  @override
  String get orderDetailHelpTooltip => 'ఈ ఆర్డర్‌కి సహాయం పొందండి';

  @override
  String get orderDetailBookAgain => 'మళ్ళీ బుక్ చేయండి';

  @override
  String get orderDetailBookSameAgain => 'ఇదే మళ్ళీ బుక్ చేయండి';

  @override
  String orderDetailPay(String amount) {
    return '$amount చెల్లించండి';
  }

  @override
  String orderDetailPayOnline(String amount) {
    return '$amount ఆన్‌లైన్‌లో చెల్లించండి';
  }

  @override
  String get orderDetailCancelOrder => 'ఆర్డర్ రద్దు చేయండి';

  @override
  String get orderDetailFreeToCancel =>
      'మీ బట్టలు పికప్ అయ్యే వరకు ఫ్రీగా రద్దు చేయొచ్చు.';

  @override
  String get orderDetailPickedUp => 'పికప్ అయింది';

  @override
  String get orderDetailCount => 'లెక్క';

  @override
  String get orderDetailPaid => 'చెల్లించారు';

  @override
  String get orderDetailPaymentDue => 'పేమెంట్ బాకీ';

  @override
  String orderDetailAmountDue(String amount) {
    return '$amount బాకీ';
  }

  @override
  String get orderDetailItemsAndBill => 'ఐటమ్స్, బిల్లు';

  @override
  String get orderDetailSomethingWrong => 'ఏదైనా ఐటమ్‌లో సమస్య ఉందా?';

  @override
  String get orderDetailTravelKept =>
      'ట్రావెల్ ఛార్జ్ ఉంచుకున్నాం: మా టీమ్ అప్పటికే బయలుదేరింది';

  @override
  String get orderDetailWasBookedFor => 'బుక్ చేసిన సమయం';

  @override
  String get orderDetailAmount => 'మొత్తం';

  @override
  String orderDetailNothingCharged(String amount) {
    return '$amount · ఏమీ తీసుకోలేదు';
  }

  @override
  String get orderDetailKeptForTravel => 'ట్రావెల్ కోసం ఉంచుకున్నది';

  @override
  String get orderDetailDeliveryPartner => 'డెలివరీ టీమ్';

  @override
  String get orderDetailPickupPartner => 'పికప్ టీమ్';

  @override
  String get orderDetailPartnerComing => 'మీ బట్టలు తీసుకోవడానికి వస్తున్నారు';

  @override
  String get orderDetailPartnerWillBring => 'మీ బట్టలు తిరిగి తెస్తారు';

  @override
  String get orderDetailPartnerBringing => 'మీ బట్టలు తిరిగి తెస్తున్నారు';

  @override
  String get orderDetailPartnerPickedUp => 'మీ బట్టలు తీసుకున్నారు';

  @override
  String get orderDetailDueSwitchToCash =>
      'ఇంకా చెల్లించలేదు. డెలివరీ తర్వాత (క్యాష్ లేదా UPI) కూడా చెల్లించవచ్చు.';

  @override
  String orderDetailDuePartPaid(String paid) {
    return '$paid చెల్లించారు. మిగతాది డెలివరీ తర్వాత కూడా చెల్లించవచ్చు (నగదు లేదా UPI).';
  }

  @override
  String orderDetailDuePayDriver(String name) {
    return 'లేదా ఇంటి దగ్గర $nameకి క్యాష్ లేదా UPI ద్వారా చెల్లించండి.';
  }

  @override
  String get orderDetailDuePayPartner =>
      'లేదా బట్టలు తిరిగి వచ్చినప్పుడు క్యాష్ లేదా UPI ద్వారా చెల్లించండి.';

  @override
  String orderDetailCancelledSnack(String number) {
    return 'ఆర్డర్ $number రద్దయింది';
  }

  @override
  String get orderDetailReplaceBasketTitle => 'మీ బాస్కెట్ మార్చాలా?';

  @override
  String get orderDetailReplaceBasketBody =>
      'మీ బాస్కెట్‌లో ఇప్పటికే ఐటమ్స్ ఉన్నాయి. వాటి బదులు ఈ ఆర్డర్ ఐటమ్స్ వస్తాయి.';

  @override
  String get orderDetailReplace => 'మార్చండి';

  @override
  String get orderDetailHelpTitle => 'ఈ ఆర్డర్‌కి సహాయం కావాలా?';

  @override
  String orderDetailHelpBody(String number) {
    return '$number చెప్పండి, వెంటనే వెతికి పెడతాం.';
  }

  @override
  String orderDetailCallNumber(String phone) {
    return '$phoneకి కాల్ చేయండి';
  }

  @override
  String orderDetailEmail(String email) {
    return '$emailకి ఈమెయిల్ చేయండి';
  }

  @override
  String get orderDetailDelivered => 'డెలివరీ అయింది';

  @override
  String orderDetailDeliveredBy(String name) {
    return '$name తెచ్చారు';
  }

  @override
  String get orderDetailCancelledChip => 'రద్దయింది';

  @override
  String get orderDetailCancelledByStaff => 'ఈ ఆర్డర్ రద్దయింది';

  @override
  String get orderDetailCancelledByYou => 'మీరు ఈ ఆర్డర్ రద్దు చేశారు';

  @override
  String get orderDetailPickupRunningLate => 'పికప్ ఆలస్యం అవుతోంది';

  @override
  String orderDetailEstimateMissed(String day, String window) {
    return 'డెలివరీ అనుకున్న సమయం దాటిపోయింది: $day, $window. అప్‌డేట్ కోసం సపోర్ట్‌ని సంప్రదించండి.';
  }

  @override
  String orderDetailWindow(String day, String window) {
    return 'సమయం $day, $window';
  }

  @override
  String orderDetailPickupWhen(String day, String window) {
    return 'పికప్ $day, $window';
  }

  @override
  String orderDetailArriving(String day, String window) {
    return 'వచ్చేది $day, $window';
  }

  @override
  String orderDetailBackBy(String day, String window) {
    return '$day, $window లోపు తిరిగి వస్తాయి';
  }

  @override
  String orderDetailStep(int step) {
    return '5లో $stepవ స్టెప్';
  }

  @override
  String get orderDetailCallUs => 'మాకు కాల్ చేయండి';

  @override
  String orderDetailDelayedNear(String time, String day) {
    return 'మా రాక ఆలస్యం అవుతోంది. $day $time లోపు రాలేకపోతే మీకు కాల్ చేస్తాం.';
  }

  @override
  String orderDetailDelayedFar(String time, String day) {
    return 'మా రాక ఆలస్యం అవుతోంది. $day $time లోపు రాలేకపోతే మీకు కాల్ చేస్తాం.';
  }

  @override
  String get orderDetailMissedTitle => 'మీ పికప్‌కి రాలేకపోయాం';

  @override
  String orderDetailMissedWhen(String day, String window) {
    return '$day, $window';
  }

  @override
  String get orderDetailMissedCanReschedule =>
      'క్షమించండి, సమయానికి మేము రాలేకపోయాం. కొత్త సమయం ఎంచుకోండి, అప్పుడు వస్తాం.';

  @override
  String get orderDetailMissedNoReschedule =>
      'క్షమించండి, సమయానికి మేము రాలేకపోయాం. మాకు మెసేజ్ లేదా కాల్ చేయండి, మేం సరిచేస్తాం.';

  @override
  String get orderDetailPickNewTime => 'కొత్త సమయం ఎంచుకోండి';

  @override
  String orderDetailCancelAndRefund(String amount) {
    return 'రద్దు చేసి $amount రీఫండ్ పొందండి';
  }

  @override
  String get orderDetailWhatsAppUs => 'మాకు WhatsApp చేయండి';

  @override
  String get orderDetailYourPartner => 'IronDost టీమ్';

  @override
  String get orderDetailPartnerPendingBody =>
      'మీ పికప్, డెలివరీని మా టీమ్ చూసుకుంటుంది.';

  @override
  String orderDetailCallPartner(String name) {
    return '$nameకి కాల్ చేయండి';
  }

  @override
  String orderDetailViewBillSemantics(String pieces, String total) {
    return 'బిల్లు చూడండి. $pieces, $total';
  }

  @override
  String get orderDetailViewBill => 'బిల్లు చూడండి';

  @override
  String get orderDetailLoadFailed => 'ఈ ఆర్డర్ లోడ్ కాలేదు';

  @override
  String get orderDetailOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చెక్ చేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get orderDetailTryLater => 'కొద్దిసేపటి తర్వాత మళ్ళీ ప్రయత్నించండి.';

  @override
  String rescheduleOrderChangesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఇంకా $count సార్లు మార్చవచ్చు',
      one: 'ఇంకా 1 సారి మార్చవచ్చు',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderErrorOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఏమీ మారలేదు. ఇంటర్నెట్ చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get rescheduleOrderErrorNotAllowed =>
      'ఈ ఆర్డర్‌ను ఇక మార్చలేము. మీ బట్టలు ఇప్పటికే పికప్ అయి ఉండవచ్చు. సహాయం కావాలంటే మాకు కాల్ చేయండి.';

  @override
  String get rescheduleOrderErrorLimit =>
      'ఈ ఆర్డర్‌కు ఉన్న మార్పులన్నీ వాడేశారు. ఇంకోసారి మార్చాలంటే మాకు కాల్ చేయండి.';

  @override
  String get rescheduleOrderErrorUnchanged =>
      'ఈ ఆర్డర్‌కు ఇప్పటికే ఇదే సమయం ఉంది.';

  @override
  String get rescheduleOrderErrorGeneric =>
      'సమయం మార్చలేకపోయాము. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get rescheduleOrderDeliveryChanged => 'డెలివరీ సమయం మారింది';

  @override
  String get rescheduleOrderPickupChanged => 'పికప్ సమయం మారింది';

  @override
  String get rescheduleOrderTimeRefused =>
      'ఆ సమయం ఇప్పుడు అందుబాటులో లేదు. దయచేసి వేరే సమయం ఎంచుకోండి.';

  @override
  String get rescheduleOrderSlotFull =>
      'ఆ పికప్ సమయం ఇప్పుడే నిండిపోయింది. దయచేసి వేరే సమయం ఎంచుకోండి. మీ ప్రస్తుత సమయం మారలేదు.';

  @override
  String get rescheduleOrderTitle => 'పికప్ సమయం మార్చండి';

  @override
  String get rescheduleOrderBookedFor => 'బుక్ చేసిన సమయం';

  @override
  String rescheduleOrderCurrentPickup(String when) {
    return 'పికప్ $when';
  }

  @override
  String rescheduleOrderCurrentDelivery(String when) {
    return 'డెలివరీ $when';
  }

  @override
  String rescheduleOrderTimesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఈ సమయాన్ని ఇంకా $count సార్లు మార్చవచ్చు.',
      one: 'ఈ సమయాన్ని ఇంకా 1 సారి మార్చవచ్చు.',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderDeliveryKept =>
      'మీ డెలివరీ సమయం బుక్ చేసినట్టే ఉంటుంది.';

  @override
  String rescheduleOrderDeliveryMoved(String when) {
    return 'కొత్త పికప్ తర్వాత రావడానికి మీ డెలివరీ $when కి మారింది. మీరు వేరే సమయం ఎంచుకోవచ్చు.';
  }

  @override
  String get rescheduleOrderReview => 'మార్పు చూడండి';

  @override
  String get rescheduleOrderPickDifferent =>
      'ముందుకు వెళ్ళడానికి వేరే సమయం ఎంచుకోండి.';

  @override
  String get rescheduleOrderStartedTitle => 'ఇప్పుడు సమయం మార్చలేము';

  @override
  String get rescheduleOrderStartedBody =>
      'మీ బట్టలు పికప్ అవ్వకముందే సమయం మార్చగలరు. సహాయం కావాలంటే మాకు కాల్ చేయండి.';

  @override
  String get rescheduleOrderUsedTitle => 'మీ మార్పులన్నీ వాడేశారు';

  @override
  String rescheduleOrderUsedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'మీరు ఈ సమయాన్ని ఇప్పటికే $count సార్లు మార్చారు. ఇంకోసారి మార్చాలంటే మాకు కాల్ చేయండి.',
      one: 'మీరు ఈ సమయాన్ని ఇప్పటికే ఒకసారి మార్చారు. ఇంకోసారి మార్చాలంటే మాకు కాల్ చేయండి.',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderClosedTitle => 'సమయం మార్చలేము';

  @override
  String get rescheduleOrderClosedBody =>
      'ఈ ఆర్డర్ గురించి సహాయం కావాలంటే మాకు కాల్ చేయండి.';

  @override
  String get rescheduleOrderCallUs => 'మాకు కాల్ చేయండి';

  @override
  String get rescheduleOrderBackToOrder => 'ఆర్డర్‌కు వెనక్కి';

  @override
  String get rescheduleOrderPickup => 'పికప్';

  @override
  String get rescheduleOrderDelivery => 'డెలివరీ';

  @override
  String rescheduleOrderWas(String when) {
    return 'ఇంతకు ముందు $when';
  }

  @override
  String get rescheduleOrderConfirmPickupTitle => 'పికప్ సమయం మార్చాలా?';

  @override
  String get rescheduleOrderConfirmDeliveryTitle => 'డెలివరీ సమయం మార్చాలా?';

  @override
  String get rescheduleOrderPricesSame => 'మీ ధరలు మారవు.';

  @override
  String rescheduleOrderDeliveryStays(String when) {
    return 'డెలివరీ $when కే ఉంటుంది.';
  }

  @override
  String get rescheduleOrderPartnerAssigned =>
      'ఈ పికప్‌కి మా టీమ్ ఇప్పటికే షెడ్యూల్ అయింది. కొత్త సమయాన్ని వారికి తెలియజేస్తాము.';

  @override
  String get rescheduleOrderLastChange => 'ఈ ఆర్డర్‌కు ఇదే మీ చివరి మార్పు.';

  @override
  String rescheduleOrderChangesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'దీని తర్వాత ఇంకా $count సార్లు మార్చవచ్చు.',
      one: 'దీని తర్వాత ఇంకా ఒకసారి మార్చవచ్చు.',
    );
    return '$_temp0';
  }

  @override
  String get rescheduleOrderConfirm => 'మార్పు ఖరారు చేయండి';

  @override
  String get rescheduleOrderKeepCurrent => 'ఇప్పటి సమయమే ఉంచండి';

  @override
  String get priceApprovalTitlePending => 'కొత్త మొత్తానికి మీ OK కావాలి';

  @override
  String get priceApprovalTitleApproved => 'కొత్త మొత్తం ఒప్పుకున్నారు';

  @override
  String get priceApprovalTitleDeclined => 'కొత్త మొత్తం వద్దన్నారు';

  @override
  String get priceApprovalTitleExpired => 'ధర అభ్యర్థన గడువు ముగిసింది';

  @override
  String get priceApprovalTitleOther => 'ధర అభ్యర్థన';

  @override
  String get priceApprovalBodyPending => 'మీరు ఒప్పుకునే వరకు మీ బిల్లు మారదు.';

  @override
  String get priceApprovalBodyApproved =>
      'ఒప్పుకున్న కొత్త బిల్లు ఇప్పుడు వర్తిస్తుంది.';

  @override
  String get priceApprovalBodyOther => 'మీ పాత బిల్లే ఉంటుంది.';

  @override
  String get priceApprovalReviewButton => 'ధర మార్పు చూడండి';

  @override
  String get priceApprovalErrorChanged =>
      'ఈ అభ్యర్థన మారింది లేదా గడువు ముగిసింది. మూసి, ఆర్డర్‌ను రిఫ్రెష్ చేసి ప్రస్తుత బిల్లు చూడండి.';

  @override
  String get priceApprovalErrorSave =>
      'మీ నిర్ణయం సేవ్ కాలేదు. ఈ స్క్రీన్ వల్ల మీ బిల్లు మారలేదు. మళ్ళీ ప్రయత్నించండి.';

  @override
  String get priceApprovalSheetTitle => 'కొత్త మొత్తం చూడండి';

  @override
  String get priceApprovalWhatChanged => 'ఏమి మారింది';

  @override
  String priceApprovalDecideBy(String deadline) {
    return '$deadline లోపు నిర్ణయించండి. మీరు వద్దన్నా లేదా స్పందించకపోయినా పాత బిల్లే ఉంటుంది. ఐటమ్స్ లెక్క గురించి మా టీమ్ మిమ్మల్ని సంప్రదిస్తుంది.';
  }

  @override
  String get priceApprovalStatusApproved =>
      'ఈ అభ్యర్థనను ఒప్పుకున్నారు. ప్రస్తుత బిల్లు కోసం ఆర్డర్ తెరవండి.';

  @override
  String get priceApprovalStatusDeclined =>
      'ఈ అభ్యర్థనను వద్దన్నారు. ప్రస్తుత బిల్లు కోసం ఆర్డర్ తెరవండి.';

  @override
  String get priceApprovalStatusExpired =>
      'ఈ అభ్యర్థన గడువు ముగిసింది. ప్రస్తుత బిల్లు కోసం ఆర్డర్ తెరవండి.';

  @override
  String get priceApprovalStatusOther =>
      'ఈ అభ్యర్థన ఇక మీ నిర్ణయం కోసం ఎదురుచూడటం లేదు. ప్రస్తుత బిల్లు కోసం ఆర్డర్ తెరవండి.';

  @override
  String priceApprovalApprove(String amount) {
    return '$amount ఒప్పుకోండి';
  }

  @override
  String get priceApprovalDecline => 'కొత్త మొత్తం వద్దు';

  @override
  String get priceApprovalUnitPairs => ' జతలు';

  @override
  String get priceApprovalUnitSets => ' సెట్లు';

  @override
  String get priceApprovalTagNew => 'కొత్తది';

  @override
  String get priceApprovalTagRemoved => 'తీసేశారు';

  @override
  String get priceApprovalItems => 'ఐటమ్స్';

  @override
  String get priceApprovalDiscount => 'డిస్కౌంట్';

  @override
  String get priceApprovalTravelCharge => 'ట్రావెల్ చార్జ్';

  @override
  String get priceApprovalAcceptedTotal => 'ఒప్పుకున్న మొత్తం';

  @override
  String get priceApprovalIncrease => 'పెరిగింది';

  @override
  String get priceApprovalDecrease => 'తగ్గింది';

  @override
  String get priceApprovalNewTotal => 'కొత్త మొత్తం';

  @override
  String priceApprovalAmountWas(String amount, String previous) {
    return '$amount, ఇంతకు ముందు $previous';
  }

  @override
  String get orderConfirmedTitle => 'పికప్ బుక్ అయింది';

  @override
  String orderConfirmedWhenToday(String window) {
    return 'ఈరోజు $window మా టీమ్ వస్తుంది. మేము బయలుదేరినప్పుడు మీకు చెప్తాము.';
  }

  @override
  String orderConfirmedWhenDay(String day, String window) {
    return '$day న $window మా టీమ్ వస్తుంది. మేము బయలుదేరినప్పుడు మీకు చెప్తాము.';
  }

  @override
  String orderConfirmedWindow(String from, String to) {
    return '$from నుండి $to మధ్య';
  }

  @override
  String get orderConfirmedTrack => 'ఆర్డర్ ట్రాక్ చేయండి';

  @override
  String get orderConfirmedBackHome => 'హోమ్‌కు వెనక్కి';

  @override
  String get orderConfirmedPickup => 'పికప్';

  @override
  String get orderConfirmedDelivery => 'డెలివరీ';

  @override
  String get orderConfirmedStep1Title => 'మీ ఇంటి నుంచి పికప్';

  @override
  String get orderConfirmedStep1Body =>
      'మీరు ఎంచుకున్న సమయంలో మేము బట్టలు తీసుకెళ్తాం.';

  @override
  String get orderConfirmedStep2Title => 'మా వర్క్‌షాప్‌లో ఇస్త్రీ';

  @override
  String get orderConfirmedStep2Body => 'ప్రతి దశను ఆర్డర్లు ట్యాబ్‌లో చూడండి.';

  @override
  String get orderConfirmedStep3Title => 'మీ ఇంటికి తిరిగి తెస్తాము';

  @override
  String get orderConfirmedStep3Body =>
      'మీరు ఎంచుకున్న సమయంలో మేము డెలివరీ చేస్తాం.';

  @override
  String get orderConfirmedNextTitle => 'తర్వాత ఏమి జరుగుతుంది';

  @override
  String orderConfirmedPaid(String amount) {
    return '$amount చెల్లించారు';
  }

  @override
  String orderConfirmedPayAtDelivery(String amount) {
    return 'డెలివరీ తర్వాత $amount చెల్లించండి (క్యాష్ లేదా UPI)';
  }

  @override
  String get orderConfirmedPaymentPending => 'పేమెంట్ పెండింగ్‌లో ఉంది';

  @override
  String get ordersScreenTitle => 'ఆర్డర్లు';

  @override
  String get ordersScreenFilterLabel => 'ఆర్డర్ ఫిల్టర్';

  @override
  String ordersScreenActiveCount(int count) {
    return 'నడుస్తున్నవి ($count)';
  }

  @override
  String get ordersScreenActive => 'నడుస్తున్నవి';

  @override
  String get ordersScreenPast => 'పాతవి';

  @override
  String get ordersScreenLoadError => 'మీ ఆర్డర్లు లోడ్ కాలేదు';

  @override
  String get ordersScreenOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get ordersScreenTryLater => 'కాసేపటి తర్వాత మళ్ళీ ప్రయత్నించండి.';

  @override
  String get ordersScreenNoActiveTitle => 'నడుస్తున్న ఆర్డర్లు లేవు';

  @override
  String get ordersScreenNoActiveBody =>
      'మీ ప్రస్తుత పికప్‌లు ఇక్కడ కనిపిస్తాయి. హోమ్ నుండి కొత్త పికప్ బుక్ చేయండి.';

  @override
  String get ordersScreenGoHome => 'హోమ్‌కు వెళ్ళండి';

  @override
  String get ordersScreenNoPastTitle => 'ఇంకా పాత ఆర్డర్లు లేవు';

  @override
  String get ordersScreenNoPastBody =>
      'డెలివరీ అయిన, రద్దయిన ఆర్డర్లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get ordersScreenLoadMoreFailed =>
      'ఇంకా లోడ్ కాలేదు. మళ్ళీ ప్రయత్నించండి';

  @override
  String get ordersScreenLoading => 'మీ ఆర్డర్లు లోడ్ అవుతున్నాయి';

  @override
  String ratingCardReport(int stars) {
    return '$stars★ రేటింగ్ ఇచ్చారు';
  }

  @override
  String ratingCardReportWithNote(int stars, String note) {
    return '$stars★ రేటింగ్ ఇచ్చారు: $note';
  }

  @override
  String ratingCardRateTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count స్టార్లు ఇవ్వండి',
      one: '1 స్టార్ ఇవ్వండి',
    );
    return '$_temp0';
  }

  @override
  String ratingCardRatedSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'మీరు ఈ ఆర్డర్‌కు $count స్టార్లు ఇచ్చారు',
      one: 'మీరు ఈ ఆర్డర్‌కు 1 స్టార్ ఇచ్చారు',
    );
    return '$_temp0';
  }

  @override
  String get ratingCardErrorClosed =>
      'డెలివరీ అయిన 14 రోజుల తర్వాత రేటింగ్ ఇవ్వలేరు.';

  @override
  String get ratingCardErrorOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇంటర్నెట్ చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get ratingCardErrorSave =>
      'మీ రేటింగ్ సేవ్ కాలేదు. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get ratingCardThanksLow => 'ధన్యవాదాలు. ఏమి తప్పు జరిగిందో చెప్పండి.';

  @override
  String get ratingCardThanks => 'రేటింగ్ ఇచ్చినందుకు ధన్యవాదాలు!';

  @override
  String get ratingCardSaved => 'ఈ ఆర్డర్‌కు రేటింగ్ ఇచ్చినందుకు ధన్యవాదాలు.';

  @override
  String get ratingCardTitle => 'మా సర్వీస్ ఎలా ఉంది?';

  @override
  String get ratingCardSubtitle =>
      'ఈ ఆర్డర్‌కు రేటింగ్ ఇవ్వండి. మేము మెరుగుపడటానికి సహాయపడుతుంది.';

  @override
  String get ratingCardCommentLow => 'ఏమి తప్పు జరిగింది? (ఐచ్ఛికం)';

  @override
  String get ratingCardCommentHigh => 'ఇంకేమైనా చెప్పాలా? (ఐచ్ఛికం)';

  @override
  String get ratingCardSubmit => 'రేటింగ్ పంపండి';

  @override
  String get ratingCardYourRating => 'మీ రేటింగ్';

  @override
  String get cancelOrderReasonNotHome => 'నేను ఇంట్లో ఉండను';

  @override
  String get cancelOrderReasonMistake => 'పొరపాటున బుక్ చేశాను';

  @override
  String get cancelOrderReasonTime => 'ఆ సమయం నాకు కుదరదు';

  @override
  String get cancelOrderReasonOther => 'ఇంకేదైనా కారణం';

  @override
  String get cancelOrderErrorOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఏమీ రద్దు కాలేదు. ఇంటర్నెట్ చూసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get cancelOrderErrorPickedUp =>
      'మీ బట్టలు ఇప్పటికే పికప్ అయ్యాయి, కాబట్టి ఈ ఆర్డర్‌ను ఇక రద్దు చేయలేము. సహాయం కావాలంటే మాకు కాల్ చేయండి.';

  @override
  String get cancelOrderErrorGeneric =>
      'ఆర్డర్ రద్దు చేయలేకపోయాము. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get cancelOrderTitle => 'ఈ ఆర్డర్ రద్దు చేయాలా?';

  @override
  String get cancelOrderSubtitle =>
      'కారణం చెప్పండి (ఐచ్ఛికం). మేము మెరుగుపడటానికి సహాయపడుతుంది.';

  @override
  String cancelOrderPaidNote(String amount) {
    return 'మీరు $amount ఆన్‌లైన్‌లో చెల్లించారు. రద్దు చేసిన తర్వాత, రీఫండ్ స్టేటస్ కోసం సపోర్ట్‌ను సంప్రదించండి.';
  }

  @override
  String get cancelOrderNothingCharged =>
      'మీ దగ్గర ఏమీ వసూలు చేయలేదు, కాబట్టి రీఫండ్ అవసరం లేదు.';

  @override
  String get cancelOrderConfirm => 'ఆర్డర్ రద్దు చేయండి';

  @override
  String get cancelOrderKeep => 'ఆర్డర్ ఉంచండి';

  @override
  String get cancelOrderRescheduleInstead => 'బదులుగా సమయం మార్చండి';

  @override
  String payDueCashOk(String amount) {
    return 'సరే. మీ బట్టలు డెలివరీ అయిన తర్వాత $amount క్యాష్ లేదా UPI ద్వారా చెల్లించండి.';
  }

  @override
  String get payDueErrorOffline =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get payDueErrorCash =>
      'డెలివరీ తర్వాత చెల్లింపుకి మార్చలేకపోయాము. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String payDueTitle(String amount, String orderNumber) {
    return '$orderNumber కోసం $amount చెల్లించండి';
  }

  @override
  String payDueSubtitle(String pieces, String when) {
    return '$pieces. డెలివరీ $when.';
  }

  @override
  String get payDueOnlineTitle => 'ఇప్పుడే ఆన్‌లైన్‌లో చెల్లించండి';

  @override
  String get payDueOnlineBody => 'UPI, కార్డులు, నెట్‌బ్యాంకింగ్';

  @override
  String get payDueCashTitle => 'డెలివరీ తర్వాత చెల్లించండి (క్యాష్ లేదా UPI)';

  @override
  String get payDueCashBody =>
      'బట్టలు తిరిగి వచ్చినప్పుడు మా టీమ్‌కు చెల్లించండి';

  @override
  String payDuePayOnline(String amount) {
    return '$amount చెల్లించండి';
  }

  @override
  String payDuePayCash(String amount) {
    return 'డెలివరీ తర్వాత $amount చెల్లించండి';
  }

  @override
  String get payDueSecure => 'Razorpay ద్వారా సురక్షిత పేమెంట్';

  @override
  String get payDueCashNote =>
      'మీ బట్టలు డెలివరీ అయిన తర్వాత క్యాష్ లేదా UPI ద్వారా చెల్లిస్తారు';

  @override
  String get quantitiesPerPiece => 'ఒక్కో పీస్‌కి';

  @override
  String get quantitiesPerPair => 'ఒక్కో జతకి';

  @override
  String get quantitiesPerSet => 'ఒక్కో సెట్‌కి';

  @override
  String get quantitiesPerKg => 'కేజీకి (పూర్తి కేజీల లెక్కన)';

  @override
  String get quantitiesPerUnit => 'ఒక్కో యూనిట్‌కి';

  @override
  String quantitiesItems(int count, String quantity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$quantity ఐటమ్స్',
      one: '$quantity ఐటమ్',
    );
    return '$_temp0';
  }

  @override
  String quantitiesPairs(int count, String quantity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$quantity జతలు',
      one: '$quantity జత',
    );
    return '$_temp0';
  }

  @override
  String quantitiesSets(int count, String quantity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$quantity సెట్లు',
      one: '$quantity సెట్',
    );
    return '$_temp0';
  }

  @override
  String quantitiesKg(String quantity) {
    return '$quantity కేజీ';
  }

  @override
  String quantitiesUnits(String quantity) {
    return '$quantity యూనిట్లు';
  }

  @override
  String get orderStatusBooked => 'బుక్ అయింది';

  @override
  String get orderStatusPartnerAssigned => 'టీమ్ కేటాయించబడింది';

  @override
  String get orderStatusPickedUp => 'పికప్ అయింది';

  @override
  String get orderStatusBeingCleaned => 'క్లీన్ అవుతున్నాయి';

  @override
  String get orderStatusCheckedAndReady => 'చెక్ చేసి రెడీ';

  @override
  String get orderStatusOutForDeliverySoon => 'త్వరలో డెలివరీకి';

  @override
  String get orderStatusOutForDelivery => 'డెలివరీకి బయలుదేరింది';

  @override
  String get orderStatusDelivered => 'డెలివరీ అయింది';

  @override
  String get orderStatusCancelled => 'రద్దయింది';

  @override
  String get orderStatusUpdating => 'అప్‌డేట్ అవుతోంది';

  @override
  String get orderMissedLabel => 'పికప్ మిస్ అయింది';

  @override
  String get orderMissedHeadlinePickNewTime =>
      'పికప్ మిస్ అయింది · కొత్త సమయం ఎంచుకోండి';

  @override
  String get orderMissedHeadlineContactUs =>
      'పికప్ మిస్ అయింది · మమ్మల్ని సంప్రదించండి';

  @override
  String get orderMissedPickNewTime => 'కొత్త సమయం ఎంచుకోండి';

  @override
  String get orderMissedTrack => 'ట్రాక్ చేయండి';

  @override
  String get slotsMorning => 'ఉదయం';

  @override
  String get slotsAfternoon => 'మధ్యాహ్నం';

  @override
  String get slotsEvening => 'సాయంత్రం';

  @override
  String get slotsSlot => 'స్లాట్';

  @override
  String get slotsTodayInSentence => 'ఈరోజు';

  @override
  String get slotsTomorrowInSentence => 'రేపు';

  @override
  String get orderTextPaidOnlineAndCash => 'ఆన్‌లైన్‌లో, క్యాష్‌లో చెల్లించారు';

  @override
  String get orderTextPaidInCash => 'క్యాష్‌లో చెల్లించారు';

  @override
  String get orderTextPaidOnline => 'ఆన్‌లైన్‌లో చెల్లించారు';

  @override
  String get orderTextPaymentReceived => 'పేమెంట్ అందింది';

  @override
  String get orderTextRefundMethodOnline =>
      'మీరు ఆన్‌లైన్‌లో చెల్లించిన అదే పద్ధతికి';

  @override
  String get orderTextRefundMethodCash => 'క్యాష్';

  @override
  String get orderTextRefundMethodBank => 'బ్యాంక్ ట్రాన్స్‌ఫర్';

  @override
  String get orderTextRefundMethodOther => 'రీఫండ్';

  @override
  String get orderTextRefundPending => 'పెండింగ్';

  @override
  String get orderTextRefundCompleted => 'పూర్తయింది';

  @override
  String get orderTextRefundFailed => 'విఫలమైంది';

  @override
  String get orderTextRefundUnknown => 'సపోర్ట్‌తో కనుక్కోండి';

  @override
  String orderTextRefundGap(String amount) {
    return '$amountకి రీఫండ్ ఇంకా కన్ఫర్మ్ కాలేదు. తాజా స్టేటస్ కోసం సపోర్ట్‌ని సంప్రదించండి.';
  }

  @override
  String orderTextRefundedSentence(String amount) {
    return '$amount రీఫండ్ అయింది.';
  }

  @override
  String orderTextRefundPendingSentence(String amount) {
    return '$amount రీఫండ్ పెండింగ్‌లో ఉంది.';
  }

  @override
  String get orderTextNothingCharged => 'ఏమీ చార్జ్ చేయలేదు';

  @override
  String get orderTextTravelChargeKept => 'ట్రావెల్ చార్జ్ ఉంచుకున్నాం';

  @override
  String orderTextRefunded(String amount) {
    return '$amount రీఫండ్ అయింది';
  }

  @override
  String get orderTextRefundPendingShort => 'రీఫండ్ పెండింగ్';

  @override
  String orderTextDue(String amount) {
    return '$amount బాకీ';
  }

  @override
  String get orderTextPaid => 'చెల్లించారు';

  @override
  String get orderTimelineBooked => 'బుక్ అయింది';

  @override
  String get orderTimelinePickedUp => 'పికప్ అయింది';

  @override
  String get orderTimelineCleaning => 'క్లీనింగ్';

  @override
  String get orderTimelineOutForDelivery => 'డెలివరీకి బయలుదేరింది';

  @override
  String get orderTimelineDelivered => 'డెలివరీ అయింది';

  @override
  String orderTimelinePickupMissedOn(String day) {
    return '$day పికప్ మిస్ అయింది';
  }

  @override
  String orderTimelineLookingSince(String time) {
    return '$time నుంచి మీ పికప్ షెడ్యూల్ చేస్తున్నాం';
  }

  @override
  String get orderTimelineFindingPartner => 'మీ పికప్ షెడ్యూల్ చేస్తున్నాం';

  @override
  String get orderTimelinePartnerAssigned => 'టీమ్ కేటాయించబడింది';

  @override
  String orderTimelineCounted(String pieces) {
    return '$pieces లెక్కపెట్టాం';
  }

  @override
  String get orderTimelineBeingCleaned => 'క్లీన్ అవుతున్నాయి';

  @override
  String get orderTimelineCheckedReady => 'చేతితో చెక్ చేశాం · డెలివరీకి రెడీ';

  @override
  String orderTimelineCheckedAt(String time) {
    return '$timeకి చేతితో చెక్ చేశాం';
  }

  @override
  String get orderTimelineOnTheWay => 'దారిలో ఉన్నారు';

  @override
  String orderTimelineYourPartnerLeftAt(String time) {
    return 'మా టీమ్ $timeకి బయలుదేరింది';
  }

  @override
  String orderTimelineNamedPartnerLeftAt(String name, String time) {
    return '$name $timeకి బయలుదేరారు';
  }

  @override
  String orderTimelineNowMissed(String day) {
    return '$day మీ పికప్ మేము మిస్ అయ్యాం.';
  }

  @override
  String get orderTimelineNowStillFinding =>
      'మీ పికప్ కోసం ఇంకా ఏర్పాటు చేస్తున్నాం.';

  @override
  String get orderTimelineNowLiningUp => 'మీ పికప్ కోసం ఏర్పాటు చేస్తున్నాం.';

  @override
  String get orderTimelineNowPartnerOnWay =>
      'మీ బట్టలు తీసుకెళ్లడానికి మా టీమ్ వస్తోంది.';

  @override
  String get orderTimelineNowToWorkshop =>
      'మీ బట్టలు మా వర్క్‌షాప్‌కి వెళ్తున్నాయి.';

  @override
  String get orderTimelineNowBeingWashed =>
      'మీ బట్టలు జాగ్రత్తగా ఉతికి, ఇస్త్రీ చేస్తున్నాం.';

  @override
  String get orderTimelineNowCheckedPacked =>
      'ప్రతి బట్టనీ చేతితో చెక్ చేసి ప్యాక్ చేశాం.';

  @override
  String get orderTimelineNowBringingBack =>
      'త్వరలో మా టీమ్ మీ బట్టలు తిరిగి తెస్తుంది.';

  @override
  String get orderTimelineNowOnWayBack => 'మీ బట్టలు మీ దగ్గరికి వస్తున్నాయి.';

  @override
  String get orderTimelineNowDelivered =>
      'డెలివరీ అయింది: శుభ్రమైన బట్టలు, వేసుకోవడానికి రెడీ.';

  @override
  String get orderTimelineNowCancelled => 'ఈ ఆర్డర్ రద్దయింది.';

  @override
  String get orderTimelineNowUpdating => 'ఈ ఆర్డర్‌ని అప్‌డేట్ చేస్తున్నాం.';

  @override
  String get addressCardDefault => 'డిఫాల్ట్';

  @override
  String get addressCardNotInArea => 'ఈ ఏరియాకి ఇంకా రాలేదు';

  @override
  String addressCardEditTooltip(String label) {
    return '$label అడ్రస్ మార్చండి';
  }

  @override
  String cartBarItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఐటమ్స్',
      one: '1 ఐటమ్',
    );
    return '$_temp0';
  }

  @override
  String get cartBarReviewBasket => 'బాస్కెట్ చూడండి';

  @override
  String get idSelectFieldChooseOne => 'ఒకటి ఎంచుకోండి';

  @override
  String itemStepperAddName(String name) {
    return '$name యాడ్ చేయండి';
  }

  @override
  String itemStepperInBasket(String name, int quantity) {
    return '$name, బాస్కెట్‌లో $quantity';
  }

  @override
  String itemStepperRemoveOne(String name) {
    return 'ఒక $name తీసేయండి';
  }

  @override
  String itemStepperAddOne(String name) {
    return 'ఇంకో $name యాడ్ చేయండి';
  }

  @override
  String get orderCardCancelled => 'రద్దయింది';

  @override
  String get orderCardCancelledBeforePickup => 'పికప్‌కి ముందే రద్దయింది';

  @override
  String get orderCardPickNewTime => 'కొత్త సమయం ఎంచుకోండి';

  @override
  String get orderCardPayNow => 'ఇప్పుడే చెల్లించండి';

  @override
  String get orderCardDetails => 'వివరాలు';

  @override
  String get orderCardTrack => 'ట్రాక్ చేయండి';

  @override
  String get orderCardPickedUp => 'పికప్ అయింది';

  @override
  String get orderCardPickupMissed => 'పికప్ మిస్ అయింది';

  @override
  String get orderCardPickup => 'పికప్';

  @override
  String get orderCardDelivery => 'డెలివరీ';

  @override
  String get orderCardAfterNewPickup => 'కొత్త పికప్ తర్వాత';

  @override
  String get orderCardDeliveryEstimateMissed => 'డెలివరీ అనుకున్న సమయం దాటింది';

  @override
  String get orderCardBookAgain => 'మళ్ళీ బుక్ చేయండి';

  @override
  String get orderCardPaid => 'చెల్లించారు';

  @override
  String orderCardDue(String amount) {
    return '$amount బాకీ';
  }

  @override
  String get orderCardPayAtDelivery => 'డెలివరీ తర్వాత చెల్లించండి';

  @override
  String get orderTimelineProgressComplete => 'ఆర్డర్ పురోగతి, పూర్తయింది';

  @override
  String orderTimelineProgressStep(int step, int total, String title) {
    return 'ఆర్డర్ పురోగతి, $totalలో $stepవ దశ: $title';
  }

  @override
  String orderTimelineEstimated(String when) {
    return 'అంచనా · $when';
  }

  @override
  String otpInputLabel(int count) {
    return 'వెరిఫికేషన్ కోడ్, $count అంకెలు';
  }

  @override
  String get policyLinksAgree =>
      'కొనసాగితే, మీరు మా ఈ నిబంధనలకు ఒప్పుకున్నట్టే';

  @override
  String get policyLinksTerms => 'సర్వీస్ నిబంధనలు';

  @override
  String get policyLinksPrivacy => 'ప్రైవసీ పాలసీ';

  @override
  String reviewRowChange(String thing) {
    return '$thing మార్చండి';
  }

  @override
  String slotPickerTodayDate(String date) {
    return 'ఈరోజు, $date';
  }

  @override
  String get slotPickerClosed => 'మూసేశాం';

  @override
  String get surfacesLogoTagline =>
      'IronDost. ఉతికి, ఇస్త్రీ చేసి, ఇంటికి తెస్తాం.';

  @override
  String idButtonLoading(String label) {
    return '$label, లోడ్ అవుతోంది';
  }

  @override
  String get issuesLateDelivery => 'డెలివరీ ఆలస్యం';

  @override
  String get issuesMissedPickup => 'పికప్ మిస్ అయింది';

  @override
  String get issuesDamaged => 'బట్ట పాడైంది';

  @override
  String get issuesMissing => 'బట్ట కనిపించట్లేదు';

  @override
  String get issuesQuality => 'క్లీనింగ్ లేదా ఇస్త్రీ సరిగా లేదు';

  @override
  String get issuesBilling => 'బిల్లు లేదా పేమెంట్';

  @override
  String get issuesPartner => 'పికప్ లేదా డెలివరీ టీమ్';

  @override
  String get issuesOther => 'ఇంకేదైనా';

  @override
  String get issuesStatusOpen => 'ఓపెన్';

  @override
  String get issuesStatusSeen => 'మా టీమ్ చూసింది';

  @override
  String get issuesStatusResolved => 'పరిష్కారమైంది';

  @override
  String get issuesStatusRejected => 'కారణం చెప్పి మూసేశాం';

  @override
  String get issuesStatusUnknown => 'సపోర్ట్‌తో కనుక్కోండి';

  @override
  String get issueScreensMaybeSent =>
      'మీ గత రిపోర్ట్ పంపి ఉండొచ్చు. కన్ఫర్మ్ చేయడానికి అదే రిపోర్ట్ మళ్ళీ పంపండి, లేదా మీ రిపోర్ట్‌లు చూడండి.';

  @override
  String get issueScreensCouldNotOpenPhotos =>
      'ఫోటోలు ఓపెన్ కాలేదు. ఫోటో లేకుండా కూడా రిపోర్ట్ పంపొచ్చు.';

  @override
  String get issueScreensPhotoTooBig => '8 MB కంటే చిన్న ఫోటో ఎంచుకోండి.';

  @override
  String issueScreensUploadingPercent(int percent) {
    return 'ఫోటో అప్‌లోడ్ అవుతోంది $percent%';
  }

  @override
  String get issueScreensUploading => 'ఫోటో అప్‌లోడ్ అవుతోంది…';

  @override
  String get issueScreensUploadStopped =>
      'ఫోటో అప్‌లోడ్ ఆగిపోయింది. పంపే ముందు మళ్ళీ ప్రయత్నించండి లేదా ఆ ఫోటో తీసేయండి.';

  @override
  String get issueScreensChooseType => 'సమస్య రకం ఎంచుకోండి.';

  @override
  String get issueScreensDescribe => 'సమస్య ఏంటో రాయండి.';

  @override
  String get issueScreensNeedsCorrection =>
      'రిపోర్ట్‌లో ఏదో సరిచేయాలి. మీరు రాసింది అలాగే ఉంది.';

  @override
  String get issueScreensCouldNotConfirm =>
      'ఈ రిపోర్ట్ కన్ఫర్మ్ కాలేదు. మళ్ళీ ప్రయత్నిస్తే అవే వివరాలు పంపుతాం, రెండోసారి రిపోర్ట్ రాదు. మీ రిపోర్ట్‌లు కూడా చూడొచ్చు.';

  @override
  String get issueScreensReportTitle => 'సమస్య చెప్పండి';

  @override
  String get issueScreensOrderLoadTitle => 'ఈ ఆర్డర్ లోడ్ కాలేదు';

  @override
  String get issueScreensOrderLoadBody =>
      'రిపోర్ట్ పంపే ముందు మళ్ళీ ప్రయత్నించండి.';

  @override
  String get issueScreensTellUs => 'ఏం జరిగిందో చెప్పండి';

  @override
  String get issueScreensProblemType => 'సమస్య రకం';

  @override
  String get issueScreensWhatWentWrong => 'ఏం తప్పు జరిగింది?';

  @override
  String get issueScreensWhatHappened => 'ఏం జరిగింది?';

  @override
  String get issueScreensWhatHappenedHelp =>
      'ఏ బట్టో, మేము చెక్ చేయడానికి ఉపయోగపడే వివరాలు రాయండి.';

  @override
  String get issueScreensPhotosLabel => 'ఫోటోలు (ఇష్టమైతే, 5 వరకు)';

  @override
  String get issueScreensSelectedPhoto => 'ఎంచుకున్న బట్ట ఫోటో';

  @override
  String issueScreensUploadedPhoto(int number) {
    return 'అప్‌లోడ్ చేసిన ఫోటో $number';
  }

  @override
  String issueScreensRemoveUploadedPhoto(int number) {
    return 'అప్‌లోడ్ చేసిన ఫోటో $number తీసేయండి';
  }

  @override
  String issueScreensPendingPhoto(String fileName) {
    return 'అప్‌లోడ్ కాని ఫోటో: $fileName';
  }

  @override
  String get issueScreensRemovePendingPhoto => 'అప్‌లోడ్ కాని ఫోటో తీసేయండి';

  @override
  String get issueScreensAddPhotos => 'ఫోటోలు యాడ్ చేయండి';

  @override
  String get issueScreensStopUpload => 'అప్‌లోడ్ ఆపండి';

  @override
  String get issueScreensRetryUpload => 'ఫోటో మళ్ళీ అప్‌లోడ్ చేయండి';

  @override
  String get issueScreensFollowReplies =>
      'జవాబులు, స్టేటస్ \"మీ రిపోర్ట్‌లు\"లో చూడొచ్చు.';

  @override
  String get issueScreensPendingBlocksSend =>
      'పంపడానికి, మిగిలిన ఫోటోలు అప్‌లోడ్ చేయండి లేదా తీసేయండి.';

  @override
  String get issueScreensSendReport => 'రిపోర్ట్ పంపండి';

  @override
  String get issueScreensRetrySameReport => 'అదే రిపోర్ట్ మళ్ళీ పంపండి';

  @override
  String get issueScreensYourReports => 'మీ రిపోర్ట్‌లు';

  @override
  String get issueScreensReportsLoadTitle => 'రిపోర్ట్‌లు లోడ్ కాలేదు';

  @override
  String get issueScreensNoReportsTitle => 'ఇంకా రిపోర్ట్‌లు లేవు';

  @override
  String get issueScreensNoReportsBody =>
      'ఏ ఆర్డర్‌తో అయినా సహాయం కావాలంటే, ఆ ఆర్డర్ ఓపెన్ చేసి \"సమస్య చెప్పండి\" నొక్కండి.';

  @override
  String get issueScreensReport => 'రిపోర్ట్';

  @override
  String get issueScreensPrevious => 'ముందువి';

  @override
  String get issueScreensNext => 'తర్వాతవి';

  @override
  String get issueScreensReplyFailed =>
      'మీ జవాబు పంపలేకపోయాం. మీరు రాసింది అలాగే ఉంది. మళ్ళీ ప్రయత్నించండి.';

  @override
  String get issueScreensReportDetails => 'రిపోర్ట్ వివరాలు';

  @override
  String get issueScreensReportLoadTitle => 'ఈ రిపోర్ట్ లోడ్ కాలేదు';

  @override
  String get issueScreensReportLoadBody =>
      'అది అందుబాటులో లేకపోవచ్చు, లేదా మీ ఇంటర్నెట్ ఆగిపోయి ఉండొచ్చు.';

  @override
  String issueScreensReportId(String id) {
    return 'రిపోర్ట్ $id';
  }

  @override
  String issueScreensFirstResponse(String time) {
    return 'మొదటి జవాబు ఇంతలోపు: $time';
  }

  @override
  String get issueScreensEvidencePhoto => 'బట్ట ఫోటో (ఆధారం)';

  @override
  String get issueScreensPhotoLoadFailed =>
      'ఫోటో లోడ్ కాలేదు. కిందకి లాగి రిఫ్రెష్ చేయండి లేదా తర్వాత ప్రయత్నించండి.';

  @override
  String get issueScreensNoReplies =>
      'ఇంకా జవాబులు రాలేదు. మీ రిపోర్ట్ సేవ్ అయింది.';

  @override
  String get issueScreensTeam => 'IronDost టీమ్';

  @override
  String get issueScreensYou => 'మీరు';

  @override
  String issueScreensResolution(String note) {
    return 'పరిష్కారం: $note';
  }

  @override
  String issueScreensRemedy(String amount) {
    return 'ఒప్పుకున్న పరిహారం: $amount. రీఫండ్ ఏదైనా ఉంటే ఆర్డర్‌లో \"రీఫండ్‌లు\" కింద కనిపిస్తుంది.';
  }

  @override
  String get issueScreensReplyLabel => 'టీమ్‌కి జవాబు రాయండి';

  @override
  String get issueScreensSendReply => 'జవాబు పంపండి';

  @override
  String get issueScreensRefresh => 'రిపోర్ట్ రిఫ్రెష్ చేయండి';

  @override
  String get supportNoPhoneApp => 'ఫోన్ యాప్ ఓపెన్ కాలేదు';

  @override
  String get supportNoEmailApp => 'ఈమెయిల్ యాప్ ఓపెన్ కాలేదు';

  @override
  String get supportNoWhatsapp => 'WhatsApp ఓపెన్ కాలేదు';

  @override
  String get supportCopyHint =>
      'నంబర్/అడ్రస్ కాపీ చేసి వేరే యాప్‌లో వాడండి, లేదా వేరే విధంగా సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get supportCopyContact => 'కాపీ చేయండి';

  @override
  String get supportContactCopied => 'కాపీ అయింది';

  @override
  String get supportEmailSupport => 'సపోర్ట్‌కి ఈమెయిల్ చేయండి';

  @override
  String get supportCallSupport => 'సపోర్ట్‌కి కాల్ చేయండి';

  @override
  String get notificationChannelsOrderUpdates => 'ఆర్డర్ అప్‌డేట్‌లు';

  @override
  String get notificationChannelsOrderUpdatesDescription =>
      'మీ ఆర్డర్ల పికప్, ఇస్త్రీ, డెలివరీ, పేమెంట్ అప్‌డేట్‌లు.';

  @override
  String get notificationChannelsOffers => 'ఆఫర్లు';

  @override
  String get notificationChannelsOffersDescription =>
      'IronDost నుంచి డిస్కౌంట్‌లు, ఆఫర్లు.';

  @override
  String get notificationPermissionTitle =>
      'మేము మీ ఇంటికి వచ్చినప్పుడు తెలుసుకోండి';

  @override
  String get notificationPermissionBody =>
      'పికప్, డెలివరీ, ఆర్డర్ అప్‌డేట్‌లు పొందండి. నోటిఫికేషన్లలో ఆఫర్లు కూడా రావొచ్చు. మీ ఫోన్ సెట్టింగ్స్‌లో ఎప్పుడైనా ఆపేయొచ్చు.';

  @override
  String get notificationPermissionTurnOn => 'నోటిఫికేషన్లు ఆన్ చేయండి';

  @override
  String get notificationPermissionNotNow => 'ఇప్పుడు వద్దు';

  @override
  String get notificationPermissionPreviewApp => 'IronDost · ఇప్పుడే';

  @override
  String get notificationPermissionPreviewBody =>
      'మీ బట్టలు తీసుకెళ్లడానికి మా టీమ్ వస్తోంది.';

  @override
  String get appShellHome => 'హోమ్';

  @override
  String get appShellOrders => 'ఆర్డర్లు';

  @override
  String get appShellBasket => 'బాస్కెట్';

  @override
  String get appShellProfile => 'ప్రొఫైల్';

  @override
  String appShellTabWithBadge(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tab, $count ఐటమ్స్',
      one: '$tab, 1 ఐటమ్',
    );
    return '$_temp0';
  }

  @override
  String get appShellView => 'చూడండి';

  @override
  String get offlineBannerMessage =>
      'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. కొన్ని వివరాలు పాతవి కావచ్చు.';

  @override
  String get offlineBannerRetry => 'మళ్ళీ';

  @override
  String get systemScreensGettingReady =>
      'అన్నీ సిద్ధం చేస్తున్నాం. మొదటిసారి ఓపెన్ చేసినప్పుడు ఒక నిమిషం పట్టొచ్చు.';

  @override
  String get systemScreensOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు';

  @override
  String get systemScreensOfflineBody =>
      'మీ Wi-Fi లేదా మొబైల్ డేటా చెక్ చేసి, మళ్ళీ ప్రయత్నించండి.';

  @override
  String get systemScreensDownTitle => 'కాసేపట్లో తిరిగి వస్తాం';

  @override
  String get systemScreensDownBody =>
      'IronDost ఇప్పుడు స్పందించట్లేదు. మీ ఆర్డర్ స్టేటస్ చూడలేకపోతున్నాం. కొన్ని నిమిషాల తర్వాత మళ్ళీ ప్రయత్నించండి.';

  @override
  String systemScreensCall(String phone) {
    return '$phoneకి కాల్ చేయండి';
  }

  @override
  String get systemScreensUpdateLinkFailed =>
      'అప్‌డేట్ లింక్ ఓపెన్ కాలేదు. అప్‌డేట్ కోసం సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String get systemScreensUpdateTitle => 'కొనసాగడానికి అప్‌డేట్ చేయండి';

  @override
  String get systemScreensUpdateBody =>
      'IronDost ఈ వెర్షన్ ఇక పని చేయదు. కొనసాగడానికి కొత్త వెర్షన్ ఇన్‌స్టాల్ చేయండి.';

  @override
  String get systemScreensUpdateLinkUnavailable =>
      'అప్‌డేట్ లింక్ అందుబాటులో లేదు. సహాయం కోసం సపోర్ట్‌ని సంప్రదించండి.';

  @override
  String systemScreensVersions(String installed, String latest) {
    return 'మీ దగ్గర $installed · కొత్తది $latest';
  }

  @override
  String get systemScreensUpdateNow => 'ఇప్పుడే అప్‌డేట్ చేయండి';

  @override
  String get systemScreensContactSupport => 'సపోర్ట్‌ని సంప్రదించండి';

  @override
  String get systemScreensPausedTitle => 'మీ అకౌంట్ నిలిపివేయబడింది';

  @override
  String get systemScreensPausedBody =>
      'ఇప్పుడు పికప్‌లు బుక్ చేయలేరు. మాకు కాల్ లేదా ఈమెయిల్ చేయండి, మేము సరిచేస్తాం.';

  @override
  String get systemScreensEmailSupport => 'సపోర్ట్‌కి ఈమెయిల్ చేయండి';

  @override
  String get systemScreensLogOut => 'లాగ్ అవుట్';

  @override
  String get homeScreenWashFold => 'ఉతికి మడత';

  @override
  String get homeScreenDryCleaning => 'డ్రై క్లీనింగ్';

  @override
  String get homeScreenWashIron => 'ఉతికి ఇస్త్రీ';

  @override
  String get homeScreenHomeBulky => 'దుప్పట్లు, కర్టెన్లు';

  @override
  String get homeScreenQuiltsSofa => 'రజాయిలు, సోఫా కవర్లు, బొమ్మలు';

  @override
  String get homeScreenShirtsKurtas => 'షర్ట్‌లు, ప్యాంట్లు, కుర్తాలు';

  @override
  String get homeScreenEverydayClothes => 'రోజువారీ బట్టలు, టవల్స్';

  @override
  String get homeScreenShirtsSarees => 'షర్ట్‌లు, చీరలు, ప్యాంట్లు';

  @override
  String get homeScreenSareesSuits => 'చీరలు, సూట్లు, షేర్వానీలు';

  @override
  String get homeScreenWashedIroned => 'ఉతికి, ఇస్త్రీ చేసి';

  @override
  String get homeScreenWashedFolded => 'ఉతికి, మడత పెట్టి';

  @override
  String homeScreenFromPrice(String price) {
    return '$price నుంచి';
  }

  @override
  String homeScreenBackInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days రోజుల్లో తిరిగి',
      one: 'రేపు తిరిగి',
    );
    return '$_temp0';
  }

  @override
  String scheduleExpressTitle(int percent) {
    return 'ఎక్స్‌ప్రెస్ · రేపే తిరిగి · +$percent%';
  }

  @override
  String scheduleExpressBody(int hours, int percent, String minFee) {
    return 'పికప్ తర్వాత $hours గంటల నుండి డెలివరీ. ఎక్స్‌ప్రెస్ ఛార్జ్ మీ బట్టల ధరలో $percent%, కనీసం $minFee.';
  }

  @override
  String get quoteBillExpressCharge => 'ఎక్స్‌ప్రెస్ ఛార్జ్';

  @override
  String get orderBillExpressCharge => 'ఎక్స్‌ప్రెస్ ఛార్జ్';

  @override
  String get priceApprovalExpressCharge => 'ఎక్స్‌ప్రెస్ ఛార్జ్';

  @override
  String get orderExpressBadge => 'ఎక్స్‌ప్రెస్';

  @override
  String get orderExpressBadgeSemantics =>
      'ఎక్స్‌ప్రెస్ ఆర్డర్, మరుసటి రోజు తిరిగి వస్తుంది';

  @override
  String get deliveryCodeTitle => 'డెలివరీ కోడ్';

  @override
  String get deliveryCodeHint => 'తలుపు దగ్గర మా టీమ్‌కు ఈ కోడ్ చెప్పండి.';

  @override
  String deliveryCodeSemantics(String digits) {
    return 'డెలివరీ కోడ్ $digits. తలుపు దగ్గర మా టీమ్‌కు ఈ కోడ్ చెప్పండి.';
  }

  @override
  String deliveryCodeCompact(String code) {
    return 'డెలివరీ కోడ్ $code · తలుపు దగ్గర చెప్పండి';
  }

  @override
  String deliveryPhotoHeadline(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'డెలివరీ ఫోటోలు',
      one: 'డెలివరీ ఫోటో',
    );
    return '$_temp0 · $time';
  }

  @override
  String get deliveryPhotoHint =>
      'మీ బట్టలు అప్పగించినప్పుడు మా టీమ్ తీసిన ఫోటో.';

  @override
  String deliveryPhotoLabel(int index, int total) {
    return '$totalలో $indexవ డెలివరీ ఫోటో';
  }

  @override
  String get updatePromptTitle => 'కొత్త వెర్షన్ సిద్ధంగా ఉంది';

  @override
  String get updatePromptBody =>
      'కొత్త ఫీచర్లు, మెరుగుదలల కోసం IronDost అప్‌డేట్ చేయండి.';

  @override
  String get updatePromptAction => 'అప్‌డేట్ చేయండి';

  @override
  String get updatePromptDismiss => 'అప్‌డేట్ సూచన మూసివేయండి';

  @override
  String get accountUpdateAvailable => 'అప్‌డేట్ అందుబాటులో ఉంది';

  @override
  String get basketScreenWhen => 'పికప్ మరియు డెలివరీ';

  @override
  String get basketScreenContinueCheckout => 'చెక్అవుట్‌కి కొనసాగండి';

  @override
  String get checkoutScreenAddAddressHint =>
      'కొనసాగడానికి మీ పికప్ అడ్రస్ యాడ్ చేయండి';

  @override
  String get basketScreenPickTimeHint => 'కొనసాగడానికి పికప్ సమయం ఎంచుకోండి';

  @override
  String bookingStepOf(int step, int total) {
    return 'దశ $step / $total';
  }

  @override
  String duesBannerOne(String amount, String orderNumber) {
    return '$orderNumber ఆర్డర్‌కి $amount చెల్లించాల్సి ఉంది';
  }

  @override
  String duesBannerMany(String amount, int count) {
    return '$count ఆర్డర్లకు కలిపి $amount చెల్లించాల్సి ఉంది';
  }

  @override
  String get duesBannerBody =>
      'కొత్త పికప్ బుక్ చేయడానికి ముందు దయచేసి చెల్లించండి.';

  @override
  String get duesBannerPayNow => 'ఇప్పుడు చెల్లించండి';

  @override
  String get duesBlockTitle => 'చెల్లింపు పెండింగ్‌లో ఉంది';

  @override
  String duesBlockBody(String amount, String orderNumber) {
    return 'కొత్త పికప్ బుక్ చేయడానికి ముందు దయచేసి $orderNumber ఆర్డర్‌కి $amount చెల్లించండి';
  }

  @override
  String get paymentReceiptScreenUpi => 'UPI';

  @override
  String get orderTextPaidByUpi => 'UPI ద్వారా చెల్లించారు';

  @override
  String get appleSignInUnavailable =>
      'ఈ వెర్షన్‌లో Apple సైన్ ఇన్ ఇంకా లేదు. మీ మొబైల్ నంబర్‌తో సైన్ ఇన్ చేయండి.';

  @override
  String get appleSignInFailed =>
      'Appleతో సైన్ ఇన్ కాలేదు. మళ్ళీ ప్రయత్నించండి, లేదా మీ మొబైల్ నంబర్ వాడండి.';

  @override
  String get appleSignInContinue => 'Appleతో సైన్ ఇన్ చేయండి';

  @override
  String cartBarFreePickupShortfall(String amount) {
    return 'ఇంకా $amount తో ట్రావెల్ ఫ్రీ';
  }

  @override
  String get homeScreenBasketWaiting => 'మీ బాస్కెట్ సిద్ధంగా ఉంది';

  @override
  String get homeScreenBookSameAgain => 'అదే మళ్ళీ బుక్ చేయండి';

  @override
  String get homeScreenBookAgainAction => 'బుక్';

  @override
  String get ratingCardPickTags => 'వర్తించేవి ఎంచుకోండి';

  @override
  String get ratingTagOnTime => 'సమయానికి';

  @override
  String get ratingTagWellPressed => 'బాగా ఇస్త్రీ';

  @override
  String get ratingTagClean => 'శుభ్రంగా';

  @override
  String get ratingTagFriendly => 'మర్యాదగా';

  @override
  String get ratingTagLate => 'ఆలస్యం';

  @override
  String get ratingTagStainLeft => 'మరక పోలేదు';

  @override
  String get ratingTagWrongCount => 'లెక్క తప్పు';

  @override
  String get ratingTagDamaged => 'పాడైంది';

  @override
  String get ratingTagCreased => 'ఇంకా ముడతలు';

  @override
  String get ratingCardWhatsApp => 'వాట్సాప్‌లో చెప్పండి';
}
