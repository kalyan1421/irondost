import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/order_missed.dart';
import '../../core/order_status.dart';
import '../../core/order_text.dart';
import '../../core/text_wrap.dart';
import '../../core/phone.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_pill.dart';
import '../../design/widgets/alert_sheet.dart';
import '../../design/widgets/express_badge.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_sheet.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';
import '../schedule/schedule.dart';
import '../support/support.dart';
import 'cancel_order.dart';
import 'care_note_view.dart';
import 'delivery_code_card.dart';
import 'delivery_proof.dart';
import 'dues.dart';
import 'intake_receipt.dart';
import 'order_repository.dart';
import 'order_stage.dart';
import 'pay_due.dart';
import 'refund_list.dart';
import 'reschedule_order.dart';
import 'price_approval.dart';
import 'rating_card.dart';

/// One order: where it is, who has it, what is owed, and what to do next. Shows [initial] (from the
/// list) at once, then the order as the API has it now. [rate] (or `?rate=1` on the link, from the delivered push) scrolls
/// to the rating card.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId, this.initial, this.rate = false});

  final String orderId;
  final OrderDto? initial;
  final bool rate;

  /// [rate], or `?rate=1` on the location that opened this page.
  bool _wantsRating(BuildContext context) {
    if (rate) return true;
    try {
      return GoRouter.maybeOf(context)?.state.uri.queryParameters['rate'] == '1';
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderProvider(orderId));
    final order = async.value ?? initial;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(
          leading: _back(context),
          title: Text(context.l10n.orderDetailTitle, style: context.text.titleLg),
        ),
        body: async.hasError
            ? _LoadFailure(
                offline: ApiFailure.from(async.error!).isConnectivity,
                onRetry: () => ref.invalidate(orderProvider(orderId)),
              )
            : const IdLoading(),
      );
    }

    final finished =
        order.status == OrderStatus.delivered ||
        order.status == OrderStatus.cancelled;
    // A missed pickup (the window has passed) is its own state: it replaces "running late" everywhere on the page.
    final missed = pickupMissed(order);
    final delayed = !missed &&
        order.status == OrderStatus.pending && order.dispatchFailedAt != null;
    // Nothing to inspect or report until the clothes are with us.
    final beforePickup = order.status == OrderStatus.pending ||
        order.status == OrderStatus.pickupAssigned;

    final l10n = context.l10n;
    final dueAfterDelivery = _dueAfterDelivery(order);
    final sections = <Widget>[
      if (dueAfterDelivery)
        DuesNotice(
          title: l10n.duesBannerOne(rupees(order.amountDuePaise), order.orderNumber),
          onPay: () => payDueOrder(context, order.id, order: order),
        ),
      if (order.adjustments?.isNotEmpty ?? false) PriceApprovalCard(order: order),
      if (missed) _MissedHero(order: order) else _Hero(order: order, delayed: delayed),
      if (order.isExpress) const Align(alignment: Alignment.centerLeft, child: ExpressBadge()),
      if (order.status == OrderStatus.cancelled)
        ..._cancelledBody(context, order)
      else if (order.status == OrderStatus.delivered)
        ..._deliveredBody(context, ref, order, focusRating: _wantsRating(context))
      else
        ..._activeBody(context, ref, order, delayed: delayed, missed: missed),
      if (hasCareNote(order)) OrderCareNote(order: order),
      // WhatsApp lives in the help sheet (the ? button and "Something wrong"), not in a row here too.
      // Reports use a flag, so they never look like the chat bubble.
      if ((order.canReschedule && !missed) || !beforePickup)
        IdListGroup(children: [
          // A missed pickup offers a new time in the hero; the row would say it twice.
          if (order.canReschedule && !missed)
            IdListRow(
              icon: LucideIcons.calendarClock,
              label: l10n.orderDetailChangePickupTime,
              value: changesLeft(order.reschedulesRemaining),
              onTap: () => context.push(Routes.reschedule(order.id), extra: order),
            ),
          if (!beforePickup && order.status != OrderStatus.cancelled)
            IdListRow(icon: LucideIcons.circleAlert, label: l10n.orderDetailReportProblem, onTap: () => context.push(Routes.report(order.id))),
          if (!beforePickup)
            IdListRow(icon: LucideIcons.flag, label: l10n.orderDetailReports, onTap: () => context.push('${Routes.issues}?orderId=${order.id}')),
        ]),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: _back(context),
        // The order number is a reference, not part of the title: one small mono caption, as on every screen.
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.orderDetailTitle, style: context.text.titleLg),
            Text(order.orderNumber, style: context.text.orderId.copyWith(color: context.colors.textMuted)),
          ],
        ),
        actions: [
          if (order.status != OrderStatus.delivered &&
              order.status != OrderStatus.cancelled)
            IconButton(
              icon: const Icon(LucideIcons.circleQuestionMark),
              tooltip: l10n.orderDetailHelpTooltip,
              onPressed: () => showOrderHelp(context, ref, order),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(orderProvider(orderId));
          await ref
              .read(orderProvider(orderId).future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s5,
            IdSpace.s5,
            IdSpace.s5,
            IdSpace.s6,
          ),
          // One even gap between sections; a section with nothing to show leaves no gap behind.
          children: [
            for (final (i, section) in sections.indexed) ...[
              if (i > 0) const SizedBox(height: IdSpace.s4),
              section,
            ],
          ],
        ),
      ),
      bottomNavigationBar: _footer(
        context,
        ref,
        order,
        finished: finished,
        delayed: delayed,
        missed: missed,
      ),
    );
  }

  Widget? _footer(
    BuildContext context,
    WidgetRef ref,
    OrderDto order, {
    required bool finished,
    required bool delayed,
    required bool missed,
  }) {
    // A missed pickup's choices (new time, cancel, support) are all in its hero.
    if (missed) return null;
    if (_dueAfterDelivery(order)) {
      return _Footer(
        actions: [
          IdButton(
            label: context.l10n.orderDetailPay(rupees(order.amountDuePaise)),
            expand: true,
            onPressed: () => payDueOrder(context, order.id, order: order),
          ),
        ],
      );
    }
    if (finished) {
      return _Footer(
        actions: [
          IdButton(
            label: order.status == OrderStatus.cancelled
                ? context.l10n.orderDetailBookAgain
                : context.l10n.orderDetailBookSameAgain,
            expand: true,
            onPressed: () => bookAgain(context, ref, order),
          ),
        ],
      );
    }
    final pay = canPayNow(order);
    final cancel = canCancel(order);
    if (pay) {
      final amount = rupees(order.amountDuePaise);
      return _Footer(
        actions: [
          IdButton(
            label: order.paymentMethod == PaymentMethod.online
                ? context.l10n.orderDetailPay(amount)
                : context.l10n.orderDetailPayOnline(amount),
            expand: true,
            onPressed: () => showPayDueSheet(context, order),
          ),
          _FooterNote(dueCaption(order)),
          if (cancel)
            IdButton.outline(
              label: context.l10n.orderDetailCancelOrder,
              expand: true,
              onPressed: () => cancelOrder(context, order),
            ),
        ],
      );
    }
    // A late pickup keeps its cancel button in the notice, up top.
    if (cancel && !delayed) {
      return _Footer(
        actions: [
          IdButton.outline(
            label: context.l10n.orderDetailCancelOrder,
            expand: true,
            onPressed: () => cancelOrder(context, order),
          ),
        ],
        caption: context.l10n.orderDetailFreeToCancel,
      );
    }
    return null;
  }

  /// [full] ("Order HYD-1042" in the current language) with [number] drawn in [numberStyle], wherever the language puts it.
  static TextSpan _titleSpan(String full, String number, TextStyle numberStyle) {
    final at = full.indexOf(number);
    if (at < 0) return TextSpan(text: full);
    return TextSpan(
      text: full.substring(0, at),
      children: [
        TextSpan(text: number, style: numberStyle),
        if (at + number.length < full.length) TextSpan(text: full.substring(at + number.length)),
      ],
    );
  }

  Widget _back(BuildContext context) => BackButton(
    onPressed: () =>
        context.canPop() ? context.pop() : context.go(Routes.orders),
  );

  List<Widget> _activeBody(
    BuildContext context,
    WidgetRef ref,
    OrderDto order, {
    required bool delayed,
    required bool missed,
  }) {
    final partner = partnerFor(order);
    return [
      if (delayed) _DelayedNotice(order: order),
      // The notice or the missed hero already says what is going on, so the current stage keeps only its action.
      // Our team asks for the delivery code at the door, so it comes first, above the stages.
      if (deliveryCodeOf(order) case final code?) DeliveryCodeCard(code: code),
      OrderStages(order: order, actionOnly: delayed || missed),
      if (order.intake case final intake?) IntakeReceipt(intake: intake),
      if (partner != null)
        _PartnerRow(
          person: partner,
          role: partnerRole(order),
          caption: partnerCaption(order),
        ),
      _BillRow(order: order),
    ];
  }

  List<Widget> _deliveredBody(
    BuildContext context,
    WidgetRef ref,
    OrderDto order, {
    bool focusRating = false,
  }) {
    final c = context.colors;
    final t = context.text;
    final paid = order.paymentStatus == PaymentStatus.paid;
    final paymentColor = paid ? c.success : c.warning;
    final l10n = context.l10n;
    return [
      if (showRatingCard(order)) RatingCard(order: order, focus: focusRating),
      DeliveredStage(order: order),
      IdCard(
        child: Column(
          children: [
            if (order.pickedUpAt != null) ...[
              _Line(l10n.orderDetailPickedUp, istDateTimeLabel(order.pickedUpAt!)),
              const SizedBox(height: 10),
            ],
            _Line(l10n.orderDetailCount, piecesLabel(order)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    paid ? l10n.orderDetailPaid : l10n.orderDetailPaymentDue,
                    style: t.bodyLg.copyWith(color: c.textMuted),
                  ),
                ),
                const SizedBox(width: IdSpace.s2),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: paid ? c.successSoft : c.warningSoft,
                      borderRadius: BorderRadius.circular(IdRadius.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          paid ? LucideIcons.check : LucideIcons.circleAlert,
                          size: IdSize.iconSm,
                          color: paymentColor,
                        ),
                        const SizedBox(width: IdSpace.s1),
                        Flexible(
                          child: Text(
                            paid
                                ? '${rupees(order.paidPaise)} · ${paidHow(order)}'
                                : l10n.orderDetailAmountDue(rupees(order.amountDuePaise)),
                            style: t.labelSm.copyWith(color: paymentColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (order.rating case final rating?) ...[
              const SizedBox(height: 10),
              RatedLine(rating: rating, orderNumber: order.orderNumber),
            ],
          ],
        ),
      ),
      if (order.delivery case final delivery? when delivery.photos.isNotEmpty) DeliveryProof(delivery: delivery),
      if (order.intake case final intake?) IntakeReceipt(intake: intake),
      IdListGroup(
        children: [
          IdListRow(
            icon: LucideIcons.fileText,
            label: l10n.orderDetailItemsAndBill,
            onTap: () => context.push(Routes.bill(order.id), extra: order),
          ),
          // Paid online, or in cash or by UPI after delivery: the receipt is the same.
          if (paid)
            IdListRow(
              icon: LucideIcons.receipt,
              label: l10n.paymentReceiptScreenTitle,
              onTap: () => context.push(Routes.paid(order.id)),
            ),
          IdListRow(
            icon: LucideIcons.circleQuestionMark,
            label: l10n.orderDetailSomethingWrong,
            onTap: () => showOrderHelp(context, ref, order),
          ),
        ],
      ),
    ];
  }

  List<Widget> _cancelledBody(BuildContext context, OrderDto order) {
    final paid = order.paidPaise > 0;
    final hasRecords = order.refunds?.isNotEmpty ?? false;
    // Refund rows say what each refund is and where it stands. Without rows (an older server, or none recorded yet) one
    // sentence does; with rows it only speaks up for money that no refund accounts for.
    final notice = !paid ? null : hasRecords ? refundGapNote(order) : refundSummary(order);
    final l10n = context.l10n;
    return [
      if (notice != null && notice.isNotEmpty)
        _Notice(icon: LucideIcons.refreshCw, tone: _NoticeTone.info, text: notice),
      if (paid && hasRecords) RefundList(order: order),
      // Only when money was actually kept: an unpaid order was not charged, whatever staff recorded.
      if (keptTravelPaise(order) > 0)
        _Notice(
          icon: LucideIcons.info,
          tone: _NoticeTone.info,
          text: keepLastWordsTogether(l10n.orderDetailTravelKept),
        ),
      IdCard(
        child: Column(
          children: [
            _Line(
              l10n.orderDetailWasBookedFor,
              '${dayLong(order.pickupDate)}, ${windowFromLabel(order.pickupSlotLabel)}',
            ),
            const SizedBox(height: 10),
            _Line(l10n.orderDetailCount, piecesLabel(order)),
            const SizedBox(height: 10),
            paid
                ? _Line(l10n.orderDetailPaid, rupees(order.paidPaise))
                : _Line(l10n.orderDetailAmount, l10n.orderDetailNothingCharged(rupees(order.totalPaise))),
            if (keptTravelPaise(order) > 0) ...[
              const SizedBox(height: 10),
              _Line(l10n.orderDetailKeptForTravel, rupees(keptTravelPaise(order))),
            ],
          ],
        ),
      ),
    ];
  }
}

/// Who has the clothes right now on legacy orders with a recorded driver: the delivery team member once assigned,
/// else the pickup team member. Orders run without a recorded driver return null (the card is hidden).
PersonRefDto? partnerFor(OrderDto o) => switch (o.status) {
  OrderStatus.deliveryAssigned ||
  OrderStatus.outForDelivery => o.deliveryDriver ?? o.pickupDriver,
  OrderStatus.pickupAssigned ||
  OrderStatus.pickedUp ||
  OrderStatus.processing ||
  OrderStatus.readyForDelivery => o.pickupDriver,
  _ => null,
};

/// "Delivery team" once the person shown is bringing the clothes back, else "Pickup team".
String partnerRole(OrderDto o) {
  final delivering =
      o.status == OrderStatus.deliveryAssigned ||
      o.status == OrderStatus.outForDelivery;
  return delivering && o.deliveryDriver != null
      ? appStrings.orderDetailDeliveryPartner
      : appStrings.orderDetailPickupPartner;
}

String partnerCaption(OrderDto o) => switch (o.status) {
  OrderStatus.pickupAssigned => appStrings.orderDetailPartnerComing,
  OrderStatus.deliveryAssigned => appStrings.orderDetailPartnerWillBring,
  OrderStatus.outForDelivery => appStrings.orderDetailPartnerBringing,
  _ => appStrings.orderDetailPartnerPickedUp,
};

/// Delivered with money still owed: the customer pays online now, or at the door when the partner comes by.
/// The pinned Pay bar for screens that show money owed on [order] (the bill): the same button Order detail shows, or
/// null when nothing can be paid now.
Widget? orderPayFooter(BuildContext context, OrderDto order) {
  if (pickupMissed(order) || order.amountDuePaise <= 0) return null;
  if (_dueAfterDelivery(order)) {
    return _Footer(actions: [
      IdButton(
        label: context.l10n.orderDetailPay(rupees(order.amountDuePaise)),
        expand: true,
        onPressed: () => payDueOrder(context, order.id, order: order),
      ),
    ]);
  }
  if (!canPayNow(order)) return null;
  final amount = rupees(order.amountDuePaise);
  return _Footer(actions: [
    IdButton(
      label: order.paymentMethod == PaymentMethod.online ? context.l10n.orderDetailPay(amount) : context.l10n.orderDetailPayOnline(amount),
      expand: true,
      onPressed: () => showPayDueSheet(context, order),
    ),
  ]);
}

bool _dueAfterDelivery(OrderDto o) => o.dueState == DueState.dueAfterDelivery && o.amountDuePaise > 0 && o.status != OrderStatus.cancelled;

/// Under the Pay button: the other way to settle what is owed. The amount is on the button.
String dueCaption(OrderDto o) {
  if (o.paymentMethod == PaymentMethod.online) {
    // Part paid already (cash at pickup, say): "Not paid yet" would be wrong.
    return o.paidPaise > 0 ? appStrings.orderDetailDuePartPaid(rupees(o.paidPaise)) : appStrings.orderDetailDueSwitchToCash;
  }
  final delivering =
      o.status == OrderStatus.deliveryAssigned ||
      o.status == OrderStatus.outForDelivery;
  final first = o.deliveryDriver?.name?.split(' ').first;
  return delivering && first != null
      ? appStrings.orderDetailDuePayDriver(first)
      : appStrings.orderDetailDuePayPartner;
}

/// Opens the cancel sheet, and says so when the order was cancelled.
Future<void> cancelOrder(BuildContext context, OrderDto order) async {
  final messenger = ScaffoldMessenger.of(context);
  final cancelled = context.l10n.orderDetailCancelledSnack(order.orderNumber);
  final router = GoRouter.of(context);
  final result = await showCancelSheet(context, order);
  if (result == CancelSheetResult.reschedule) {
    unawaited(router.push(Routes.reschedule(order.id), extra: order));
    return;
  }
  if (result == CancelSheetResult.cancelled) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(cancelled)),
      );
  }
}

