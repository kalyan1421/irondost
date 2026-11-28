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
import '../../design/widgets/alert_sheet.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_sheet.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../basket/basket.dart';
import '../support/support.dart';
import 'cancel_order.dart';
import 'care_note_view.dart';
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
          title: Text('Order', style: context.text.titleLg),
        ),
        body: async.hasError
            ? _LoadFailure(
                offline: ApiFailure.from(async.error!).isConnectivity,
                onRetry: () => ref.invalidate(orderProvider(orderId)),
              )
            : const Center(child: CircularProgressIndicator()),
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

    final sections = <Widget>[
      if (order.adjustments?.isNotEmpty ?? false) PriceApprovalCard(order: order),
      if (missed) _MissedHero(order: order) else _Hero(order: order, delayed: delayed),
      if (order.status == OrderStatus.cancelled)
        ..._cancelledBody(context, order)
      else if (order.status == OrderStatus.delivered)
        ..._deliveredBody(context, ref, order, focusRating: _wantsRating(context))
      else
        ..._activeBody(context, ref, order, delayed: delayed, missed: missed),
      if (hasCareNote(order)) OrderCareNote(order: order),
      IdListGroup(children: [
        // A missed pickup offers a new time in the hero; the row would say it twice.
        if (order.canReschedule && !missed)
          IdListRow(
            icon: LucideIcons.calendarClock,
            label: 'Change pickup time',
            value: changesLeft(order.reschedulesRemaining),
            onTap: () => context.push(Routes.reschedule(order.id), extra: order),
          ),
        IdListRow(
          icon: LucideIcons.messageCircle,
          label: 'Chat on WhatsApp',
          onTap: () {
            final support = Support.of(ref);
            Support.whatsapp(support.phone, context: context, fallback: support, orderNumber: order.orderNumber);
          },
        ),
        if (!beforePickup && order.status != OrderStatus.cancelled)
          IdListRow(icon: LucideIcons.messageSquare, label: 'Report a problem', onTap: () => context.push(Routes.report(order.id))),
        if (!beforePickup)
          IdListRow(icon: LucideIcons.messagesSquare, label: 'Reports for this order', onTap: () => context.push('${Routes.issues}?orderId=${order.id}')),
      ]),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: _back(context),
        title: Text.rich(
          TextSpan(
            text: 'Order ',
            children: [
              TextSpan(
                text: order.orderNumber,
                style: context.text.orderId.copyWith(fontSize: 18),
              ),
            ],
          ),
          style: context.text.titleLg,
        ),
        actions: [
          if (order.status != OrderStatus.delivered &&
              order.status != OrderStatus.cancelled)
            IconButton(
              icon: const Icon(LucideIcons.circleQuestionMark),
              tooltip: 'Get help with this order',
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
    if (finished) {
      return _Footer(
        actions: [
          IdButton(
            label: order.status == OrderStatus.cancelled
                ? 'Book again'
                : 'Book the same again',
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
                ? 'Pay $amount'
                : 'Pay $amount online',
            expand: true,
            onPressed: () => showPayDueSheet(context, order),
          ),
          _FooterNote(dueCaption(order)),
          if (cancel)
            IdButton.outline(
              label: 'Cancel order',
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
            label: 'Cancel order',
            expand: true,
            onPressed: () => cancelOrder(context, order),
          ),
        ],
        caption: 'Free to cancel until your clothes are picked up.',
      );
    }
    return null;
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
      OrderStages(order: order, actionOnly: delayed || missed),
      if (order.intake case final intake?) IntakeReceipt(intake: intake),
      if (partner != null)
        _PartnerRow(
          person: partner,
          role: partnerRole(order),
          caption: partnerCaption(order),
        )
      else if (!delayed && !missed && order.status == OrderStatus.pending)
        // Only while no one has been assigned yet. Later with no partner on record there is nothing to wait for.
        const _PartnerPending(),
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
    return [
      if (showRatingCard(order)) RatingCard(order: order, focus: focusRating),
      DeliveredStage(order: order),
      IdCard(
        child: Column(
          children: [
            if (order.pickedUpAt != null) ...[
              _Line('Picked up', istDateTimeLabel(order.pickedUpAt!)),
              const SizedBox(height: 10),
            ],
            _Line('Count', piecesLabel(order)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    paid ? 'Paid' : 'Payment due',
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
                                : '${rupees(order.amountDuePaise)} due',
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
              RatedLine(rating: rating),
            ],
          ],
        ),
      ),
      if (order.intake case final intake?) IntakeReceipt(intake: intake),
      IdListGroup(
        children: [
          IdListRow(
            icon: LucideIcons.fileText,
            label: 'Items and bill',
            onTap: () => context.push(Routes.bill(order.id), extra: order),
          ),
          IdListRow(
            icon: LucideIcons.circleQuestionMark,
            label: 'Something wrong with an item?',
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
    return [
      if (notice != null && notice.isNotEmpty)
        _Notice(icon: LucideIcons.refreshCw, tone: _NoticeTone.info, text: notice),
      if (paid && hasRecords) RefundList(order: order),
      // Only when money was actually kept: an unpaid order was not charged, whatever staff recorded.
      if (keptTravelPaise(order) > 0)
        _Notice(
          icon: LucideIcons.info,
          tone: _NoticeTone.info,
          text: keepLastWordsTogether('Travel charge kept: partner had already travelled'),
        ),
      IdCard(
        child: Column(
          children: [
            _Line(
              'Was booked for',
              '${dayLong(order.pickupDate)}, ${windowFromLabel(order.pickupSlotLabel)}',
            ),
            const SizedBox(height: 10),
            _Line('Count', piecesLabel(order)),
            const SizedBox(height: 10),
            paid
                ? _Line('Paid', rupees(order.paidPaise))
                : _Line('Amount', '${rupees(order.totalPaise)} · nothing charged'),
            if (keptTravelPaise(order) > 0) ...[
              const SizedBox(height: 10),
              _Line('Kept for travel', rupees(keptTravelPaise(order))),
            ],
          ],
        ),
      ),
    ];
  }
}

/// Who has the clothes right now: the delivery partner once one is assigned, else the pickup partner.
PersonRefDto? partnerFor(OrderDto o) => switch (o.status) {
  OrderStatus.deliveryAssigned ||
  OrderStatus.outForDelivery => o.deliveryDriver ?? o.pickupDriver,
  OrderStatus.pickupAssigned ||
  OrderStatus.pickedUp ||
  OrderStatus.processing ||
  OrderStatus.readyForDelivery => o.pickupDriver,
  _ => null,
};

/// "Delivery partner" once the partner shown is the one bringing the clothes back, else "Pickup partner".
String partnerRole(OrderDto o) {
  final delivering =
      o.status == OrderStatus.deliveryAssigned ||
      o.status == OrderStatus.outForDelivery;
  return delivering && o.deliveryDriver != null
      ? 'Delivery partner'
      : 'Pickup partner';
}

String partnerCaption(OrderDto o) => switch (o.status) {
  OrderStatus.pickupAssigned => 'Coming to pick up your clothes',
  OrderStatus.deliveryAssigned => 'Will bring your clothes back',
  OrderStatus.outForDelivery => 'Bringing your clothes back',
  _ => 'Picked up your clothes',
};

/// Under the Pay button: the other way to settle what is owed. The amount is on the button.
String dueCaption(OrderDto o) {
  if (o.paymentMethod == PaymentMethod.online) {
    return 'Not paid yet. You can also switch to cash on delivery.';
  }
  final delivering =
      o.status == OrderStatus.deliveryAssigned ||
      o.status == OrderStatus.outForDelivery;
  final first = o.deliveryDriver?.name?.split(' ').first;
  return delivering && first != null
      ? 'Or pay $first in cash at the door.'
      : 'Or pay the partner in cash when your clothes come back.';
}

/// Opens the cancel sheet, and says so when the order was cancelled.
Future<void> cancelOrder(BuildContext context, OrderDto order) async {
  final messenger = ScaffoldMessenger.of(context);
  final done = await showCancelSheet(context, order);
  if (done) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Order ${order.orderNumber} cancelled')),
      );
  }
}

/// Puts the order's items in the basket and opens it. Asks first if the basket already holds something.
Future<void> bookAgain(
  BuildContext context,
  WidgetRef ref,
  OrderDto order,
) async {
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
      title: 'Replace your basket?',
      body: 'Your basket already has items. This order\'s items will take their place.',
      primaryLabel: 'Replace',
      secondaryLabel: 'Cancel',
      tone: StateTone.primary,
      barrierDismissible: true,
    );
    if (replace != true || !context.mounted) return;
  }
  ref.read(basketProvider.notifier).replaceWith(lines);
  if (context.mounted) context.go(Routes.basket);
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
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Need help with this order?', style: t.titleLg),
          ),
          const SizedBox(height: IdSpace.s1),
          Text(
            'Mention ${order.orderNumber} and we\'ll find it straight away.',
            style: t.body.copyWith(color: context.colors.textMuted),
          ),
          const SizedBox(height: IdSpace.s4),
          IdButton(
            label: 'Chat on WhatsApp',
            icon: LucideIcons.messageCircle,
            expand: true,
            onPressed: () => Support.whatsapp(support.phone, context: context, fallback: support, orderNumber: order.orderNumber),
          ),
          const SizedBox(height: IdSpace.s2),
          IdButton.outline(
            label: 'Call ${IndianPhone.display(support.phone)}',
            icon: LucideIcons.phone,
            expand: true,
            onPressed: () => Support.dial(support.phone, context: context, fallback: support),
          ),
          if (support.email != null) ...[
            const SizedBox(height: IdSpace.s2),
            IdButton.outline(
              label: 'Email ${support.email}',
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
                        child: Text('Delivered', style: t.headline),
                      ),
                      if (when != null)
                        Text(
                          [when, if (by != null) 'by $by'].join(' · '),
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
            Container(
              constraints: const BoxConstraints(minHeight: 28),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(IdRadius.full),
              ),
              child: Text(
                'Cancelled',
                style: t.labelSm.copyWith(color: c.textMuted),
              ),
            ),
            const SizedBox(height: 6),
            Semantics(
              header: true,
              child: Text(
                keepLastWordsTogether(
                  byStaff
                      ? 'This order was cancelled'
                      : 'You cancelled this order',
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
    final title = delayed ? 'Pickup running late' : order.status.customerLabel;
    final body = missed
        ? 'Delivery estimate missed: ${dayLong(order.deliveryDate)}, ${windowFromLabel(order.deliverySlotLabel)}. Contact support for an update.'
        : switch (order.status) {
            OrderStatus.pending || OrderStatus.pickupAssigned =>
              delayed
                  ? 'Window ${dayPhrase(order.pickupDate, today: today)}, ${windowFromLabel(order.pickupSlotLabel)}'
                  : 'Pickup ${dayPhrase(order.pickupDate, today: today)}, ${windowFromLabel(order.pickupSlotLabel)}',
            OrderStatus.deliveryAssigned || OrderStatus.outForDelivery =>
              'Arriving ${dayPhrase(order.deliveryDate, today: today)}, ${windowFromLabel(order.deliverySlotLabel)}',
            _ =>
              'Back by ${dayLong(order.deliveryDate, today: today)}, ${windowFromLabel(order.deliverySlotLabel)}',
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
                'Step $step of 5',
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
      label: 'Call us',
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
    final by = day == 'today' || day == 'tomorrow' ? '$end $day' : '$end on $day';
    return _Notice(
      icon: LucideIcons.clock,
      tone: _NoticeTone.warning,
      text: keepWindowTogether(
        "All our partners nearby are busy. We're still trying and will call you if we can't make it by $by.",
      ),
      actions: [
        IdButton.outline(
          label: 'Call us',
          onPressed: () => Support.dial(support.phone, context: context, fallback: support),
        ),
        IdButton.text(
          label: 'Cancel order',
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
                        child: Text(keepLastWordsTogether('We missed your pickup'), style: t.titleLg.copyWith(color: c.text)),
                      ),
                      Text(
                        keepWindowTogether('on ${missedPickupDay(order)}, ${windowFromLabel(order.pickupSlotLabel)}'),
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
                ? "Sorry, no partner reached you in time. Pick a new time and we'll come then."
                : "Sorry, no partner reached you in time. Message or call us and we'll sort it out.",
            style: t.body.copyWith(color: c.text),
          ),
          const SizedBox(height: IdSpace.s4),
          if (order.canReschedule) ...[
            IdButton(
              label: 'Pick a new time',
              icon: LucideIcons.calendarClock,
              expand: true,
              onPressed: () => context.push(Routes.reschedule(order.id), extra: order),
            ),
            const SizedBox(height: IdSpace.s2),
          ],
          if (canCancel(order)) ...[
            IdButton.outline(
              label: paid ? 'Cancel and refund ${rupees(order.paidPaise)}' : 'Cancel order',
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
                label: 'WhatsApp us',
                icon: LucideIcons.messageCircle,
                onPressed: () => Support.whatsapp(support.phone, context: context, fallback: support, orderNumber: order.orderNumber),
              ),
              IdButton.text(
                label: 'Call us',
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

/// The partner card before anyone has accepted. Same shape as [_PartnerRow], so the screen does not
/// jump when a name and a call button replace it.
class _PartnerPending extends StatelessWidget {
  const _PartnerPending();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return IdCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surfaceSoft,
              shape: BoxShape.circle,
            ),
            child: ExcludeSemantics(
              child: Icon(
                LucideIcons.user,
                size: IdSize.iconMd,
                color: c.textMuted,
              ),
            ),
          ),
          const SizedBox(width: IdSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your partner', style: t.title),
                Text(
                  "You'll see your partner's name and number here once they accept.",
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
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
    final name = person.name ?? 'Your partner';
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
            tooltip: 'Call $first',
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
        label: 'View bill. ${piecesLabel(order)}, ${rupees(order.totalPaise)}',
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
                    paid ? paidHow(order) : itemsSummary(order),
                    style: t.caption.copyWith(color: c.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text('View bill', style: t.label.copyWith(color: c.primary)),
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
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(IdSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              offline ? LucideIcons.wifiOff : LucideIcons.circleAlert,
              size: 32,
              color: c.danger,
            ),
            const SizedBox(height: IdSpace.s4),
            Text("Couldn't load this order", style: t.titleLg),
            const SizedBox(height: IdSpace.s2),
            Text(
              offline
                  ? "You're offline. Check your connection and try again."
                  : 'Please try again in a moment.',
              style: t.body.copyWith(color: c.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: IdSpace.s4),
            IdButton.tonal(
              label: 'Try again',
              icon: LucideIcons.refreshCw,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
