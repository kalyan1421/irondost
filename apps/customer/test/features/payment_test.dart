import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/payment/payment.dart';
import 'package:irondost_customer/features/payment/payment_repository.dart';
import 'package:irondost_customer/features/payment/pending_payment.dart';
import 'package:irondost_customer/features/payment/razorpay_checkout.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

class _SignedOutSession extends SessionController {
  @override
  Future<Session> build() async => const SignedOut();

  void signInAs(String id) {
    state = AsyncData(SignedIn(Profile(id: id, phone: '+919876543210', phoneVerified: true, name: 'Priya Sharma', isComplete: true)));
  }
}

void main() {
  const orderId = 'o-1';
  const customerId = 'u1';
  late SharedPreferences prefs;
  late FakeOrderRepository orders;
  late FakePaymentRepository payments;
  late FakeRazorpayCheckout razorpay;
  late ProviderContainer container;

  Future<void> setUp({
    List<CheckoutResult> results = const [],
    Map<String, Object> saved = const {},
    SessionController Function()? session,
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    prefs = await SharedPreferences.getInstance();
    orders = FakeOrderRepository()..orders[orderId] = testOrder(id: orderId, method: PaymentMethod.online);
    payments = FakePaymentRepository(orders);
    razorpay = FakeRazorpayCheckout(results);
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(session ?? SignedInSession.new),
        orderRepositoryProvider.overrideWithValue(orders),
        paymentRepositoryProvider.overrideWithValue(payments),
        razorpayCheckoutProvider.overrideWithValue(razorpay),
        paymentPollingProvider.overrideWithValue(instantPolling),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
  }

  PaymentController pay() => container.read(paymentProvider(orderId).notifier);
  PaymentState state() => container.read(paymentProvider(orderId));
  PendingPaymentStore store() => container.read(pendingPaymentStoreProvider);

  const paid = CheckoutPaid(paymentId: 'pay_1', orderId: 'order_o-1', signature: 'sig');

  test('opens Razorpay with what the server prepared, then has the server verify what came back', () async {
    await setUp(results: [paid]);
    await pay().start();

    expect(payments.started, [orderId]);
    expect(razorpay.opened.single.razorpayOrderId, 'order_o-1');
    expect(razorpay.opened.single.amountPaise, 24800);
    expect(payments.verified.single, (orderId: 'order_o-1', paymentId: 'pay_1', signature: 'sig'));
    expect(state().phase, PaymentPhase.paid);
    expect(state().order!.paymentStatus, PaymentStatus.paid);
  });

  test('goes through preparing, the Razorpay window and confirming, in that order', () async {
    await setUp(results: [paid]);
    final seen = <PaymentPhase>[];
    container.listen(paymentProvider(orderId), (_, next) => seen.add(next.phase), fireImmediately: true);

    await pay().start();
    expect(seen.toSet().toList(), [PaymentPhase.preparing, PaymentPhase.inCheckout, PaymentPhase.confirming, PaymentPhase.paid]);
  });

  test('a second start while one is running does nothing', () async {
    await setUp(results: [paid]);
    razorpay.hold = Completer<void>();
    final first = pay().start();
    await Future<void>.delayed(Duration.zero);
    await pay().start();
    expect(payments.started, hasLength(1));
    razorpay.hold!.complete();
    await first;
    expect(state().phase, PaymentPhase.paid);
  });

  group('when it does not work', () {
    test('closing the window is a cancellation, not an error', () async {
      await setUp(results: [const CheckoutCancelled()]);
      await pay().start();
      expect(state().phase, PaymentPhase.failed);
      expect(state().failure, PaymentFailure.cancelled);
      expect(payments.verified, isEmpty);
    });

    test('a decline keeps what Razorpay said', () async {
      await setUp(results: [const CheckoutFailed(code: 100, message: 'Payment failed: bank declined')]);
      await pay().start();
      expect(state().failure, PaymentFailure.declined);
      expect(state().message, 'Payment failed: bank declined');
    });

    test('trying again starts a fresh payment', () async {
      await setUp(results: [const CheckoutCancelled(), paid]);
      await pay().start();
      expect(state().phase, PaymentPhase.failed);
      await pay().start();
      expect(payments.started, hasLength(2));
      expect(state().phase, PaymentPhase.paid);
    });

    test('no connection before the window opens', () async {
      await setUp();
      payments.startFailures.add(const ApiFailure(ApiFailureKind.offline));
      await pay().start();
      expect(state().failure, PaymentFailure.offline);
      expect(razorpay.opened, isEmpty);
    });

    test('online payment switched off on the server', () async {
      await setUp();
      payments.startFailures.add(const ApiFailure(ApiFailureKind.server, statusCode: 503, code: 'PAYMENTS_UNAVAILABLE'));
      await pay().start();
      expect(state().failure, PaymentFailure.unavailable);
    });

    test('a cancelled order cannot be paid', () async {
      await setUp();
      payments.startFailures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'ORDER_CANCELLED'));
      await pay().start();
      expect(state().failure, PaymentFailure.orderCancelled);
    });

    test('an order already paid shows as paid instead of opening Razorpay', () async {
      await setUp();
      payments.markPaid(orderId);
      payments.startFailures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'NOTHING_DUE'));
      await pay().start();
      expect(state().phase, PaymentPhase.paid);
      expect(razorpay.opened, isEmpty);
    });

    test('a signature the server rejects is a failure, and is not treated as paid', () async {
      await setUp(results: [paid]);
      payments.verifyFailure = const ApiFailure(ApiFailureKind.rejected, statusCode: 400, code: 'INVALID_SIGNATURE');
      await pay().start();
      expect(state().phase, PaymentPhase.failed);
      expect(state().failure, PaymentFailure.other);
    });
  });

  group('money may have moved but the server has not said so', () {
    test('verify gets no answer: it asks about the order until the webhook has marked it paid', () async {
      await setUp(results: [paid]);
      payments.verifyFailure = const ApiFailure(ApiFailureKind.timeout);
      var asked = 0;
      orders.getHook = () {
        asked++;
        if (asked == 2) payments.markPaid(orderId); // the webhook lands between the tries
      };
      await pay().start();
      expect(asked, 2);
      expect(state().phase, PaymentPhase.paid);
    });

    test('still unpaid after the tries: says it is confirming, and Check again can finish it', () async {
      await setUp(results: [paid]);
      payments.verifyFailure = const ApiFailure(ApiFailureKind.offline);
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);

      payments.markPaid(orderId);
      await pay().checkAgain();
      expect(state().phase, PaymentPhase.paid);
    });

    test('a wallet app finishes elsewhere: the order is polled', () async {
      await setUp(results: [const CheckoutExternalWallet('paytm')]);
      orders.getHook = () => payments.markPaid(orderId);
      await pay().start();
      expect(state().phase, PaymentPhase.paid);
      expect(payments.verified, isEmpty, reason: 'there is nothing to verify on the device');
    });
  });

  group('paying cash at delivery instead', () {
    test('switches the order and ends on the confirmation', () async {
      await setUp(results: [const CheckoutFailed(code: 100)]);
      await pay().start();
      expect(await pay().payCash(), isTrue);
      expect(orders.switchedToCash, [orderId]);
      expect(state().phase, PaymentPhase.cash);
      expect(state().order!.paymentMethod, PaymentMethod.cod);
    });

    test('if the server refuses, the failure screen stays', () async {
      await setUp(results: [const CheckoutCancelled()]);
      await pay().start();
      orders.payOnDeliveryFailure = const ApiFailure(ApiFailureKind.offline);
      expect(await pay().payCash(), isFalse);
      expect(state().phase, PaymentPhase.failed);
      expect(state().failure, PaymentFailure.cancelled);
    });

    test('if it was paid in the meantime, the order shows as paid', () async {
      await setUp(results: [const CheckoutCancelled()]);
      await pay().start();
      payments.markPaid(orderId);
      orders.payOnDeliveryFailure = const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'ALREADY_PAID');
      expect(await pay().payCash(), isFalse);
      expect(state().phase, PaymentPhase.paid);
    });
  });

  group('surviving an OS kill while in a UPI app', () {
    test('saves the marker when checkout opens (including due), and clears it after paid, cancelled, or cash', () async {
      await setUp(results: [paid]);
      razorpay.hold = Completer<void>();
      final running = pay().start();
      await Future<void>.delayed(Duration.zero);
      expect(store().read(customerId: customerId), (orderId: orderId, due: false));

      razorpay.hold!.complete();
      await running;
      expect(state().phase, PaymentPhase.paid);
      expect(store().read(customerId: customerId), isNull);

      await setUp(results: [const CheckoutCancelled()]);
      razorpay.hold = Completer<void>();
      final dueRun = pay().start(due: true);
      await Future<void>.delayed(Duration.zero);
      expect(store().read(customerId: customerId), (orderId: orderId, due: true));

      razorpay.hold!.complete();
      await dueRun;
      expect(state().phase, PaymentPhase.failed);
      expect(store().read(customerId: customerId), isNull);

      await setUp(results: [const CheckoutCancelled()]);
      await pay().start();
      store().save(orderId, customerId: customerId);
      expect(store().read(customerId: customerId), (orderId: orderId, due: false));
      expect(await pay().payCash(), isTrue);
      expect(state().phase, PaymentPhase.cash);
      expect(store().read(customerId: customerId), isNull);
    });

    test('skips saving the marker before checkout when nobody is signed in', () async {
      await setUp(results: [paid], session: _SignedOutSession.new);
      razorpay.hold = Completer<void>();
      final running = pay().start();
      await Future<void>.delayed(Duration.zero);
      expect(prefs.getString('pending_payment_v1'), isNull);

      razorpay.hold!.complete();
      await running;
      expect(state().phase, PaymentPhase.paid);
    });

    test('leaves the marker set while unconfirmed, because the money may still be moving', () async {
      await setUp(results: [paid]);
      payments.verifyFailure = const ApiFailure(ApiFailureKind.offline);
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(store().read(customerId: customerId), (orderId: orderId, due: false));
    });

    test('resume() ends in paid when the server has the payment, and unconfirmed when it does not', () async {
      await setUp();
      store().save(orderId, customerId: customerId);
      payments.markPaid(orderId);
      await pay().resume();
      expect(state().phase, PaymentPhase.paid);
      expect(store().read(customerId: customerId), isNull);

      await setUp();
      store().save(orderId, customerId: customerId);
      await pay().resume();
      expect(orders.getCount, 3);
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(store().read(customerId: customerId), isNull);
    });

    test('clears the marker after resume() ends unconfirmed so later launches do not reopen pay', () async {
      await setUp(results: [paid]);
      payments.verifyFailure = const ApiFailure(ApiFailureKind.offline);
      await pay().start(due: true);
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(store().read(customerId: customerId), (orderId: orderId, due: true));

      final savedRaw = prefs.getString('pending_payment_v1')!;
      await setUp(saved: {'pending_payment_v1': savedRaw});
      expect(store().read(customerId: customerId), (orderId: orderId, due: true));

      await pay().resume();
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(store().read(customerId: customerId), isNull);
      expect(prefs.getString('pending_payment_v1'), isNull);
    });

    test('PendingPaymentStore.read defaults missing due to false, and returns null after 31 minutes, for garbage JSON, and for markers without customerId', () async {
      await setUp();
      final t0 = DateTime.utc(2026, 12, 1, 12);
      store().save(orderId, customerId: customerId, now: t0);
      expect(store().read(customerId: customerId, now: t0.add(const Duration(minutes: 30))), (orderId: orderId, due: false));
      expect(store().read(customerId: customerId, now: t0.add(const Duration(minutes: 31))), isNull);
      expect(prefs.getString('pending_payment_v1'), isNull);

      store().save(orderId, customerId: customerId, due: true, now: t0);
      expect(store().read(customerId: customerId, now: t0), (orderId: orderId, due: true));

      await prefs.setString('pending_payment_v1', '{"orderId":"o-1","customerId":"u1","at":${t0.millisecondsSinceEpoch}}');
      expect(store().read(customerId: customerId, now: t0), (orderId: 'o-1', due: false));

      await prefs.setString('pending_payment_v1', '{not valid json');
      expect(store().read(customerId: customerId), isNull);
      expect(prefs.getString('pending_payment_v1'), isNull);

      await prefs.setString('pending_payment_v1', '{"orderId":"o-1","customerId":"u1","due":"yes","at":${t0.millisecondsSinceEpoch}}');
      expect(store().read(customerId: customerId, now: t0), isNull);
      expect(prefs.getString('pending_payment_v1'), isNull);

      await prefs.setString('pending_payment_v1', '{"orderId":"o-1","at":${t0.millisecondsSinceEpoch}}');
      expect(store().read(customerId: customerId, now: t0), isNull);
      expect(prefs.getString('pending_payment_v1'), isNull);
    });

    test('a marker saved for customer A is not returned for customer B, and is cleared by that read', () async {
      await setUp();
      store().save(orderId, customerId: 'customer-a');
      expect(prefs.getString('pending_payment_v1'), isNotNull);

      expect(store().read(customerId: 'customer-b'), isNull);
      expect(prefs.getString('pending_payment_v1'), isNull);
      expect(store().read(customerId: 'customer-a'), isNull);
    });

    test('Routes.pay builds due and resume query parameters', () {
      expect(Routes.pay('o-1'), '/order/o-1/pay');
      expect(Routes.pay('o-1', due: true), '/order/o-1/pay?due=1');
      expect(Routes.pay('o-1', resume: true), '/order/o-1/pay?resume=1');
      expect(Routes.pay('o-1', due: true, resume: true), '/order/o-1/pay?due=1&resume=1');
    });

    testWidgets('ResumePendingPayment opens the resume route once per app run', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);

      final router = testRouter(
        {
          Routes.home: () => const ResumePendingPayment(child: Text('HOME')),
          Routes.orderPay: () => const Text('RESUMED PAY'),
        },
        initial: Routes.home,
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            sharedPreferencesProvider.overrideWithValue(mockPrefs),
            sessionProvider.overrideWith(SignedInSession.new),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('RESUMED PAY'), findsOneWidget);
      expect(router.state.uri.toString(), '/order/o-1/pay?resume=1');
    });

    testWidgets('ResumePendingPayment keeps due=1 when resuming a due payment', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId, due: true);

      final router = testRouter(
        {
          Routes.home: () => const ResumePendingPayment(child: Text('HOME')),
          Routes.orderPay: () => const Text('RESUMED DUE PAY'),
        },
        initial: Routes.home,
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            sharedPreferencesProvider.overrideWithValue(mockPrefs),
            sessionProvider.overrideWith(SignedInSession.new),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('RESUMED DUE PAY'), findsOneWidget);
      expect(router.state.uri.toString(), '/order/o-1/pay?due=1&resume=1');
    });

    testWidgets('ResumePendingPayment waits while signed out, then checks once someone signs in', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);
      final session = _SignedOutSession();

      final router = testRouter(
        {
          Routes.home: () => const ResumePendingPayment(child: Text('HOME')),
          Routes.orderPay: () => const Text('RESUMED PAY'),
        },
        initial: Routes.home,
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            sharedPreferencesProvider.overrideWithValue(mockPrefs),
            sessionProvider.overrideWith(() => session),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(mockPrefs.getString('pending_payment_v1'), isNotNull);

      session.signInAs(customerId);
      await tester.pumpAndSettle();
      expect(find.text('RESUMED PAY'), findsOneWidget);
      expect(router.state.uri.toString(), '/order/o-1/pay?resume=1');
    });
  });
}
