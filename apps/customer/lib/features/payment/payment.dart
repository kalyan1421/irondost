import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/crash_log.dart';
import '../../data/api_client.dart';
import '../orders/dues.dart';
import '../orders/order_repository.dart';
import '../orders/orders_list.dart';
import 'payment_repository.dart';
import 'pending_payment.dart';
import 'razorpay_checkout.dart';

enum PaymentPhase {
  /// Asking the server for a Razorpay order.
  preparing,

  /// The Razorpay window is open.
  inCheckout,

  /// Razorpay said paid (or the customer went to a wallet app): waiting for the server to agree.
  confirming,

  /// The server has the payment.
  paid,

  /// Not paid. [PaymentState.failure] says why.
  failed,

  /// Razorpay said paid but the server has not confirmed yet. The webhook will settle it.
  unconfirmed,

  /// The customer chose to pay cash at delivery instead.
  cash,
}

enum PaymentFailure {
  /// The customer closed the payment window.
  cancelled,

  /// Declined by the bank or Razorpay.
  declined,

  /// No connection before anything was charged.
  offline,

  /// The server has no Razorpay keys (online payment is switched off).
  unavailable,

  /// The order was cancelled meanwhile.
  orderCancelled,

  /// The signature did not check out, or anything else.
  other,
}

class PaymentState {
  const PaymentState({this.phase = PaymentPhase.preparing, this.failure, this.message, this.order});

  final PaymentPhase phase;
  final PaymentFailure? failure;

  /// Razorpay's own description of a decline, when it gave one.
  final String? message;

  /// The order as the server last reported it (after paying or switching to cash).
  final OrderDto? order;

  bool get busy => phase == PaymentPhase.preparing || phase == PaymentPhase.inCheckout || phase == PaymentPhase.confirming;
}

/// How long to wait for the server to confirm a payment Razorpay says was made.
class PaymentPolling {
  const PaymentPolling({this.attempts = 8, this.every = const Duration(seconds: 3), this.limit = const Duration(seconds: 45)});
  final int attempts;
  final Duration every;

  /// The most the customer waits on the confirming spinner (Back is blocked there), verify and every try together.
  /// After it the screen says "still confirming" with Check again, and the customer can leave.
  final Duration limit;
}

final paymentPollingProvider = Provider<PaymentPolling>((ref) => const PaymentPolling());

/// Paying one order online, start to finish. The screen calls [start]; everything after that is state.
///
/// Kept alive (not auto-disposed) so a payment that finishes while the customer is in a wallet app
/// still has somewhere to report to; [PaymentController.start] begins from scratch each time.
final paymentProvider = NotifierProvider.family<PaymentController, PaymentState, String>(PaymentController.new);

class PaymentController extends Notifier<PaymentState> {
  PaymentController(this.orderId);
  final String orderId;

  PaymentRepository get _payments => ref.read(paymentRepositoryProvider);
  OrderRepository get _orders => ref.read(orderRepositoryProvider);

  @override
  PaymentState build() => const PaymentState();

  /// Opens the payment. Does nothing while one is already under way.
  Future<void> start({bool due = false}) async {
    if (_starting) return;
    _starting = true;
    try {
      await _run(due: due);
    } catch (e) {
      // Whatever went wrong, the screen must not be left on a spinner with Back blocked.
      CrashLog.log('payment start failed: ${e.runtimeType}');
      if (state.busy) state = const PaymentState(phase: PaymentPhase.failed, failure: PaymentFailure.other);
    } finally {
      _starting = false;
    }
  }

  /// Checks with the server after the phone closed the app while the customer was in a UPI or wallet app.
  /// Clears the marker once done so later launches do not keep reopening this screen.
  Future<void> resume() async {
    if (_starting) return;
    _starting = true;
    try {
      await _settle(attempts: 3);
      ref.read(pendingPaymentStoreProvider).clear();
    } catch (e) {
      CrashLog.log('payment resume failed: ${e.runtimeType}');
      if (state.busy) state = const PaymentState(phase: PaymentPhase.unconfirmed);
    } finally {
      _starting = false;
    }
  }

  bool _starting = false;

  void _fail(PaymentFailure failure, {String? message}) {
    ref.read(pendingPaymentStoreProvider).clear();
    state = PaymentState(phase: PaymentPhase.failed, failure: failure, message: message);
  }

