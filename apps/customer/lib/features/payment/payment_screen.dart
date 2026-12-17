import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../checkout/checkout.dart';
import '../orders/order_repository.dart';
import 'pending_payment.dart';
import 'payment.dart';
import '../../design/haptics.dart';

/// Pays an order online: opens Razorpay, then waits for the server to confirm. It stays on screen
/// through the whole thing (preparing, the Razorpay window, confirming) and ends at the confirmation
/// when paid, or here with a way forward when not.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({
    super.key,
    required this.orderId,
    this.initial,
    this.due = false,
    this.resume = false,
  });

  final String orderId;

  /// Paying what is still owed on an existing order, not a booking that was just made: ends at the
  /// receipt, and backing out returns to the order instead of Home.
  final bool due;

  /// Re-opened after the phone closed the app mid-payment: checks the order instead of opening Razorpay again.
  final bool resume;

  /// The order as just placed or listed, shown at once; fetched again if missing.
  final OrderDto? initial;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  @override
  void initState() {
    super.initState();
    // After the first frame: a provider must not change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(paymentProvider(widget.orderId).notifier);
      unawaited(widget.resume ? notifier.resume() : notifier.start(due: widget.due));
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.orderId;
    ref.listen(paymentProvider(id), (prev, next) {
      if ((next.phase == PaymentPhase.paid ||
              next.phase == PaymentPhase.cash) &&
          prev?.phase != next.phase) {
        if (!widget.due) {
          // The order was waiting for this payment: it is placed now, so its basket is done with.
          if (next.order case final placed?) ref.read(checkoutProvider.notifier).paidFor(placed);
          IdHaptics.success();
          context.go(Routes.confirmed(id), extra: next.order);
        } else if (next.phase == PaymentPhase.paid) {
          context.pushReplacement(Routes.paid(id), extra: next.order);
        } else {
          final messenger = ScaffoldMessenger.of(context);
          context.pop();
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(context.l10n.paymentScreenCashSnack),
              ),
            );
        }
      }
    });
    final payment = ref.watch(paymentProvider(id));
    final order = ref.watch(orderProvider(id)).value ?? widget.initial;
    final controller = ref.read(paymentProvider(id).notifier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        // Never walk away from a payment in progress; once it has ended, back means home.
        if (didPop || payment.busy) return;
        if (widget.due) {
          context.pop();
        } else if (order?.awaitingPayment ?? false) {
          unawaited(_backToBasket());
        } else {
          context.go(Routes.home);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: switch (payment.phase) {
            PaymentPhase.failed => _Failed(
              failure: payment.failure ?? PaymentFailure.other,
              order: order,
              due: widget.due,
              onRetry: () => controller.start(due: widget.due),
              onCash: () => _cash(controller),
              onBackToBasket: _backToBasket,
            ),
            PaymentPhase.unconfirmed => _Unconfirmed(
              order: payment.order ?? order,
              onCheck: controller.checkAgain,
              onCash: () => _cash(controller),
            ),
            _ => _Working(phase: payment.phase, order: order),
          },
        ),
      ),
    );
  }

  bool _leaving = false;

  /// The payment was not completed and the customer goes back to the basket: the order that was waiting for it is
  /// dropped (never placed, nobody told), and the basket is still as it was. If it was paid meanwhile, show that instead.
  Future<void> _backToBasket() async {
    if (_leaving) return;
    _leaving = true;
    try {
      await ref.read(orderRepositoryProvider).abandonPayment(widget.orderId);
    } catch (error) {
      if (ApiFailure.from(error).code == 'ORDER_PLACED') {
        _leaving = false;
        if (mounted) await ref.read(paymentProvider(widget.orderId).notifier).checkAgain();
        return;
      }
      // Offline, say: the server drops an order left unpaid on its own, so the customer is not held here.
    }
    ref.read(pendingPaymentStoreProvider).clear();
    if (ref.read(awaitingBookingProvider).orderId == widget.orderId) ref.read(awaitingBookingProvider).clear();
    if (mounted) context.go(Routes.basket);
  }

  Future<void> _cash(PaymentController controller) async {
    final ok = await controller.payCash();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.paymentScreenCashFailed),
          ),
        );
    }
  }
}

/// A centred message with an icon, and up to two buttons pinned to the bottom (the design's payment screens).
class _Layout extends StatelessWidget {
  const _Layout({
    required this.icon,
    required this.tone,
    required this.title,
    required this.body,
    this.details,
    this.notice,
    this.actions = const [],
    this.caption,
  });