/// Puts the order's items in the basket and opens it. Asks first if the basket already holds something.
///
/// With [toCheckout] (Repeat last order on Home) the earliest open pickup is chosen too and the customer lands on checkout,
/// ready to place it (nothing is placed for them). If no window can be found the basket opens as usual.
Future<void> bookAgain(
  BuildContext context,
  WidgetRef ref,
  OrderDto order, {
  bool toCheckout = false,
}) async {
  final lines = <String, int>{
    for (final i in order.items)
      if (i.catalogItemId != null) i.catalogItemId!: i.quantity.toInt(),
  };
  if (lines.isEmpty) {
    context.go(Routes.book);
    return;
  }
  if (!ref.read(basketProvider).isEmpty) {
    final replace = await showIdAlert(
      context,
      icon: LucideIcons.shoppingBag,
      title: context.l10n.orderDetailReplaceBasketTitle,
      body: context.l10n.orderDetailReplaceBasketBody,
      primaryLabel: context.l10n.orderDetailReplace,
      secondaryLabel: context.l10n.commonCancel,
      tone: StateTone.primary,
      barrierDismissible: true,
    );
    if (replace != true || !context.mounted) return;
  }
  ref.read(basketProvider.notifier).replaceWith(lines);
  final pickup = toCheckout ? await _earliestPickup(ref) : null;
  if (!context.mounted) return;
  final router = GoRouter.of(context);
  router.go(Routes.basket);
  if (pickup == null) return;
  ref.read(scheduleChoiceProvider.notifier).preselect(pickup);
  // The times are on the basket, under checkout, so Back (or "pick another time") lands on it with the window chosen.
  unawaited(router.push(Routes.checkout));
}

