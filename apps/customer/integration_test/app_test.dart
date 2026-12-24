// The customer app on a real simulator or phone, against a local IronDost API with dev sign-in.
//
//   tool/device_tests.sh <device-id> <env-json>
//
// The five flows run in order and build on each other (one new customer per run): sign up, book, cancel,
// switch language, sign out and back in. See "On-device tests" in apps/customer/README.md.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

/// Rate-card items (data from the local API's December rate card, not app copy).
const _shirt = 'Shirt / T-shirt';
const _trousers = 'Trousers / Jeans';

/// The customer this run creates in flow 1 and signs back in as in flow 5.
final _phone = newTestPhone();

/// The order flow 2 places, as its confirmation route (`/order/<id>/confirmed`), for flow 3.
String? _confirmationRoute;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Finder homeAddress() => find.bySemanticsLabel(en.homeScreenAddressSemantics(en.addressFormHome));

  /// Welcome → phone → code. Ends once the code is accepted.
  Future<void> signIn(WidgetTester tester) async {
    await tapWhenShown(tester, find.text(en.welcomeGetStarted), timeout: const Duration(seconds: 30));
    await pumpUntil(tester, find.text(en.phoneScreenTitle), reason: 'the number screen');
    await fillField(tester, en.editProfileMobileNumber, _phone);
    await hideKeyboard(tester);
    await tapWhenShown(tester, find.text(en.phoneScreenSendCode));
    // Dev sign-in: any six digits except 000000. The code screen verifies on the last digit.
    final code = find.byType(TextField);
    await pumpUntil(tester, find.text(en.otpScreenVerify), reason: 'the code screen');
    await tester.enterText(code.first, '123456');
    await tester.pump();
  }

  /// Goes to a bottom tab by its label.
  Future<void> openTab(WidgetTester tester, String label) async {
    await tapWhenShown(tester, find.text(label).last);
    await pumpFor(tester);
  }

  testWidgets('1. sign up: name, Home, then the first address', (tester) async {
    final semantics = tester.ensureSemantics();
    await resetAppData();
    await bootApp(tester);

    await signIn(tester);

    // New customer: the name step.
    await pumpUntil(tester, find.text(en.nameScreenTitle), reason: 'the name step');
    await fillField(tester, en.editProfileFullName, 'Device Test');
    await hideKeyboard(tester);
    await tapWhenShown(tester, find.text(en.commonContinue));

    // Straight to Home, with no address yet. (A phone sign-in brings its number, so the number step is skipped.)
    await tapWhenShown(tester, find.bySemanticsLabel(en.homeScreenAddAddress), timeout: const Duration(seconds: 30));

    // The pin step: the location answers at the hub, the API says it is served, confirm the pin.
    await tapWhenShown(tester, find.text(en.mapPinConfirm), timeout: const Duration(seconds: 30));

    // The details step: the geocoder had no PIN code, so the form asks for it.
    await pumpUntil(tester, find.text(en.addressFormHouseNo), reason: 'the address form');
    await fillField(tester, en.addressFormHouseNo, '4-12');
    await fillField(tester, en.addressFormPincode, '500074');
    await hideKeyboard(tester);
    await tapWhenShown(tester, find.text(en.addressFormSaveAddress));

    // Back on Home, the first address offers notifications; the system prompt behind "Turn on" is native UI.
    await pumpUntil(
      tester,
      find.byWidgetPredicate((w) => w is Text && w.data == en.notificationPermissionNotNow),
      timeout: const Duration(seconds: 30),
      reason: 'the notifications offer after the first address',
    );
    await tapWhenShown(tester, find.text(en.notificationPermissionNotNow));

    await pumpUntil(tester, homeAddress(), timeout: const Duration(seconds: 30), reason: 'Home with the saved address');
    semantics.dispose();
  });

  testWidgets('2. book Dry Cleaning, pay cash on delivery', (tester) async {
    final semantics = tester.ensureSemantics();
    await bootApp(tester);
    await pumpUntil(tester, homeAddress(), timeout: const Duration(seconds: 30), reason: 'Home');

    await tapWhenShown(tester, find.text(en.homeScreenDryCleaning));
    await tapWhenShown(tester, find.bySemanticsLabel(en.itemStepperAddName(_shirt)));
    await tapWhenShown(tester, find.bySemanticsLabel(en.itemStepperAddName(_trousers)));
    await tapWhenShown(tester, find.text(en.cartBarReviewBasket));

    // ₹90 + ₹100 is under the free-travel amount: the quote adds the ₹30 travel charge.
    await pumpUntil(tester, find.text(en.quoteBillTravelCharge), reason: 'the travel charge line');
    expect(find.text('₹30'), findsWidgets); // l10n-ignore: amount
    await tapWhenShown(tester, find.text(en.basketScreenChoosePickupTime));

    // The first open slot is chosen already; if not, take the first open one.
    await pumpUntil(tester, find.text(en.scheduleScreenWhenCollect), reason: 'the pickup times');
    await pumpFor(tester);
    final pickPrefix = en.scheduleScreenPickEarliest('\u0000', '\u0000').split('\u0000').first;
    final earliest = find.byWidgetPredicate((w) => w is Text && (w.data?.startsWith(pickPrefix) ?? false));
    if (find.text(en.scheduleScreenDelivery).evaluate().isEmpty && earliest.evaluate().isNotEmpty) {
      await tapWhenShown(tester, earliest);
    }
    await pumpUntil(tester, find.text(en.scheduleScreenDelivery), reason: 'a pickup time with its delivery');
    await tapWhenShown(tester, find.text(en.commonContinue));

    await tapWhenShown(tester, find.text(en.checkoutScreenCashOnDelivery));
    await tapWhenShown(
      tester,
      find.byWidgetPredicate((w) => w is Text && (w.data?.startsWith(en.checkoutScreenPlaceOrder) ?? false)),
    );

    await pumpUntil(tester, find.text(en.orderConfirmedTitle), timeout: const Duration(seconds: 30), reason: 'Pickup booked');
    expect(find.textContaining(RegExp(r'^ID\d+$')), findsOneWidget, reason: 'the order number');
    _confirmationRoute = GoRouter.of(tester.element(find.text(en.orderConfirmedTitle))).state.uri.toString();
    semantics.dispose();
  });

  testWidgets('3. track and cancel the order', (tester) async {
    final route = _confirmationRoute;
    expect(route, isNotNull, reason: 'flow 2 places the order this flow cancels');
    final semantics = tester.ensureSemantics();
    await bootApp(tester);
    await pumpUntil(tester, homeAddress(), timeout: const Duration(seconds: 30), reason: 'Home');

    // Back to the confirmation flow 2 ended on, as a link to it would open it.
    GoRouter.of(tester.element(find.text(en.appShellHome).last)).go(route!);
    await tapWhenShown(tester, find.text(en.orderConfirmedTrack), timeout: const Duration(seconds: 30));

    // Leaving the first confirmation offers notifications once; the system prompt behind "Turn on" is native UI.
    await pumpUntil(
      tester,
      find.byWidgetPredicate((w) => w is Text && (w.data == en.orderTimelineBooked || w.data == en.notificationPermissionNotNow)),
      timeout: const Duration(seconds: 30),
      reason: 'the order, or the notifications offer before it',
    );
    if (find.text(en.notificationPermissionNotNow).evaluate().isNotEmpty) {
      await tapWhenShown(tester, find.text(en.notificationPermissionNotNow));
    }
    await pumpUntil(tester, find.text(en.orderTimelineBooked), timeout: const Duration(seconds: 30), reason: 'step 1, Booked');
    await tapWhenShown(tester, find.text(en.orderDetailCancelOrder));
    await tapWhenShown(tester, find.text(en.cancelOrderReasonMistake));
    // The sheet's confirm button reads the same as the button that opened it: the sheet's is the last one.
    await pumpFor(tester);
    await tapWhenShown(tester, find.text(en.cancelOrderConfirm).last);

    await pumpUntil(tester, textIgnoringNoBreak(en.orderDetailCancelledByYou), timeout: const Duration(seconds: 30), reason: 'the cancelled state');
    expect(find.text(en.orderDetailCancelOrder), findsNothing);
    semantics.dispose();
  });

  testWidgets('4. Telugu and back to English', (tester) async {
    final semantics = tester.ensureSemantics();
    await bootApp(tester);
    await pumpUntil(tester, homeAddress(), timeout: const Duration(seconds: 30), reason: 'Home');

    await openTab(tester, en.appShellProfile);
    await tapWhenShown(tester, find.text(en.languageTitle));
    await tapWhenShown(tester, find.text(en.languageTelugu));
    await pumpFor(tester);
    await goBack(tester);
    await pumpFor(tester);
    await openTab(tester, te.appShellHome);
    await pumpUntil(tester, find.text(te.homeScreenEverythingForClothes), reason: 'the Telugu Home title');

    await openTab(tester, te.appShellProfile);
    await tapWhenShown(tester, find.text(te.languageTitle));
    await tapWhenShown(tester, find.text(te.languageEnglish));
    await pumpFor(tester);
    await goBack(tester);
    await pumpFor(tester);
    await openTab(tester, en.appShellHome);
    await pumpUntil(tester, find.text(en.homeScreenEverythingForClothes), reason: 'the English Home title');
    semantics.dispose();
  });

  testWidgets('5. sign out and back in: the address is still there', (tester) async {
    final semantics = tester.ensureSemantics();
    await bootApp(tester);
    await pumpUntil(tester, homeAddress(), timeout: const Duration(seconds: 30), reason: 'Home');

    await openTab(tester, en.appShellProfile);
    await scrollToAndTap(tester, find.text(en.accountLogOut));
    await pumpUntil(tester, find.text(en.accountLogOutTitle), reason: 'the log-out question');
    await tapWhenShown(tester, find.text(en.accountLogOut).last);

    await signIn(tester);
    await pumpUntil(tester, homeAddress(), timeout: const Duration(seconds: 30), reason: 'Home with the saved address');
    expect(find.text(en.nameScreenTitle), findsNothing);
    semantics.dispose();
  });
}