  final Widget icon;
  final Color tone;
  final String title;
  final String body;
  final Widget? details;
  final Widget? notice;
  final List<Widget> actions;
  final Widget? caption;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(IdSpace.s6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: tone,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: icon,
                      ),
                    ),
                    const SizedBox(height: IdSpace.s6),
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        title,
                        style: t.headline,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: IdSpace.s3),
                    Text(
                      body,
                      style: t.bodyLg.copyWith(color: c.textMuted),
                      textAlign: TextAlign.center,
                    ),
                    if (notice != null) ...[
                      const SizedBox(height: IdSpace.s4),
                      notice!,
                    ],
                    if (details != null) ...[
                      const SizedBox(height: IdSpace.s4),
                      details!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s5,
              IdSpace.s3,
              IdSpace.s5,
              IdSpace.s2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, a) in actions.indexed) ...[
                  if (i > 0) const SizedBox(height: IdSpace.s2),
                  a,
                ],
              ],
            ),
          ),
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(bottom: IdSpace.s4),
            child: caption,
          ),
        if (caption == null) const SizedBox(height: IdSpace.s2),
      ],
    );
  }
}

class _RazorpayCaption extends StatelessWidget {
  const _RazorpayCaption();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(LucideIcons.shieldCheck, size: IdSize.iconSm, color: c.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            context.l10n.paymentScreenSecureRazorpay,
            style: context.text.caption.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// Order and amount, as a small card.
class _OrderCard extends StatelessWidget {
  const _OrderCard(this.order);
  final OrderDto? order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    if (o == null) return const SizedBox.shrink();
    final c = context.colors;
    final t = context.text;
    Widget row(String k, Widget v) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(k, style: t.bodyLg.copyWith(color: c.textMuted)),
        ),
        const SizedBox(width: IdSpace.s3),
        Flexible(child: v),
      ],
    );
    return IdCard(
      child: Column(
        children: [
          row(context.l10n.paymentScreenOrder, Text(o.orderNumber, style: t.orderId)),
          const SizedBox(height: IdSpace.s2),
          row(
            context.l10n.paymentScreenAmount,
            Text(
              rupees(o.amountDuePaise > 0 ? o.amountDuePaise : o.totalPaise),
              style: t.label.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({required this.phase, required this.order});

  final PaymentPhase phase;
  final OrderDto? order;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, body) = switch (phase) {
      PaymentPhase.preparing => (
        context.l10n.paymentScreenPreparingTitle,
        context.l10n.paymentScreenPreparingBody,
      ),
      PaymentPhase.inCheckout => (
        context.l10n.paymentScreenInCheckoutTitle,
        context.l10n.paymentScreenInCheckoutBody,
      ),
      _ => (
        context.l10n.paymentScreenConfirmingTitle,
        context.l10n.paymentScreenConfirmingBody,
      ),
    };
    return Semantics(
      container: true,
      child: _Layout(
        icon: SizedBox.square(
          dimension: 52,
          child: CircularProgressIndicator(strokeWidth: 4, color: c.primary),
        ),
        tone: c.primarySoft,
        title: title,
        body: body,
        details: _OrderCard(order),
        caption: const _RazorpayCaption(),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({
    required this.failure,
    required this.order,
    required this.due,
    required this.onRetry,
    required this.onCash,
    required this.onBackToBasket,
  });

  final PaymentFailure failure;
  final OrderDto? order;
  final bool due;
  final VoidCallback onRetry;
  final VoidCallback onCash;
  final VoidCallback onBackToBasket;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, body) = switch (failure) {
      PaymentFailure.declined => (context.l10n.paymentScreenDeclinedTitle, context.l10n.paymentScreenDeclinedBody),
      PaymentFailure.cancelled => (context.l10n.paymentScreenCancelledTitle, context.l10n.paymentScreenCancelledBody),
      PaymentFailure.offline => (context.l10n.paymentScreenOfflineTitle, context.l10n.paymentScreenOfflineBody),
      PaymentFailure.unavailable => (context.l10n.paymentScreenUnavailableTitle, context.l10n.paymentScreenUnavailableBody),
      PaymentFailure.orderCancelled => (context.l10n.paymentScreenOrderCancelledTitle, context.l10n.paymentScreenOrderCancelledBody),
      PaymentFailure.other => (context.l10n.paymentScreenOtherTitle, context.l10n.paymentScreenOtherBody),
    };
    final o = order;
    final amount = o == null ? null : rupees(o.amountDuePaise > 0 ? o.amountDuePaise : o.totalPaise);
    final cancelled = failure == PaymentFailure.orderCancelled;
    // Delivered and still owed: the clothes are home, so there is no "pay after delivery" left to switch to.
    final delivered = o != null && (o.status == OrderStatus.delivered || o.dueState == DueState.dueAfterDelivery);
    // A booking that is placed only once it is paid: nothing is booked yet, and the way back is the basket.
    final notPlaced = !due && (o?.awaitingPayment ?? false);
    if (notPlaced) {
      final back = IdButton.text(label: context.l10n.paymentScreenBackToBasket, onPressed: onBackToBasket);
      return _Layout(
        icon: Icon(failure == PaymentFailure.offline ? LucideIcons.wifiOff : LucideIcons.circleX, size: 32, color: c.danger),
        tone: c.dangerSoft,
        title: context.l10n.paymentScreenNotPlacedTitle,
        body: cancelled
            ? context.l10n.paymentScreenNotPlacedExpiredBody
            : failure == PaymentFailure.offline
                ? context.l10n.paymentScreenOfflineBody
                : context.l10n.paymentScreenNotPlacedBody,
        actions: cancelled
            ? [IdButton(label: context.l10n.paymentScreenBackToBasket, onPressed: onBackToBasket)]
            : [
                if (failure != PaymentFailure.unavailable)
                  IdButton(label: amount == null ? context.l10n.commonTryAgain : context.l10n.paymentScreenTryAgainAmount(amount), onPressed: onRetry),
                IdButton.outline(label: context.l10n.paymentScreenPayCash, onPressed: onCash),
                back,
              ],
      );
    }

    return _Layout(
      icon: Icon(
        failure == PaymentFailure.offline
            ? LucideIcons.wifiOff
            : LucideIcons.circleX,
        size: 32,
        color: c.danger,
      ),
      tone: c.dangerSoft,
      title: title,
      body: body,
      notice: o == null || cancelled || due ? null : _StillBooked(o),
      actions: cancelled
          ? [
              IdButton(
                label: due ? context.l10n.paymentScreenBackToOrder : context.l10n.paymentScreenBackToHome,
                onPressed: () => due ? context.pop() : context.go(Routes.home),
              ),
            ]
          : [
              if (failure != PaymentFailure.unavailable)
                IdButton(label: amount == null ? context.l10n.commonTryAgain : context.l10n.paymentScreenTryAgainAmount(amount), onPressed: onRetry),
              if (!delivered)
                IdButton.outline(
                  label: context.l10n.paymentScreenPayCash,
                  onPressed: onCash,
                ),
              IdButton.text(
                label: due ? context.l10n.paymentScreenBackToOrder : context.l10n.paymentScreenBackToHome,
                onPressed: () => due ? context.pop() : context.go(Routes.home),
              ),
            ],
    );
  }
}

/// "Your pickup is still booked for today, 4 – 8 PM. Order ID001046."
class _StillBooked extends StatelessWidget {
  const _StillBooked(this.order);
  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final window = windowFromLabel(order.pickupSlotLabel);
    final message = keepWindowTogether(
      order.pickupDate == istToday()
          ? context.l10n.paymentScreenStillBookedToday(window, _mark)
          : context.l10n.paymentScreenStillBookedOn(dayLong(order.pickupDate), window, _mark),
    );
    final at = message.indexOf(_mark);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.successSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              LucideIcons.circleCheck,
              size: IdSize.iconMd,
              color: c.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: at < 0
                      ? [TextSpan(text: message)]
                      : [
                          TextSpan(text: message.substring(0, at)),
                          TextSpan(text: order.orderNumber, style: t.orderId),
                          TextSpan(text: message.substring(at + _mark.length)),
                        ],
                ),
                style: t.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Razorpay reported a payment but the server has not recorded it yet.
class _Unconfirmed extends StatelessWidget {
  const _Unconfirmed({required this.order, required this.onCheck, required this.onCash});

  final OrderDto? order;
  final VoidCallback onCheck;
  final VoidCallback onCash;

  /// Cash is still an option only while the server has nothing paid on an open online order (what the API allows).
  bool get _cashAllowed {
    final o = order;
    return o != null &&
        o.paymentMethod == PaymentMethod.online &&
        o.paidPaise <= 0 &&
        o.status != OrderStatus.cancelled &&
        o.status != OrderStatus.delivered;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Layout(
      icon: Icon(LucideIcons.clock, size: 32, color: c.warning),
      tone: c.warningSoft,
      title: context.l10n.paymentScreenStillConfirmingTitle,
      body: context.l10n.paymentScreenStillConfirmingBody,
      details: _OrderCard(order),
      actions: [
        IdButton(label: context.l10n.paymentScreenCheckAgain, onPressed: onCheck),
        if (_cashAllowed)
          IdButton.outline(
            label: context.l10n.paymentScreenPayCash,
            onPressed: onCash,
          ),
        (_cashAllowed ? IdButton.text : IdButton.outline)(
          label: context.l10n.paymentScreenGoToOrders,
          onPressed: () => context.go(Routes.orders),
        ),
      ],
      caption: const _RazorpayCaption(),
    );
  }
}

/// Stands in for the order number, drawn in its own style, so the translation decides where it goes.
const _mark = '\u{E000}';