/// The first pickup window still open, or null when there is none or the windows could not be loaded.
Future<SlotOptionDto?> _earliestPickup(WidgetRef ref) async {
  try {
    final slots = await ref.read(scheduleRepositoryProvider).pickupSlots();
    return slots.where((s) => s.available).firstOrNull;
  } catch (_) {
    return null;
  }
}

/// "Need help with this order?": call or email support, with the order number to quote.
Future<void> showOrderHelp(
  BuildContext context,
  WidgetRef ref,
  OrderDto order,
) {
  final support = Support.of(ref);
  return showIdSheet<void>(
    context,
    builder: (context) {
      final t = context.text;
      final l10n = context.l10n;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.orderDetailHelpTitle, style: t.titleLg),
          ),
          const SizedBox(height: IdSpace.s1),
          Text.rich(
            OrderDetailScreen._titleSpan(l10n.orderDetailHelpBody(order.orderNumber), order.orderNumber, t.orderId),
            style: t.body.copyWith(color: context.colors.textMuted),
          ),
          const SizedBox(height: IdSpace.s4),
          IdButton(
            label: l10n.orderDetailChatOnWhatsApp,
            icon: LucideIcons.messageCircle,
            expand: true,
            onPressed: () => Support.whatsapp(support.phone, context: context, fallback: support, orderNumber: order.orderNumber),
          ),
          const SizedBox(height: IdSpace.s2),
          IdButton.outline(
            label: l10n.orderDetailCallNumber(IndianPhone.display(support.phone)),
            icon: LucideIcons.phone,
            expand: true,
            onPressed: () => Support.dial(support.phone, context: context, fallback: support),
          ),
          if (support.email != null) ...[
            const SizedBox(height: IdSpace.s2),
            IdButton.outline(
              label: l10n.orderDetailEmail(support.email!),
              icon: LucideIcons.mail,
              expand: true,
              onPressed: () => Support.mail(support.email!, context: context, fallback: support, orderNumber: order.orderNumber),
            ),
          ],
        ],
      );
    },
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.order, required this.delayed});
  final OrderDto order;
  final bool delayed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final today = istToday();
    final l10n = context.l10n;

    if (order.status == OrderStatus.delivered) {
      final by = order.deliveryDriver?.name;
      final when = order.deliveredAt == null
          ? null
          : istDateTimeLabel(order.deliveredAt!);
      return Semantics(
        container: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(IdRadius.xl),
          child: Container(
            color: c.successSoft,
            padding: const EdgeInsets.all(IdSpace.s5),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.check,
                    size: IdSize.iconLg,
                    color: c.success,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(l10n.orderDetailDelivered, style: t.headline),
                      ),
                      if (when != null)
                        Text(
                          [when, if (by != null) l10n.orderDetailDeliveredBy(by)].join(' · '),
                          style: t.body,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (order.status == OrderStatus.cancelled) {
      final reason = order.cancelReason;
      final byStaff =
          order.events
              ?.where((e) => e.toStatus == OrderStatus.cancelled)
              .any(
                (e) => e.actorRole != null && e.actorRole != Role.customer,
              ) ??
          false;
      return Container(
        padding: const EdgeInsets.all(IdSpace.s5),
        decoration: BoxDecoration(
          color: c.surfaceSoft,
          borderRadius: BorderRadius.circular(IdRadius.xl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IdPill(label: l10n.orderDetailCancelledChip, background: c.surface, foreground: c.textMuted),
            const SizedBox(height: 6),
            Semantics(
              header: true,
              child: Text(
                keepLastWordsTogether(
                  byStaff
                      ? l10n.orderDetailCancelledByStaff
                      : l10n.orderDetailCancelledByYou,
                ),
                style: t.headline,
              ),
            ),
            Text(
              [
                if (order.cancelledAt != null)
                  istDateTimeLabel(order.cancelledAt!),
                if (reason != null && reason.isNotEmpty) '"$reason"',
              ].join(' · '),
              style: t.body.copyWith(color: c.textMuted),
            ),
          ],
        ),
      );
    }

    final step = order.status.timelineStep;
    final missed = deliveryEstimateMissed(order);
    final title = delayed ? l10n.orderDetailPickupRunningLate : order.status.customerLabel;
    final body = missed
        ? l10n.orderDetailEstimateMissed(dayLong(order.deliveryDate), windowFromLabel(order.deliverySlotLabel))
        : switch (order.status) {
            OrderStatus.pending || OrderStatus.pickupAssigned =>
              delayed
                  ? l10n.orderDetailWindow(dayPhrase(order.pickupDate, today: today), windowFromLabel(order.pickupSlotLabel))
                  : l10n.orderDetailPickupWhen(dayPhrase(order.pickupDate, today: today), windowFromLabel(order.pickupSlotLabel)),
            OrderStatus.deliveryAssigned || OrderStatus.outForDelivery =>
              l10n.orderDetailArriving(dayPhrase(order.deliveryDate, today: today), windowFromLabel(order.deliverySlotLabel)),
            _ =>
              l10n.orderDetailBackBy(dayPhrase(order.deliveryDate, today: today), windowFromLabel(order.deliverySlotLabel)),
          };
    // Late: the sentence stays in the text colour so it is easy to read; the icon and the bar carry
    // the warning colour, and the words say it too, so colour is never the only signal.
    final late = missed || delayed;
    final accent = late ? c.warning : c.primary;
    // No card around the hero: it is the page's own colour, so padding or a clip here would only
    // push the text 20 dp off the grid the timeline and partner card sit on, and a clip would cut
    // the edge of anything drawn right at the margin (a glyph, a button outline).
    final statusLine = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Padding(
            // Centres the 20 dp icon on the first line of text.
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              late ? LucideIcons.circleAlert : LucideIcons.clock,
              size: IdSize.iconMd,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: IdSpace.s2),
        Expanded(
          child: Text(
            // The hours stay on one line: a wrap inside "4 – 8 PM" reads as two times.
            keepWindowTogether(body),
            // The time to look for is the point of this line.
            style: t.title.copyWith(color: c.text),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The status is announced when it changes. The timeline below carries the progress, so there is no second bar.
        Semantics(
          container: true,
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.orderDetailStep(step),
                style: t.labelSm.copyWith(color: c.textMuted),
              ),
              Text(title, style: t.headline.copyWith(color: c.text)),
              if (!missed) ...[const SizedBox(height: IdSpace.s2), statusLine],
            ],
          ),
        ),
        // A missed estimate is one amber notice: the sentence and the way to call, together.
        if (missed) ...[
          const SizedBox(height: IdSpace.s3),
          _Notice(
            icon: LucideIcons.circleAlert,
            tone: _NoticeTone.warning,
            text: keepWindowTogether(body),
            actions: const [_CallUs()],
          ),
        ],
      ],
    );
  }
}

