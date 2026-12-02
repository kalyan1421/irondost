import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/links.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/payment/payment.dart';
import 'package:irondost_customer/features/payment/payment_repository.dart';
import 'package:irondost_customer/features/payment/pending_payment.dart';
import 'package:irondost_customer/features/payment/razorpay_checkout.dart';
import 'package:irondost_customer/features/push/push_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

class _SignedOutSession extends SessionController {
  @override
  Future<Session> build() async => const SignedOut();

  void signInAs(String id) {
    state = AsyncData(SignedIn(Profile(id: id, phone: '+919876543210', phoneVerified: true, name: 'Priya Sharma', isComplete: true)));
  }
}

class _FakeLaunchPush implements PushSource {
  _FakeLaunchPush({this.launch, this.launchFuture, this.launchError});

  final PushMessage? launch;
  final Future<PushMessage?>? launchFuture;
  final Object? launchError;
  int launchedByCalls = 0;

  @override
  Stream<PushMessage> get foreground => const Stream.empty();

  @override
  Stream<PushMessage> get opened => const Stream.empty();

  @override
  Future<PushMessage?> launchedBy() {
    launchedByCalls++;
    if (launchError != null) return Future<PushMessage?>.error(launchError!);
    return launchFuture ?? Future<PushMessage?>.value(launch);
  }

  @override
  Future<PushPermission> permission() async => PushPermission.notDetermined;

  @override
  Future<PushPermission> request() async => PushPermission.denied;
}

class _InitialPendingLink extends PendingLink {
  _InitialPendingLink(this._initial);

  final String _initial;

  @override
  String? build() => _initial;
}