  Future<void> _run({required bool due}) async {
    state = const PaymentState();

    final CheckoutParamsDto params;
    try {
      params = await _payments.start(orderId);
    } catch (error) {
      final e = ApiFailure.from(error);
      switch (e.code) {
        case 'NOTHING_DUE':
          // Paid already (an earlier attempt landed): show the order as it is.
          await _settle(attempts: 1);
          return;
        case 'ORDER_CANCELLED':
          _fail(PaymentFailure.orderCancelled);
        case 'PAYMENTS_UNAVAILABLE':
          _fail(PaymentFailure.unavailable);
        default:
          _fail(e.isConnectivity ? PaymentFailure.offline : PaymentFailure.other);
      }
      return;
    }

    state = const PaymentState(phase: PaymentPhase.inCheckout);
    final customerId = signedInCustomerId(ref);
    if (customerId != null) {
      ref.read(pendingPaymentStoreProvider).save(orderId, customerId: customerId, due: due);
    }
    final CheckoutResult result;
    try {
      result = await ref.read(razorpayCheckoutProvider).open(params);
    } catch (e) {
      // The window could not open (a PlatformException, say): nothing was charged.
      CrashLog.log('razorpay open failed: ${e.runtimeType}');
      _fail(PaymentFailure.other);
      return;
    }
    switch (result) {
      case CheckoutPaid():
        await _verify(result);
      case CheckoutCancelled():
        _fail(PaymentFailure.cancelled);
      case CheckoutFailed(:final message):
        _fail(PaymentFailure.declined, message: message);
      case CheckoutExternalWallet():
        // The wallet app finishes the payment; the server hears about it from Razorpay.
        await _settle();
    }
  }

  Future<void> _verify(CheckoutPaid paid) async {
    state = const PaymentState(phase: PaymentPhase.confirming);
    final clock = Stopwatch()..start();
    try {
      await _payments
          .verify(razorpayOrderId: paid.orderId, razorpayPaymentId: paid.paymentId, razorpaySignature: paid.signature)
          .timeout(ref.read(paymentPollingProvider).limit);
    } catch (error) {
      if (ApiFailure.from(error).code == 'INVALID_SIGNATURE') {
        _fail(PaymentFailure.other);
        return;
      }
      // No answer (offline, timeout, 5xx): the money may have moved, so ask again instead of failing.
      await _settle(clock: clock);
      return;
    }
    await _settle(attempts: 1, clock: clock);
  }

  /// Asks the server until it reports the order paid, for [attempts] tries and at most [PaymentPolling.limit]
  /// since [clock] started (now, when not given).
  Future<void> _settle({int? attempts, Stopwatch? clock}) async {
    state = const PaymentState(phase: PaymentPhase.confirming);
    final polling = ref.read(paymentPollingProvider);
    final watch = clock ?? (Stopwatch()..start());
    Duration left() => polling.limit - watch.elapsed;
    final tries = attempts ?? polling.attempts;
    OrderDto? seen;
    for (var i = 0; i < tries && left() > Duration.zero; i++) {
      if (i > 0) {
        final pause = left() < polling.every ? left() : polling.every;
        await Future<void>.delayed(pause);
        if (left() <= Duration.zero) break;
      }
      try {
        final order = await _orders.get(orderId).timeout(left());
        seen = order;
        if (order.paymentStatus == PaymentStatus.paid || order.amountDuePaise <= 0) {
          _paid(order);
          return;
        }
      } catch (_) {
        // Try again after the pause.
      }
    }
    state = PaymentState(phase: PaymentPhase.unconfirmed, order: seen);
  }

  void _paid(OrderDto order) {
    ref.read(pendingPaymentStoreProvider).clear();
    ref.invalidate(orderProvider(orderId));
    ref.invalidate(ordersListProvider(Scope.active));
    ref.invalidate(ordersListProvider(Scope.past));
    ref.invalidate(duesProvider);
    state = PaymentState(phase: PaymentPhase.paid, order: order);
  }

  /// "Check again" on the unconfirmed screen.
  Future<void> checkAgain() async {
    if (state.phase != PaymentPhase.unconfirmed) return;
    await _settle();
  }

  /// "Pay cash at delivery instead". Returns whether it worked.
  Future<bool> payCash() async {
    if (state.busy) return false;
    final before = state;
    state = const PaymentState(phase: PaymentPhase.preparing);
    try {
      final order = await _orders.payOnDelivery(orderId);
      ref.read(pendingPaymentStoreProvider).clear();
      ref.invalidate(orderProvider(orderId));
      ref.invalidate(ordersListProvider(Scope.active));
      state = PaymentState(phase: PaymentPhase.cash, order: order);
      return true;
    } catch (error) {
      final e = ApiFailure.from(error);
      // Paid in the meantime, or cancelled: show the truth rather than the old failure.
      if (e.code == 'ALREADY_PAID') {
        await _settle(attempts: 1);
      } else {
        if (before.phase == PaymentPhase.failed) ref.read(pendingPaymentStoreProvider).clear();
        state = PaymentState(phase: before.phase, failure: before.failure, message: before.message);
      }
      return false;
    }
  }
}