/// Dials support. Sits inside the notice that says the delivery estimate has passed.
class _CallUs extends ConsumerWidget {
  const _CallUs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final support = Support.of(ref);
    return IdButton.text(
      label: context.l10n.orderDetailCallUs,
      icon: LucideIcons.phone,
      onPressed: () => Support.dial(support.phone, context: context, fallback: support),
    );
  }
}

enum _NoticeTone { info, warning }

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.tone,
    required this.text,
    this.actions = const [],
  });

  final IconData icon;
  final _NoticeTone tone;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final warning = tone == _NoticeTone.warning;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: warning ? c.warningSoft : c.primarySoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: IdSize.iconMd,
                  color: warning ? c.warning : c.onPrimarySoft,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: context.text.body)),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: IdSpace.s3),
              Padding(
                padding: const EdgeInsets.only(left: 30),
                child: Wrap(
                  spacing: IdSpace.s2,
                  runSpacing: IdSpace.s1,
                  children: actions,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "All our partners nearby are busy…" with one way to call and one to cancel. Moving the time stays in the list
/// row below, so it is offered once. Only while the window is still open: after it, the page shows [_MissedHero].
class _DelayedNotice extends ConsumerWidget {
  const _DelayedNotice({required this.order});
  final OrderDto order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final support = Support.of(ref);
    final window = windowFromLabel(order.pickupSlotLabel);
    final end = window.split(' – ').last;
    // The deadline carries its day ("by 4 PM today", "by 4 PM on Wed 4 Nov"), so it never reads as a later day's 4 PM.
    final day = dayPhrase(order.pickupDate, today: istToday());
    // "today" / "tomorrow" (anything but the plain date) reads "by 4 PM today"; a date reads "by 4 PM on Wed 4 Nov".
    final near = day != dayLong(order.pickupDate);
    final l10n = context.l10n;
    return _Notice(
      icon: LucideIcons.clock,
      tone: _NoticeTone.warning,
      text: keepWindowTogether(near ? l10n.orderDetailDelayedNear(end, day) : l10n.orderDetailDelayedFar(end, day)),
      actions: [
        IdButton.outline(
          label: l10n.orderDetailCallUs,
          onPressed: () => Support.dial(support.phone, context: context, fallback: support),
        ),
        IdButton.text(
          label: l10n.orderDetailCancelOrder,
          onPressed: () => cancelOrder(context, order),
        ),
      ],
    );
  }
}

/// The pickup window passed and nobody came: an amber hero that says so, with the date, and the ways forward. A new time
/// first, then cancelling (with the refund when it was paid), then talking to us.
class _MissedHero extends ConsumerWidget {
  const _MissedHero({required this.order});
  final OrderDto order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final support = Support.of(ref);
    final paid = order.paidPaise > 0;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(IdSpace.s5),
      decoration: BoxDecoration(
        color: c.warningSoft,
        borderRadius: BorderRadius.circular(IdRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: IdSize.touchTarget,
                    height: IdSize.touchTarget,
                    decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                    child: Icon(LucideIcons.circleAlert, size: IdSize.iconLg, color: c.warning),
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(keepLastWordsTogether(l10n.orderDetailMissedTitle), style: t.titleLg.copyWith(color: c.text)),
                      ),
                      Text(
                        keepWindowTogether(l10n.orderDetailMissedWhen(missedPickupDay(order), windowFromLabel(order.pickupSlotLabel))),
                        style: t.body.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          Text(
            order.canReschedule
                ? l10n.orderDetailMissedCanReschedule
                : l10n.orderDetailMissedNoReschedule,
            style: t.body.copyWith(color: c.text),
          ),
          const SizedBox(height: IdSpace.s4),
          if (order.canReschedule) ...[
            IdButton(
              label: l10n.orderDetailPickNewTime,
              icon: LucideIcons.calendarClock,
              expand: true,
              onPressed: () => context.push(Routes.reschedule(order.id), extra: order),
            ),
            const SizedBox(height: IdSpace.s2),
          ],
          if (canCancel(order)) ...[
            IdButton.outline(
              label: paid ? l10n.orderDetailCancelAndRefund(rupees(order.paidPaise)) : l10n.orderDetailCancelOrder,
              expand: true,
              onPressed: () => cancelOrder(context, order),
            ),
            const SizedBox(height: IdSpace.s2),
          ],
          Wrap(
            alignment: WrapAlignment.center,
            spacing: IdSpace.s2,
            children: [
              IdButton.text(
                label: l10n.orderDetailWhatsAppUs,
                icon: LucideIcons.messageCircle,
                onPressed: () => Support.whatsapp(support.phone, context: context, fallback: support, orderNumber: order.orderNumber),
              ),
              IdButton.text(
                label: l10n.orderDetailCallUs,
                icon: LucideIcons.phone,
                onPressed: () => Support.dial(support.phone, context: context, fallback: support),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PartnerRow extends StatelessWidget {
  const _PartnerRow({
    required this.person,
    required this.role,
    required this.caption,
  });
  final PersonRefDto person;
  final String role;
  final String caption;

  static String _initials(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '•';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final name = person.name ?? context.l10n.orderDetailYourPartner;
    final first = name.split(' ').first;
    return IdCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: ExcludeSemantics(
              child: Text(
                _initials(person.name),
                style: t.title.copyWith(color: c.onPrimarySoft),
              ),
            ),
          ),
          const SizedBox(width: IdSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(role, style: t.labelSm.copyWith(color: c.textMuted)),
                Text(name, style: t.title),
                Text(caption, style: t.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          IconButton(
            tooltip: context.l10n.orderDetailCallPartner(first),
            style: IconButton.styleFrom(
              side: BorderSide(color: c.borderStrong),
              foregroundColor: c.primary,
              fixedSize: const Size(48, 48),
            ),
            icon: const Icon(LucideIcons.phone),
            onPressed: person.phone == null ? null : () => Support.dial(person.phone!, context: context),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.order});
  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final paid = order.paymentStatus == PaymentStatus.paid;
    return IdCard(
      onTap: () => context.push(Routes.bill(order.id), extra: order),
      child: Semantics(
        button: true,
        label: context.l10n.orderDetailViewBillSemantics(piecesLabel(order), rupees(order.totalPaise)),
        excludeSemantics: true,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${piecesLabel(order)} · ${rupees(order.totalPaise)}',
                    style: t.title,
                  ),
                  Text(
                    paid
                        ? paidHow(order)
                        // Part paid: say what is paid and what is left, so "Pay ₹60" under a ₹100 total adds up.
                        : order.paidPaise > 0 && order.amountDuePaise > 0
                            ? '${context.l10n.paymentReceiptScreenAmountPaid(rupees(order.paidPaise))} · ${context.l10n.orderDetailAmountDue(rupees(order.amountDuePaise))}' // l10n-ignore: two existing strings joined
                            : itemsSummary(order),
                    style: t.caption.copyWith(color: c.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(context.l10n.orderDetailViewBill, style: t.label.copyWith(color: c.primary)),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.k, this.v);
  final String k;
  final String v;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        k,
        style: context.text.bodyLg.copyWith(color: context.colors.textMuted),
      ),
      const SizedBox(width: IdSpace.s3),
      Flexible(
        child: Text(v, style: context.text.bodyLg, textAlign: TextAlign.end),
      ),
    ],
  );
}

/// A line of explanation inside the footer, directly under the button it explains.
class _FooterNote extends StatelessWidget {
  const _FooterNote(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.caption.copyWith(color: context.colors.textMuted),
    textAlign: TextAlign.center,
  );
}

class _Footer extends StatelessWidget {
  const _Footer({required this.actions, this.caption});

  final List<Widget> actions;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s5,
            IdSpace.s3,
            IdSpace.s5,
            IdSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, a) in actions.indexed) ...[
                if (i > 0) const SizedBox(height: IdSpace.s2),
                a,
              ],
              if (caption != null) ...[
                const SizedBox(height: IdSpace.s2),
                Text(
                  caption!,
                  style: context.text.caption.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.offline, required this.onRetry});
  final bool offline;
  final VoidCallback onRetry;

  @override
  // Scrolls when it doesn't fit (small phones, large text) and is read out when it appears.
  Widget build(BuildContext context) => ListStateView(
        icon: offline ? LucideIcons.wifiOff : LucideIcons.circleAlert,
        tone: StateTone.danger,
        announce: true,
        title: context.l10n.orderDetailLoadFailed,
        body: offline ? context.l10n.orderDetailOffline : context.l10n.orderDetailTryLater,
        action: IdButton.tonal(label: context.l10n.commonTryAgain, icon: LucideIcons.refreshCw, onPressed: onRetry),
      );
}