/// Mirrors how `AppShell.build` consumes `pendingLinkProvider` in an earlier post-frame callback before
/// `ResumePendingPayment`'s post-frame callback runs.
class _LinkShell extends ConsumerWidget {
  const _LinkShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ref.watch(pendingLinkProvider);
    if (link != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || ref.read(pendingLinkProvider) != link) return;
        ref.read(pendingLinkProvider.notifier).done();
        unawaited(context.push(link));
      });
    }
    return ResumePendingPayment(child: child);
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
    PaymentPolling polling = instantPolling,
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
        paymentPollingProvider.overrideWithValue(polling),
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

    test('an answer the app cannot read (not an ApiFailure) ends in a failure the customer can leave', () async {
      await setUp();
      payments.startFailures.add(const FormatException('Unexpected character'));
      await pay().start();
      expect(state().phase, PaymentPhase.failed);
      expect(state().failure, PaymentFailure.other);
      expect(state().busy, isFalse);
      expect(razorpay.opened, isEmpty);
    });

    test('the Razorpay window failing to open (PlatformException) is a failure, and clears the marker', () async {
      await setUp(results: [paid]);
      razorpay.openError = PlatformException(code: 'error', message: 'Activity not found');
      await pay().start();
      expect(state().phase, PaymentPhase.failed);
      expect(state().failure, PaymentFailure.other);
      expect(store().read(customerId: customerId), isNull);
    });

    test('an unreadable verify answer still asks the server instead of hanging', () async {
      await setUp(results: [paid]);
      payments.verifyFailure = TypeError();
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(state().busy, isFalse);
    });

    test('an unreadable order while polling counts as a miss, not a hang', () async {
      await setUp(results: [const CheckoutExternalWallet('paytm')]);
      orders.getFailure = const FormatException('bad json');
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);
    });

    test('an unexpected error switching to cash keeps the failure screen', () async {
      await setUp(results: [const CheckoutCancelled()]);
      await pay().start();
      orders.payOnDeliveryFailure = StateError('boom');
      expect(await pay().payCash(), isFalse);
      expect(state().phase, PaymentPhase.failed);
      expect(state().failure, PaymentFailure.cancelled);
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

  group('the confirming wait is capped, so Back is never blocked for long', () {
    const capped = PaymentPolling(attempts: 8, every: Duration(milliseconds: 5), limit: Duration(milliseconds: 150));

    test('a verify that never answers ends unconfirmed within the limit', () async {
      await setUp(results: [paid], polling: capped);
      payments.verifyHold = Completer<void>();
      final clock = Stopwatch()..start();
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(state().busy, isFalse);
      expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('orders that never answer while polling end unconfirmed within the limit', () async {
      await setUp(results: [const CheckoutExternalWallet('gpay')], polling: capped);
      orders.getHold = Completer<void>();
      final clock = Stopwatch()..start();
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('unconfirmed carries the order as the server last reported it', () async {
      await setUp(results: [const CheckoutExternalWallet('gpay')]);
      await pay().start();
      expect(state().phase, PaymentPhase.unconfirmed);
      expect(state().order?.id, orderId);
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
            pushSourceProvider.overrideWithValue(_FakeLaunchPush()),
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
            pushSourceProvider.overrideWithValue(_FakeLaunchPush()),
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
            pushSourceProvider.overrideWithValue(_FakeLaunchPush()),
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

    testWidgets('ResumePendingPayment skips resume and leaves the marker when launched by a notification tap', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);
      final push = _FakeLaunchPush(
        launch: const PushMessage(title: 'Partner on the way', data: {'type': 'order_status', 'orderId': 'o-2'}),
      );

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
            pushSourceProvider.overrideWithValue(push),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(push.launchedByCalls, 1);
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('RESUMED PAY'), findsNothing);
      expect(router.state.uri.toString(), Routes.home);
      expect(PendingPaymentStore(mockPrefs).read(customerId: customerId), (orderId: orderId, due: false));
    });

    testWidgets('ResumePendingPayment skips resume and leaves the marker when a pending website link exists', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);
      final push = _FakeLaunchPush();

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
            pushSourceProvider.overrideWithValue(push),
            pendingLinkProvider.overrideWith(() => _InitialPendingLink(Routes.offers)),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(push.launchedByCalls, 0);
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('RESUMED PAY'), findsNothing);
      expect(PendingPaymentStore(mockPrefs).read(customerId: customerId), (orderId: orderId, due: false));
    });

    testWidgets('ResumePendingPayment still skips resume when the shell consumes pendingLinkProvider first', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);
      final push = _FakeLaunchPush();

      final shellRouter = testRouter(
        {
          Routes.home: () => const _LinkShell(child: Text('HOME')),
          Routes.offers: () => const Text('OFFERS'),
          Routes.orderPay: () => const Text('RESUMED PAY'),
        },
        initial: Routes.home,
      );
      await tester.pumpWidget(
        themedRouter(
          shellRouter,
          overrides: [
            sharedPreferencesProvider.overrideWithValue(mockPrefs),
            sessionProvider.overrideWith(SignedInSession.new),
            pushSourceProvider.overrideWithValue(push),
            pendingLinkProvider.overrideWith(() => _InitialPendingLink(Routes.offers)),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OFFERS'), findsOneWidget);
      expect(find.text('RESUMED PAY'), findsNothing);
      expect(shellRouter.state.uri.toString(), Routes.offers);
      expect(PendingPaymentStore(mockPrefs).read(customerId: customerId), (orderId: orderId, due: false));
    });

    testWidgets('ResumePendingPayment still resumes after 2 seconds when launchedBy never answers', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);
      final hang = Completer<PushMessage?>();
      final push = _FakeLaunchPush(launchFuture: hang.future);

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
            pushSourceProvider.overrideWithValue(push),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('RESUMED PAY'), findsNothing);

      // The check starts a frame after sign-in is known, so the 2-second wait ends a little after 2 s.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('RESUMED PAY'), findsOneWidget);
      expect(router.state.uri.toString(), '/order/o-1/pay?resume=1');
    });

    testWidgets('ResumePendingPayment catches launchedBy errors as null and still resumes', (tester) async {
      ResumePendingPayment.debugReset();
      addTearDown(ResumePendingPayment.debugReset);
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      PendingPaymentStore(mockPrefs).save(orderId, customerId: customerId);
      final push = _FakeLaunchPush(launchError: StateError('no push'));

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
            pushSourceProvider.overrideWithValue(push),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(push.launchedByCalls, 1);
      expect(find.text('RESUMED PAY'), findsOneWidget);
      expect(router.state.uri.toString(), '/order/o-1/pay?resume=1');
    });
  });
}
