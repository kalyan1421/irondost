import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/widgets/review_row.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/checkout/checkout.dart';
import 'package:irondost_customer/features/checkout/checkout_screen.dart';
import 'package:irondost_customer/features/orders/order_confirmed_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/push/push_source.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';

import '../helpers.dart';

/// A customer who signed in with Google and has not added a verified number yet.
class _GoogleSession extends SessionController {
  @override
  Future<Session> build() async => const SignedIn(Profile(id: 'g1', name: 'Gina', email: 'gina@example.com', isComplete: true));
}

/// A customer who signed in with Apple (no email shared) and has not added a mobile number yet.
class _AppleSession extends SessionController {
  @override
  Future<Session> build() async => const SignedIn(Profile(id: 'a1', name: 'Asha', isComplete: true));
}

/// A Google customer who typed their number at checkout earlier (not verified by an SMS code).
class _TypedNumberSession extends SessionController {
  @override
  Future<Session> build() async => const SignedIn(Profile(id: 'g1', phone: '+919876543210', name: 'Gina', email: 'gina@example.com', isComplete: true));
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump(quoteDebounce + const Duration(milliseconds: 10));
  await tester.pumpAndSettle();
}

void main() {
  const basket = {'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}'};

  Future<(GoRouter, FakeOrderRepository, ProviderContainer)> pump(
    WidgetTester tester, {
    Map<String, Object> saved = basket,
    AddressDto? address,
    List<AddressDto>? addresses,
    FakeOrderRepository? orders,
    FakeScheduleRepository? schedule,
    SessionController Function()? session,
    QuoteRepository? quotes,
  }) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1300 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final fake = orders ?? FakeOrderRepository();
    final router = testRouter(
      {
        Routes.basket: () => Scaffold(body: Center(child: Builder(builder: (context) => TextButton(onPressed: () => context.push(Routes.checkout), child: const Text('BASKET PAGE'))))),
        Routes.checkout: () => const CheckoutScreen(),
        Routes.orderConfirmed: () => const Text('CONFIRMED PAGE'),
        Routes.orderPay: () => const Text('PAY PAGE'),
        Routes.home: () => const Text('HOME PAGE'),
        Routes.book: () => const Text('CATALOGUE PAGE'),
        Routes.addressPin: () => const Text('ADD ADDRESS PAGE'),
        Routes.addPhone: () => Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(onPressed: () => context.pop(true), child: const Text('ADD PHONE PAGE')),
            ),
          ),
        ),
      },
      initial: Routes.basket,
    );
    await tester.pumpWidget(
      themedRouter(
        router,
        overrides: [
          ...await basketOverrides(saved: saved, session: session, quotes: quotes),
          scheduleRepositoryProvider.overrideWithValue(schedule ?? FakeScheduleRepository()),
          orderRepositoryProvider.overrideWithValue(fake),
          addressRepositoryProvider.overrideWithValue(FakeAddressRepository(addresses ?? [address ?? testAddress()])),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    // The schedule screen keeps these alive in the app; here, the checkout does.
    unawaited(router.push(Routes.checkout));
    await tester.pumpAndSettle(); // the page builds, which starts the quote
    await settle(tester); // and its debounce runs out
    return (router, fake, container);
  }

  testWidgets('shows where, when, how to pay and the bill', (tester) async {
    await pump(tester);

    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('Contact number'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    // Where and when come first, chosen right here: the address, then the pickup and delivery pickers.
    expect(find.text('Pickup address'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.textContaining('302, Sai Residency'), findsOneWidget);
    expect(find.text('Pickup and delivery'), findsOneWidget);
    expect(find.text('When should we collect?'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Pickup address')).dy, lessThan(tester.getTopLeft(find.text('Pickup and delivery')).dy));
    expect(find.text('Pay online'), findsOneWidget);
    expect(find.text('Pay after delivery (cash or UPI)'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Items (3)'), findsOneWidget);
    expect(find.text('To pay'), findsOneWidget);
    expect(tester.getTopLeft(find.text('To pay')).dy, lessThan(tester.getTopLeft(find.text('Pay with')).dy), reason: 'the bill sits above the fixed footer');
    expect(find.text('Pay ₹80'), findsOneWidget);
    expect(find.text('Secure payment by Razorpay'), findsOneWidget);
  });

  testWidgets('shows the travel charge as its own line, with the total, but leaves the add-more nudge to the basket', (tester) async {
    final quotes = FakeQuoteRepository()
      ..deliveryFeePaise = 3000
      ..freeTravelFromPaise = 20000;
    await pump(tester, quotes: quotes);

    await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Travel charge'), findsOneWidget);
    expect(find.text('Pickup & delivery'), findsNothing);
    expect(find.text('₹30'), findsOneWidget);
    expect(find.text('Pay ₹110'), findsOneWidget, reason: '₹80 of clothes and the ₹30 charge');
    expect(find.textContaining('and travel is free'), findsNothing);
  });

  testWidgets('says Free for travel when the clothes reach the free amount', (tester) async {
    final quotes = FakeQuoteRepository()
      ..deliveryFeePaise = 3000
      ..freeTravelFromPaise = 8000;
    await pump(tester, quotes: quotes);

    await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Travel charge'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Pay ₹80'), findsOneWidget);
  });

  testWidgets('the way to pay is always on screen beside the button, and steps aside for the keyboard', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pump(tester);

    final viewHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(find.text('Pay with'), findsOneWidget);
    for (final label in ['Pay online', 'Pay after delivery (cash or UPI)']) {
      expect(tester.getRect(find.text(label)).bottom, lessThanOrEqualTo(viewHeight), reason: '$label needs no scrolling');
      expect(tester.getRect(find.text(label)).top, greaterThan(viewHeight / 2), reason: '$label sits with the button at the bottom');
    }
    expect(tester.getTopLeft(find.text('Pay with')).dy, lessThan(tester.getTopLeft(find.text('Pay ₹80')).dy));

    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await tester.pumpAndSettle();
    expect(find.text('Pay with'), findsNothing, reason: 'the footer shrinks to the button while the note keyboard is up');
    expect(find.text('Pay ₹80'), findsOneWidget);
    addTearDown(tester.view.resetViewInsets);
  });

  testWidgets('cash on delivery changes the button and the reassurance line', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();

    expect(find.text('Place order ₹80'), findsOneWidget);
    expect(find.text('You pay when your clothes are delivered, in cash or by UPI'), findsOneWidget);
    expect(find.text('Secure payment by Razorpay'), findsNothing);
  });

  // The care note above it has a field too: these tests are about the pickup note.
  final pickupNoteField = find.descendant(of: find.byKey(const PageStorageKey('pickup-note-input')), matching: find.byType(TextField));

  Future<void> openNote(WidgetTester tester) async {
    final note = find.text('Note for your pickup (optional)');
    await tester.scrollUntilVisible(note.hitTestable(), 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(note.hitTestable());
    await tester.pumpAndSettle();
    await tester.ensureVisible(pickupNoteField);
    await tester.pumpAndSettle();
  }

  group('note for the pickup', () {
    testWidgets('is optional, and says who sees it', (tester) async {
      final (_, orders, _) = await pump(tester);
      await openNote(tester);
      expect(find.text('Note for your pickup (optional)'), findsOneWidget);
      expect(find.text('IronDost sees this with your order.'), findsOneWidget);

      await tester.tap(find.text('Pay ₹80'));
      await settle(tester);

      expect(orders.placed.single.$1.instructions, isNull, reason: 'no note, nothing sent');
    });

    testWidgets('typed text and a quick phrase are sent together, and a phrase is only added once', (tester) async {
      final (_, orders, _) = await pump(tester);

      await openNote(tester);
      await tester.enterText(pickupNoteField, 'Gate code 4321');
      await tester.ensureVisible(find.text('Call before arriving'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Call before arriving'));
      await tester.pump();
      await tester.tap(find.text('Call before arriving'));
      await tester.pump();
      expect(find.text('Gate code 4321. Call before arriving'), findsOneWidget);

      await tester.tap(find.text('Pay ₹80'));
      await settle(tester);

      expect(orders.placed.single.$1.instructions, 'Gate code 4321. Call before arriving');
    });

    testWidgets('quick phrases are full-size touch targets', (tester) async {
      await pump(tester);
      await openNote(tester);
      for (final phrase in ['Call before arriving', 'Leave with security', "Don't ring the bell"]) {
        final target = find.ancestor(of: find.text(phrase), matching: find.byType(InkWell)).first;
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48), reason: phrase);
      }
    });

    testWidgets('stops at the API limit of 500 characters', (tester) async {
      final (_, orders, _) = await pump(tester);

      await openNote(tester);
      await tester.enterText(pickupNoteField, 'a' * 600);
      await tester.pump();
      await tester.tap(find.text('Pay ₹80'));
      await settle(tester);

      expect(orders.placed.single.$1.instructions, hasLength(500));
    });
  });

  testWidgets('placing a cash order goes to the confirmation', (tester) async {
    final (router, orders, container) = await pump(tester);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();

    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);

    expect(orders.placed.single.$1.paymentMethod, PaymentMethod.cod);
    expect(router.state.matchedLocation, Routes.confirmed('o-1'));
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
    expect(container.read(basketProvider).isEmpty, isTrue);
  });

  group('a customer who signed in with Google', () {
    testWidgets('adding contact from the review keeps the basket and does not place an order', (tester) async {
      final (router, orders, container) = await pump(tester, session: _GoogleSession.new);
      expect(find.text('Add a number before booking'), findsOneWidget);
      await tester.tap(find.text('Add number'));
      await settle(tester);
      expect(router.state.matchedLocation, Routes.addPhone);
      expect(orders.placed, isEmpty);
      router.pop();
      await settle(tester);
      expect(router.state.matchedLocation, Routes.checkout);
      expect(container.read(basketProvider).count, 3);
      expect(find.text('Pay ₹80'), findsOneWidget);
    });

    testWidgets('can correct a number they typed earlier from the review', (tester) async {
      final (router, orders, _) = await pump(tester, session: _TypedNumberSession.new);
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(find.text('Add a number before booking'), findsNothing);
      final contactRow = find.ancestor(of: find.text('Contact number'), matching: find.byType(ReviewRow));
      await tester.tap(find.descendant(of: contactRow, matching: find.text('Change')));
      await settle(tester);
      expect(router.state.matchedLocation, Routes.addPhone);
      expect(orders.placed, isEmpty);
    });

    testWidgets('is asked for a number before the order is placed, then the order goes through', (tester) async {
      final (router, orders, _) = await pump(tester, session: _GoogleSession.new);
      await tester.tap(find.text('Pay after delivery (cash or UPI)'));
      await tester.pump();

      await tester.tap(find.text('Place order ₹80'));
      await settle(tester);
      expect(find.text('ADD PHONE PAGE'), findsOneWidget);
      expect(orders.placed, isEmpty, reason: 'nothing is sent to the server until the number is stored');

      await tester.tap(find.text('ADD PHONE PAGE')); // the number was added: the screen pops true
      await settle(tester);
      expect(orders.placed, hasLength(1));
      expect(router.state.matchedLocation, Routes.confirmed('o-1'));
    });

    testWidgets('can back out of adding a number and stays on checkout with the basket kept', (tester) async {
      final (router, orders, container) = await pump(tester, session: _GoogleSession.new);
      await tester.tap(find.text('Pay after delivery (cash or UPI)'));
      await tester.pump();

      await tester.tap(find.text('Place order ₹80'));
      await settle(tester);
      router.pop(); // back, without a result
      await settle(tester);

      expect(orders.placed, isEmpty);
      expect(router.state.matchedLocation, Routes.checkout);
      expect(container.read(basketProvider).isEmpty, isFalse);
    });

    testWidgets('a customer with a number is not asked', (tester) async {
      final (_, orders, _) = await pump(tester);
      await tester.tap(find.text('Pay after delivery (cash or UPI)'));
      await tester.pump();
      await tester.tap(find.text('Place order ₹80'));
      await settle(tester);
      expect(find.text('ADD PHONE PAGE'), findsNothing);
      expect(orders.placed, hasLength(1));
    });

    testWidgets('an Apple customer with no phone is sent to add-phone before placing the first order', (tester) async {
      final (router, orders, _) = await pump(tester, session: _AppleSession.new);
      expect(find.text('Add a number before booking'), findsOneWidget);
      await tester.tap(find.text('Pay after delivery (cash or UPI)'));
      await tester.pump();

      await tester.tap(find.text('Place order ₹80'));
      await settle(tester);
      expect(find.text('ADD PHONE PAGE'), findsOneWidget);
      expect(orders.placed, isEmpty);

      await tester.tap(find.text('ADD PHONE PAGE'));
      await settle(tester);
      expect(orders.placed, hasLength(1));
      expect(router.state.matchedLocation, Routes.confirmed('o-1'));
    });

    testWidgets('the server saying a number is needed opens the same screen', (tester) async {
      final orders = FakeOrderRepository()..failures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 400, code: 'PHONE_REQUIRED'));
      await pump(tester, orders: orders); // the app thought a number was on file
      await tester.tap(find.text('Pay after delivery (cash or UPI)'));
      await tester.pump();

      await tester.tap(find.text('Place order ₹80'));
      await settle(tester);
      expect(find.text('ADD PHONE PAGE'), findsOneWidget);
    });
  });

  testWidgets('placing an online order goes on to the payment', (tester) async {
    final (router, orders, container) = await pump(tester);

    await tester.tap(find.text('Pay ₹80'));
    await settle(tester);

    expect(orders.placed.single.$1.paymentMethod, PaymentMethod.online);
    expect(orders.placed.single.$1.holdUntilPaid, isTrue, reason: 'placed only once it is paid');
    expect(router.state.matchedLocation, Routes.pay('o-1'));
    expect(find.text('PAY PAGE'), findsOneWidget);
    expect(container.read(basketProvider).isEmpty, isFalse, reason: 'not placed until paid: a cancelled payment finds the basket as it was');
    expect(container.read(awaitingBookingProvider).orderId, 'o-1');
  });

  testWidgets('a cash order is not held: it is placed at once and the basket is spent', (tester) async {
    final (_, orders, container) = await pump(tester);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();
    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);
    expect(orders.placed.single.$1.holdUntilPaid, isNull);
    expect(container.read(basketProvider).isEmpty, isTrue);
  });

  testWidgets('no connection: says nothing was charged, and the same button tries again', (tester) async {
    final orders = FakeOrderRepository()..failures.add(const ApiFailure(ApiFailureKind.offline));
    await pump(tester, orders: orders);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();

    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);
    expect(find.textContaining("You're offline. Nothing was charged"), findsOneWidget);
    expect(find.text('Place order ₹80'), findsOneWidget);

    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
    expect(orders.placed, hasLength(2));
    expect(orders.placed[0].$2, orders.placed[1].$2, reason: 'the retry carries the same idempotency key');
  });

  testWidgets('unpaid dues refuse the order with a dialog: Pay now opens the payment of the oldest order', (tester) async {
    final orders = FakeOrderRepository()
      ..failures.add(const ApiFailure(ApiFailureKind.rejected,
          statusCode: 409, code: 'DUES_OUTSTANDING', details: {'orderId': 'o-7', 'orderNumber': 'ID001042', 'duePaise': 24800}));
    final (router, _, container) = await pump(tester, orders: orders);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();

    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);
    expect(find.text('Payment due'), findsOneWidget);
    expect(find.text('Please pay ₹248 for order ID001042 before booking a new pickup'), findsOneWidget);
    expect(container.read(basketProvider).isEmpty, isFalse, reason: 'basket kept');

    await tester.tap(find.text('Pay now'));
    await settle(tester);
    expect(router.state.uri.toString(), '/order/o-7/pay?due=1');
  });

  testWidgets('a time that closed explains, and "Pick another time" brings the times into view, on checkout', (tester) async {
    final orders = FakeOrderRepository()..failures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 400, code: 'PICKUP_SLOT_CLOSED'));
    final (router, _, container) = await pump(tester, orders: orders);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();

    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);
    expect(find.text('That time just closed'), findsOneWidget);
    expect(find.textContaining("you haven't been charged"), findsOneWidget);

    await tester.tap(find.text('Pick another time'));
    await settle(tester);
    expect(router.state.matchedLocation, Routes.checkout, reason: 'the times are on this screen');
    expect(find.text('When should we collect?'), findsOneWidget);
    expect(container.read(basketProvider).isEmpty, isFalse, reason: 'basket kept');
  });

  testWidgets('a pickup time that filled up explains, keeps the basket, and "Pick another time" brings the times into view, on checkout', (tester) async {
    final orders = FakeOrderRepository()..failures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'SLOT_FULL'));
    final (router, _, container) = await pump(tester, orders: orders);
    await tester.tap(find.text('Pay after delivery (cash or UPI)'));
    await tester.pump();

    await tester.tap(find.text('Place order ₹80'));
    await settle(tester);
    expect(find.text('That pickup time just filled up'), findsOneWidget);
    expect(find.textContaining('Someone else booked the last place'), findsOneWidget);
    expect(find.textContaining("you haven't been charged"), findsOneWidget);
    expect(find.text('That time just closed'), findsNothing);

    await tester.tap(find.text('Pick another time'));
    await settle(tester);
    expect(router.state.matchedLocation, Routes.checkout, reason: 'the times are on this screen');
    expect(find.text('When should we collect?'), findsOneWidget);
    expect(container.read(basketProvider).isEmpty, isFalse, reason: 'basket kept');
  });

  testWidgets('with no pickup time chosen, the button waits, says why, and a tap brings the times into view', (tester) async {
    // Every window today is over: no time is chosen until the customer takes one.
    final today = {for (final s in [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening]) (date: testToday, slot: s)};
    final (router, orders, _) = await pump(tester, schedule: FakeScheduleRepository(closed: today));
    await tester.tap(find.text('Today'));
    await settle(tester);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay ₹80')).onPressed, isNull);
    expect(find.byKey(const Key('checkout-missing-hint')), findsOneWidget);

    await tester.tap(find.text('Pay ₹80'));
    await settle(tester);
    expect(orders.placed, isEmpty);
    expect(router.state.matchedLocation, Routes.checkout);

    await tester.tap(find.text('Pick Sun, 7 – 11 AM'));
    await settle(tester);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay ₹80')).onPressed, isNotNull);
    expect(find.byKey(const Key('checkout-missing-hint')), findsNothing);
  });

  testWidgets('without an address it offers to add one and cannot place', (tester) async {
    final (router, _, _) = await pump(tester, addresses: const []);
    expect(find.text('Add an address'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay ₹80')).onPressed, isNull);
    expect(find.text('Add your pickup address to continue'), findsOneWidget);
    await tester.tap(find.text('Add an address'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, Routes.addressPin);
  });

  testWidgets('without an address, a tap on the waiting button goes to adding one', (tester) async {
    final (router, orders, _) = await pump(tester, addresses: const []);
    await tester.tap(find.text('Pay ₹80'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, Routes.addressPin);
    expect(orders.placed, isEmpty);
  });

  testWidgets('shows "Step 2 of 2" under the title', (tester) async {
    await pump(tester);
    expect(find.text('Step 2 of 2'), findsOneWidget);
  });

  testWidgets('an address we do not serve is flagged and blocks placing', (tester) async {
    await pump(tester, address: testAddress(serviceable: false));

    expect(find.textContaining("We're not in Banjara Hills yet"), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay ₹80')).onPressed, isNull);
  });

  testWidgets('an empty basket does not offer to pay', (tester) async {
    await pump(tester, saved: {});
    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.textContaining('Pay'), findsNothing);
  });

  testWidgets('a quote that needs attention (minimum order) keeps the button off', (tester) async {
    // A code under its minimum: the server says it cannot be placed.
    await pump(tester, saved: {'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":"BIG"}'});
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay ₹80')).onPressed, isNull);
  });

  group('confirmation', () {
    Future<GoRouter> show(WidgetTester tester, OrderDto order, {PushPermission permission = PushPermission.granted}) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 1300 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = FakeOrderRepository()..orders[order.id] = order;
      final router = testRouter(
        {
          '/c': () => OrderConfirmedScreen(orderId: order.id, initial: order),
          Routes.orders: () => const Text('ORDERS PAGE'),
          Routes.orderDetail: () => const Text('DETAIL PAGE'),
          Routes.home: () => const Text('HOME PAGE'),
          Routes.notificationPermission: () => Scaffold(body: Builder(builder: (context) => TextButton(onPressed: () => context.pop(), child: const Text('PERMISSION PAGE')))),
        },
        initial: '/c',
      );
      await tester.pumpWidget(
        themedRouter(router, overrides: [...await basketOverrides(), orderRepositoryProvider.overrideWithValue(repo), pushSourceProvider.overrideWithValue(_PermissionOnly(permission))]),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('a cash order says when our team comes and what to pay at the door', (tester) async {
      await show(tester, testOrder(pickupDate: istTodayForTest(), pickupLabel: '16:00–20:00'));
      expect(find.text('Pickup booked'), findsOneWidget);
      expect(find.textContaining('Our team will come today between 4 and 8 PM.'), findsOneWidget);
      expect(find.text('ID001046'), findsOneWidget);
      expect(find.text('Pay ₹248 after delivery (cash or UPI)'), findsOneWidget);
      expect(find.text('17 items · Home, Banjara Hills'), findsOneWidget);
      expect(find.text('Track order'), findsOneWidget);
    });

    testWidgets('says what happens next, in the same words as tracking', (tester) async {
      await show(tester, testOrder());
      expect(find.text('What happens next'), findsOneWidget);
      expect(find.text('Collected from your door'), findsOneWidget);
      expect(find.text('We collect your clothes in the window you picked.'), findsOneWidget);
      expect(find.text('Ironed at our workshop'), findsOneWidget);
      expect(find.text('Brought back to you'), findsOneWidget);
    });

    testWidgets('a paid order shows the amount paid; a later pickup names the day', (tester) async {
      await show(tester, testOrder(method: PaymentMethod.online, paymentStatus: PaymentStatus.paid, paidPaise: 24800, pickupDate: '2099-01-05', pickupLabel: '07:00–11:00'));
      expect(find.text('Paid ₹248'), findsOneWidget);
      expect(find.textContaining('Our team will come on Mon 5 Jan between 7 and 11 AM.'), findsOneWidget);
    });

    testWidgets('an online order not yet paid says so', (tester) async {
      await show(tester, testOrder(method: PaymentMethod.online));
      expect(find.text('Payment pending'), findsOneWidget);
    });

    testWidgets('the first time, leaving offers notifications first, then carries on', (tester) async {
      await show(tester, testOrder(), permission: PushPermission.notDetermined);
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();
      expect(find.text('PERMISSION PAGE'), findsOneWidget);
      expect(find.text('HOME PAGE'), findsNothing);

      await tester.tap(find.text('PERMISSION PAGE'));
      await tester.pumpAndSettle();
      expect(find.text('HOME PAGE'), findsOneWidget);
    });

    testWidgets('Track order and Back to home navigate', (tester) async {
      await show(tester, testOrder());
      await tester.tap(find.text('Track order'));
      await tester.pumpAndSettle();
      expect(find.text('DETAIL PAGE'), findsOneWidget, reason: 'the order itself, with the Orders tab underneath');
    });
  });
}

/// Today in India, from the same clock the screen uses.
String istTodayForTest() => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 10);

/// Push that only knows its permission, for screens that merely ask whether to offer notifications.
class _PermissionOnly implements PushSource {
  const _PermissionOnly(this.permissionNow);
  final PushPermission permissionNow;

  @override
  Stream<PushMessage> get foreground => const Stream.empty();

  @override
  Stream<PushMessage> get opened => const Stream.empty();

  @override
  Future<PushMessage?> launchedBy() async => null;

  @override
  Future<PushPermission> permission() async => permissionNow;

  @override
  Future<PushPermission> request() async => permissionNow;
}
