import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/core/slots.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/checkout/checkout.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/payment/payment.dart';
import 'package:irondost_customer/features/payment/payment_repository.dart';
import 'package:irondost_customer/features/payment/payment_receipt_screen.dart';
import 'package:irondost_customer/features/payment/payment_screen.dart';
import 'package:irondost_customer/features/payment/pending_payment.dart';
import 'package:irondost_customer/features/payment/razorpay_checkout.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  const paid = CheckoutPaid(paymentId: 'pay_1', orderId: 'order_o-1', signature: 'sig');
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<(GoRouter, FakeOrderRepository, FakePaymentRepository, FakeRazorpayCheckout)> pump(
    WidgetTester tester, {
    List<CheckoutResult> results = const [],
    Completer<void>? hold,
    OrderDto? order,
  }) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final placed = order ?? testOrder(method: PaymentMethod.online, pickupDate: istTodayForTest());
    final orders = FakeOrderRepository()..orders[placed.id] = placed;
    final payments = FakePaymentRepository(orders);
    final razorpay = FakeRazorpayCheckout(results)..hold = hold;
    final router = testRouter(
      {
        Routes.orderPay: () => const _Pay(),
        Routes.orderConfirmed: () => const Text('CONFIRMED PAGE'),
        Routes.home: () => const Text('HOME PAGE'),
        Routes.orders: () => const Text('ORDERS PAGE'),
        Routes.basket: () => const Text('BASKET PAGE'),
      },
      initial: Routes.pay(placed.id),
      initialExtra: placed,
    );
    await tester.pumpWidget(
      themedRouter(
        router,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionProvider.overrideWith(SignedInSession.new),
          orderRepositoryProvider.overrideWithValue(orders),
          paymentRepositoryProvider.overrideWithValue(payments),
          razorpayCheckoutProvider.overrideWithValue(razorpay),
          paymentPollingProvider.overrideWithValue(instantPolling),
        ],
      ),
    );
    // While the window is held open the spinner never stops, so settling would wait forever.
    if (hold != null) {
      await tester.pump();
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
    return (router, orders, payments, razorpay);
  }

  testWidgets('while the Razorpay window is open it says so, and shows the order and amount', (tester) async {
    final hold = Completer<void>();
    final (_, _, _, razorpay) = await pump(tester, results: [paid], hold: hold);

    expect(razorpay.opened, hasLength(1));
    expect(find.text('Complete your payment'), findsOneWidget);
    expect(find.text('ID001046'), findsOneWidget);
    expect(find.text('₹248'), findsOneWidget);
    expect(find.text('Secure payment by Razorpay'), findsOneWidget);

    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
  });

  testWidgets('a verified payment ends on the confirmation', (tester) async {
    final (router, _, payments, _) = await pump(tester, results: [paid]);
    expect(payments.verified, hasLength(1));
    expect(router.state.matchedLocation, Routes.confirmed('o-1'));
  });

  testWidgets('cancelling shows the order is still booked, with Try again and cash instead', (tester) async {
    await pump(tester, results: [const CheckoutCancelled()]);

    expect(find.text('Payment cancelled'), findsOneWidget);
    expect(find.textContaining('If money was debited, contact support'), findsOneWidget);
    expect(find.textContaining(keepWindowTogether('Your pickup is still booked for today, 4 – 8 PM. Order ID001046.')), findsOneWidget);
    expect(find.text('Try again · ₹248'), findsOneWidget);
    expect(find.text('Pay after delivery (cash or UPI) instead'), findsOneWidget);
  });

  group('an order placed only once it is paid (holdUntilPaid)', () {
    OrderDto waiting() => testOrder(method: PaymentMethod.online, pickupDate: istTodayForTest(), awaitingPayment: true);

    testWidgets('cancelling says it is not placed, never that the pickup is booked, and offers the basket', (tester) async {
      await pump(tester, results: [const CheckoutCancelled()], order: waiting());

      expect(find.text('Payment not completed'), findsOneWidget);
      expect(find.textContaining("Your order isn't placed yet"), findsOneWidget);
      expect(find.textContaining('still booked'), findsNothing);
      expect(find.text('Try again · ₹248'), findsOneWidget);
      expect(find.text('Pay after delivery (cash or UPI) instead'), findsOneWidget);
      expect(find.text('Back to basket'), findsOneWidget);
      expect(find.text('Back to home'), findsNothing);
    });

    testWidgets('Back to basket drops the unplaced order and opens the basket', (tester) async {
      final (router, orders, _, _) = await pump(tester, results: [const CheckoutCancelled()], order: waiting());
      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      container.read(awaitingBookingProvider).save('o-1');

      await tester.tap(find.text('Back to basket'));
      await tester.pumpAndSettle();

      expect(orders.abandoned, ['o-1']);
      expect(router.state.matchedLocation, Routes.basket);
      expect(container.read(awaitingBookingProvider).orderId, isNull);
    });

    testWidgets('the system Back does the same as Back to basket', (tester) async {
      final (router, orders, _, _) = await pump(tester, results: [const CheckoutCancelled()], order: waiting());
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(orders.abandoned, ['o-1']);
      expect(router.state.matchedLocation, Routes.basket);
    });

    testWidgets('offline while going back still opens the basket (the server drops it later)', (tester) async {
      final (router, orders, _, _) = await pump(tester, results: [const CheckoutCancelled()], order: waiting());
      orders.abandonFailure = const ApiFailure(ApiFailureKind.offline);
      await tester.tap(find.text('Back to basket'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.basket);
    });

    testWidgets('a good payment confirms the order and only then empties the basket it came from', (tester) async {
      SharedPreferences.setMockInitialValues({'basket.v1': '{"lines":{"shirt":2},"promoCode":null}', 'awaiting_booking_v1': 'o-1'});
      prefs = await SharedPreferences.getInstance();
      final (router, _, _, _) = await pump(tester, results: [paid], order: waiting());
      final container = ProviderScope.containerOf(tester.element(find.byType(Text).first));
      expect(router.state.matchedLocation, Routes.confirmed('o-1'));
      expect(container.read(basketProvider).isEmpty, isTrue);
      expect(container.read(awaitingBookingProvider).orderId, isNull);
    });
  });

  testWidgets('Try again opens the payment again and a good payment finishes it', (tester) async {
    final (_, _, payments, razorpay) = await pump(tester, results: [const CheckoutFailed(code: 100, message: 'declined'), paid]);
    expect(find.text("Payment didn't go through"), findsOneWidget);

    await tester.tap(find.text('Try again · ₹248'));
    await tester.pumpAndSettle();

    expect(razorpay.opened, hasLength(2));
    expect(payments.verified, hasLength(1));
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
  });

  testWidgets('Pay after delivery (cash or UPI) instead switches the order and confirms it', (tester) async {
    final (_, orders, _, _) = await pump(tester, results: [const CheckoutCancelled()]);

    await tester.tap(find.text('Pay after delivery (cash or UPI) instead'));
    await tester.pumpAndSettle();

    expect(orders.switchedToCash, ['o-1']);
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
  });

  testWidgets('if cash cannot be set up it says so and stays', (tester) async {
    final (_, orders, _, _) = await pump(tester, results: [const CheckoutCancelled()]);
    orders.payOnDeliveryFailure = const ApiFailure(ApiFailureKind.offline);

    await tester.tap(find.text('Pay after delivery (cash or UPI) instead'));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't switch to pay after delivery"), findsOneWidget);
    expect(find.text('Payment cancelled'), findsOneWidget);
  });

  testWidgets('with online payment switched off there is no Try again, only cash', (tester) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final order = testOrder(method: PaymentMethod.online);
    final orders = FakeOrderRepository()..orders[order.id] = order;
    final payments = FakePaymentRepository(orders)..startFailures.add(const ApiFailure(ApiFailureKind.server, statusCode: 503, code: 'PAYMENTS_UNAVAILABLE'));
    final router = testRouter({Routes.orderPay: () => const _Pay(), Routes.home: () => const Text('HOME PAGE')}, initial: Routes.pay(order.id), initialExtra: order);
    await tester.pumpWidget(
      themedRouter(router, overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(SignedInSession.new),
        orderRepositoryProvider.overrideWithValue(orders),
        paymentRepositoryProvider.overrideWithValue(payments),
        razorpayCheckoutProvider.overrideWithValue(FakeRazorpayCheckout()),
        paymentPollingProvider.overrideWithValue(instantPolling),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text("Online payment isn't available"), findsOneWidget);
    expect(find.textContaining('Try again'), findsNothing);
    expect(find.text('Pay after delivery (cash or UPI) instead'), findsOneWidget);
  });

  testWidgets('unconfirmed: the screen explains nobody needs to pay twice', (tester) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final order = testOrder(method: PaymentMethod.online);
    final orders = FakeOrderRepository()..orders[order.id] = order;
    final payments = FakePaymentRepository(orders)..verifyFailure = const ApiFailure(ApiFailureKind.offline);
    final router = testRouter({Routes.orderPay: () => const _Pay(), Routes.orderConfirmed: () => const Text('CONFIRMED PAGE'), Routes.orders: () => const Text('ORDERS PAGE')}, initial: Routes.pay(order.id), initialExtra: order);
    await tester.pumpWidget(
      themedRouter(router, overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(SignedInSession.new),
        orderRepositoryProvider.overrideWithValue(orders),
        paymentRepositoryProvider.overrideWithValue(payments),
        razorpayCheckoutProvider.overrideWithValue(FakeRazorpayCheckout([paid])),
        paymentPollingProvider.overrideWithValue(instantPolling),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text("We're still confirming"), findsOneWidget);
    expect(find.textContaining('Don’t pay again while we check'), findsOneWidget);

    payments.markPaid(order.id);
    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
  });

  Future<(GoRouter, FakeOrderRepository)> pumpUnconfirmed(WidgetTester tester, OrderDto order) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final orders = FakeOrderRepository()..orders[order.id] = order;
    final payments = FakePaymentRepository(orders)..verifyFailure = const ApiFailure(ApiFailureKind.offline);
    final router = testRouter(
      {
        Routes.orderPay: () => const _Pay(),
        Routes.orderConfirmed: () => const Text('CONFIRMED PAGE'),
        Routes.orders: () => const Text('ORDERS PAGE'),
        Routes.home: () => const Text('HOME PAGE'),
      },
      initial: Routes.pay(order.id),
      initialExtra: order,
    );
    await tester.pumpWidget(
      themedRouter(router, overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(SignedInSession.new),
        orderRepositoryProvider.overrideWithValue(orders),
        paymentRepositoryProvider.overrideWithValue(payments),
        razorpayCheckoutProvider.overrideWithValue(FakeRazorpayCheckout([paid])),
        paymentPollingProvider.overrideWithValue(instantPolling),
      ]),
    );
    await tester.pumpAndSettle();
    return (router, orders);
  }

  testWidgets('unconfirmed with nothing paid offers cash instead, and it confirms the order', (tester) async {
    final (_, orders) = await pumpUnconfirmed(tester, testOrder(method: PaymentMethod.online));
    expect(find.text("We're still confirming"), findsOneWidget);

    await tester.tap(find.text('Pay after delivery (cash or UPI) instead'));
    await tester.pumpAndSettle();
    expect(orders.switchedToCash, ['o-1']);
    expect(find.text('CONFIRMED PAGE'), findsOneWidget);
  });

  testWidgets('unconfirmed with money already on the order does not offer cash', (tester) async {
    await pumpUnconfirmed(tester, testOrder(method: PaymentMethod.online, paidPaise: 10000));
    expect(find.text("We're still confirming"), findsOneWidget);
    expect(find.text('Pay after delivery (cash or UPI) instead'), findsNothing);
    expect(find.text('Go to my orders'), findsOneWidget);
  });

  testWidgets('Back is allowed once it is unconfirmed', (tester) async {
    final (router, _) = await pumpUnconfirmed(tester, testOrder(method: PaymentMethod.online));
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(router.state.matchedLocation, Routes.home);
  });

  testWidgets('a cancelled order has nothing to pay', (tester) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final order = testOrder(method: PaymentMethod.online);
    final orders = FakeOrderRepository()..orders[order.id] = order;
    final payments = FakePaymentRepository(orders)..startFailures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'ORDER_CANCELLED'));
    final router = testRouter({Routes.orderPay: () => const _Pay(), Routes.home: () => const Text('HOME PAGE')}, initial: Routes.pay(order.id), initialExtra: order);
    await tester.pumpWidget(
      themedRouter(router, overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(SignedInSession.new),
        orderRepositoryProvider.overrideWithValue(orders),
        paymentRepositoryProvider.overrideWithValue(payments),
        razorpayCheckoutProvider.overrideWithValue(FakeRazorpayCheckout()),
        paymentPollingProvider.overrideWithValue(instantPolling),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('This order was cancelled'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);
    expect(find.textContaining('Try again'), findsNothing);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.text('HOME PAGE'), findsOneWidget);
  });

  group('paying what was due on an existing order', () {
    Future<(GoRouter, FakeOrderRepository, FakePaymentRepository)> pumpDue(WidgetTester tester, List<CheckoutResult> results) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final order = testOrder(status: OrderStatus.processing, method: PaymentMethod.cod, totalPaise: 18000);
      final orders = FakeOrderRepository()..orders[order.id] = order;
      final payments = FakePaymentRepository(orders);
      final router = testRouter(
        {
          '/base': () => const Scaffold(body: Text('ORDER PAGE')),
          Routes.orderPay: () => const _DuePay(),
          Routes.orderPaid: () => const _Receipt(),
          Routes.home: () => const Text('HOME PAGE'),
        },
        initial: '/base',
      );
      await tester.pumpWidget(
        themedRouter(router, overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionProvider.overrideWith(SignedInSession.new),
          orderRepositoryProvider.overrideWithValue(orders),
          paymentRepositoryProvider.overrideWithValue(payments),
          razorpayCheckoutProvider.overrideWithValue(FakeRazorpayCheckout(results)),
          paymentPollingProvider.overrideWithValue(instantPolling),
        ]),
      );
      await tester.pumpAndSettle();
      unawaited(router.push(Routes.pay(order.id, due: true), extra: order));
      await tester.pumpAndSettle();
      return (router, orders, payments);
    }

    testWidgets('a verified payment ends on a receipt, and Back to order returns to the order', (tester) async {
      final (router, _, payments) = await pumpDue(tester, [paid]);

      expect(payments.verified, hasLength(1));
      expect(router.state.matchedLocation, Routes.paid('o-1'));
      expect(find.text('₹180 paid'), findsOneWidget);
      expect(find.textContaining('Order ID001046 is fully paid. Nothing to pay at the door.'), findsOneWidget);

      await tester.tap(find.text('Back to order'));
      await tester.pumpAndSettle();
      expect(find.text('ORDER PAGE'), findsOneWidget);
    });

    testWidgets('a failed payment offers the order, not Home, as the way out', (tester) async {
      await pumpDue(tester, [const CheckoutCancelled()]);

      expect(find.text('Payment cancelled'), findsOneWidget);
      expect(find.textContaining('still booked'), findsNothing, reason: 'the order was not just booked');
      expect(find.text('Back to home'), findsNothing);

      await tester.tap(find.text('Back to order'));
      await tester.pumpAndSettle();
      expect(find.text('ORDER PAGE'), findsOneWidget);
    });

    testWidgets('cash instead goes back to the order with a note', (tester) async {
      final (_, orders, _) = await pumpDue(tester, [const CheckoutCancelled()]);
      await tester.tap(find.text('Pay after delivery (cash or UPI) instead'));
      await tester.pumpAndSettle();

      expect(orders.switchedToCash, ['o-1']);
      expect(find.text('ORDER PAGE'), findsOneWidget);
      expect(find.textContaining("You'll pay after delivery, in cash or by UPI"), findsOneWidget);
    });

    testWidgets('saves due with the pending marker, and resuming a paid due order ends on the receipt', (tester) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final order = testOrder(status: OrderStatus.processing, method: PaymentMethod.cod, totalPaise: 18000);
      final orders = FakeOrderRepository()..orders[order.id] = order;
      final payments = FakePaymentRepository(orders);
      final hold = Completer<void>();
      final razorpay = FakeRazorpayCheckout([const CheckoutCancelled()])..hold = hold;
      final router = testRouter(
        {
          '/base': () => const Scaffold(body: Text('ORDER PAGE')),
          Routes.orderPay: () => const _DuePay(),
          Routes.orderPaid: () => const _Receipt(),
          Routes.orderConfirmed: () => const Text('CONFIRMED PAGE'),
          Routes.home: () => const Text('HOME PAGE'),
        },
        initial: '/base',
      );
      await tester.pumpWidget(
        themedRouter(router, overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionProvider.overrideWith(SignedInSession.new),
          orderRepositoryProvider.overrideWithValue(orders),
          paymentRepositoryProvider.overrideWithValue(payments),
          razorpayCheckoutProvider.overrideWithValue(razorpay),
          paymentPollingProvider.overrideWithValue(instantPolling),
        ]),
      );
      await tester.pumpAndSettle();
      await ProviderScope.containerOf(tester.element(find.text('ORDER PAGE'))).read(sessionProvider.future);
      unawaited(router.push(Routes.pay(order.id, due: true), extra: order));
      await tester.pump();
      await tester.pump();
      expect(PendingPaymentStore(prefs).read(customerId: 'u1'), (orderId: order.id, due: true));

      hold.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to order'));
      await tester.pumpAndSettle();

      payments.markPaid(order.id);
      unawaited(router.push(Routes.pay(order.id, due: true, resume: true)));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.paid(order.id));
      expect(find.text('₹180 paid'), findsOneWidget);
      expect(find.text('CONFIRMED PAGE'), findsNothing);
    });
  });
}

String istTodayForTest() => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 10);

/// The payment route the way the app builds it: the order id from the path, the placed order from `extra`.
class _Pay extends StatelessWidget {
  const _Pay();

  @override
  Widget build(BuildContext context) {
    final state = GoRouterState.of(context);
    return PaymentScreen(orderId: state.pathParameters['id']!, initial: state.extra as OrderDto?);
  }
}

class _DuePay extends StatelessWidget {
  const _DuePay();

  @override
  Widget build(BuildContext context) {
    final state = GoRouterState.of(context);
    return PaymentScreen(
      orderId: state.pathParameters['id']!,
      initial: state.extra as OrderDto?,
      due: state.uri.queryParameters['due'] == '1',
      resume: state.uri.queryParameters['resume'] == '1',
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt();

  @override
  Widget build(BuildContext context) {
    final state = GoRouterState.of(context);
    return PaymentReceiptScreen(orderId: state.pathParameters['id']!);
  }
}
