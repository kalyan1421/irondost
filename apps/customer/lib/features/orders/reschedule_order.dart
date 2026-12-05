import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/slots.dart';
import '../../core/uuid.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_sheet.dart';
import '../../design/widgets/state_view.dart';
import '../../l10n/l10n.dart';
import '../schedule/schedule.dart';
import '../schedule/schedule_screen.dart';
import '../support/support.dart';
import 'order_repository.dart';
import 'orders_list.dart';

/// "2 changes left", for the row on the order and the line on the screen.
String changesLeft(num remaining) => appStrings.rescheduleOrderChangesLeft(remaining.toInt());

/// Why a time change did not go through, in words for the customer.
String rescheduleFailureText(ApiFailure e) {
  final l10n = appStrings;
  if (e.isConnectivity) return l10n.rescheduleOrderErrorOffline;
  switch (e.code) {
    case 'RESCHEDULE_NOT_ALLOWED':
      return l10n.rescheduleOrderErrorNotAllowed;
    case 'RESCHEDULE_LIMIT':
      return l10n.rescheduleOrderErrorLimit;
    case 'RESCHEDULE_UNCHANGED':
      return l10n.rescheduleOrderErrorUnchanged;
  }
  return l10n.rescheduleOrderErrorGeneric;
}

/// The API refused a time: closed, too far ahead, or too soon after the pickup. The windows on screen are out of date.
bool rescheduleTimeRefused(ApiFailure e) => switch (e.code) {
  'PICKUP_SLOT_CLOSED' || 'PICKUP_TOO_FAR_AHEAD' || 'DELIVERY_TOO_SOON' || 'DELIVERY_TOO_FAR_AHEAD' || 'INVALID_DATE' => true,
  _ => false,
};

/// The pickup window the customer chose filled up while they were deciding: the windows on screen are out of date.
bool rescheduleSlotFull(ApiFailure e) => e.code == 'SLOT_FULL';

/// How a confirmation ended.
enum _Outcome { done, timesRefused, slotFull, failed }

/// "Change pickup time": the booking's own picker, starting on this order's windows. Nothing changes until the
/// customer has reviewed the change and confirmed it. Shows [initial] (from the order screen) at once.
class RescheduleScreen extends ConsumerStatefulWidget {
  const RescheduleScreen({super.key, required this.orderId, this.initial});

  final String orderId;
  final OrderDto? initial;

  @override
  ConsumerState<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends ConsumerState<RescheduleScreen> {
  /// The change the current idempotency key belongs to. Asking again for the same change reuses the key, so a
  /// timeout that hid a successful change can never use up a second one.
  String? _signature;
  String? _key;

  RescheduleStart _startOf(OrderDto o) => (
    orderId: o.id,
    pickup: (date: o.pickupDate, slot: o.pickupSlot),
    delivery: (date: o.deliveryDate, slot: o.deliverySlot),
  );

  Future<void> _review(OrderDto order, RescheduleStart start, Schedule schedule) async {
    final pickup = schedule.pickup!;
    final delivery = schedule.delivery!;
    final signature = '${order.id}|${pickup.date}|${pickup.slot.toJson()}|${delivery.date}|${delivery.slot.toJson()}';
    if (signature != _signature) {
      _signature = signature;
      _key = newUuid();
    }
    final key = _key!;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final outcome = await showIdSheet<_Outcome>(
      context,
      builder: (_) => _ConfirmSheet(order: order, start: start, pickup: pickup, delivery: delivery, today: schedule.today, idempotencyKey: key),
    );
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case _Outcome.done:
        _signature = null;
        _key = null;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(slotKey(pickup) == start.pickup ? l10n.rescheduleOrderDeliveryChanged : l10n.rescheduleOrderPickupChanged)));
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(Routes.order(order.id));
        }
      case _Outcome.timesRefused:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.rescheduleOrderTimeRefused)));
      case _Outcome.slotFull:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.rescheduleOrderSlotFull)));
      case _Outcome.failed:
        // The key was refused for another change: start a new attempt.
        _signature = null;
        _key = null;
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go(Routes.order(widget.orderId));

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(orderProvider(widget.orderId));
    final order = async.value ?? widget.initial;
    final appBar = AppBar(
      leading: BackButton(onPressed: _back),
      title: Text(context.l10n.rescheduleOrderTitle, style: context.text.titleLg),
    );

    if (order == null) {
      return Scaffold(
        appBar: appBar,
        body: async.hasError
            ? ScheduleLoadFailure(offline: ApiFailure.from(async.error!).isConnectivity, onRetry: () => ref.invalidate(orderProvider(widget.orderId)))
            : const ScheduleLoading(),
      );
    }
    if (!order.canReschedule) return Scaffold(appBar: appBar, body: _Closed(order: order, onBack: _back));

    final start = _startOf(order);
    final schedule = ref.watch(rescheduleScheduleProvider(start));
    final current = schedule.value;
    final changed = current != null && current.isComplete && (slotKey(current.pickup!) != start.pickup || slotKey(current.delivery!) != start.delivery);

    return Scaffold(
      appBar: appBar,
      body: schedule.when(
        loading: () => const ScheduleLoading(),
        error: (e, _) => ScheduleLoadFailure(offline: ApiFailure.from(e).isConnectivity, onRetry: () => ref.invalidate(pickupSlotsProvider)),
        data: (sch) => sch.isEmpty
            ? const ScheduleNothingOpen()
            : SchedulePicker(
                schedule: sch,
                picks: ref.read(rescheduleChoiceProvider(start).notifier),
                onChangeDelivery: () => showDeliverySheet(
                  context,
                  source: rescheduleScheduleProvider(start),
                  picks: ref.read(rescheduleChoiceProvider(start).notifier),
                  turnaroundHours: order.turnaroundHours?.toInt(),
                ),
                before: [_Current(order: order, today: sch.today)],
                afterDelivery: [if (sch.pickup != null) _DeliveryNote(schedule: sch, start: start)],
              ),
      ),
      bottomNavigationBar: _Footer(enabled: changed, onReview: changed ? () => _review(order, start, current) : null),
    );
  }
}

/// What the order has now, and how many changes are left.
class _Current extends StatelessWidget {
  const _Current({required this.order, required this.today});
  final OrderDto order;
  final String? today;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l10n = context.l10n;
    String when(String date, String label) => keepWindowTogether('${dayLong(date, today: today)}, ${windowFromLabel(label)}');
    return Padding(
      padding: const EdgeInsets.only(bottom: IdSpace.s5),
      child: Semantics(
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.rescheduleOrderBookedFor, style: t.caption.copyWith(color: c.textMuted)),
            Text(l10n.rescheduleOrderCurrentPickup(when(order.pickupDate, order.pickupSlotLabel)), style: t.title),
            Text(l10n.rescheduleOrderCurrentDelivery(when(order.deliveryDate, order.deliverySlotLabel)), style: t.bodyLg),
            const SizedBox(height: IdSpace.s1),
            Text(
              l10n.rescheduleOrderTimesLeft(order.reschedulesRemaining.toInt()),
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Under the delivery card: what happened to the delivery when the pickup moved.
class _DeliveryNote extends StatelessWidget {
  const _DeliveryNote({required this.schedule, required this.start});
  final Schedule schedule;
  final RescheduleStart start;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final delivery = schedule.delivery;
    final pickupMoved = slotKey(schedule.pickup!) != start.pickup;
    if (delivery == null || !pickupMoved) return const SizedBox.shrink();
    final kept = slotKey(delivery) == start.delivery;
    return Padding(
      padding: const EdgeInsets.only(top: IdSpace.s3),
      child: Semantics(
        liveRegion: true,
        child: kept
            ? Text(context.l10n.rescheduleOrderDeliveryKept, style: t.caption.copyWith(color: c.textMuted))
            : Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(IdRadius.md)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.info, size: IdSize.iconMd, color: c.onPrimarySoft),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        keepWindowTogether(context.l10n.rescheduleOrderDeliveryMoved(slotSummary(delivery, today: schedule.today))),
                        style: t.body,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.enabled, required this.onReview});
  final bool enabled;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(IdSpace.s5, IdSpace.s3, IdSpace.s5, IdSpace.s3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IdButton(label: context.l10n.rescheduleOrderReview, expand: true, onPressed: onReview),
              if (!enabled) ...[
                const SizedBox(height: IdSpace.s2),
                Text(
                  context.l10n.rescheduleOrderPickDifferent,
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

/// The order cannot be moved (any more): why, and who to call.
class _Closed extends ConsumerWidget {
  const _Closed({required this.order, required this.onBack});
  final OrderDto order;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final support = Support.of(ref);
    final l10n = context.l10n;
    final used = order.reschedulesRemaining <= 0;
    final started = switch (order.status) {
      OrderStatus.pending || OrderStatus.pickupAssigned => false,
      _ => true,
    };
    final (title, body) = started
        ? (l10n.rescheduleOrderStartedTitle, l10n.rescheduleOrderStartedBody)
        : used
        ? (l10n.rescheduleOrderUsedTitle, l10n.rescheduleOrderUsedBody(order.rescheduleCount.toInt()))
        : (l10n.rescheduleOrderClosedTitle, l10n.rescheduleOrderClosedBody);
    return StateView(
      icon: LucideIcons.calendarClock,
      title: title,
      body: body,
      primary: IdButton(
        label: l10n.rescheduleOrderCallUs,
        icon: LucideIcons.phone,
        onPressed: () => Support.dial(support.phone, context: context, fallback: support),
      ),
      secondary: IdButton.text(label: l10n.rescheduleOrderBackToOrder, onPressed: onBack),
    );
  }
}

/// "Change your pickup time?": the change in full, then Confirm. Resolves with how it ended.
class _ConfirmSheet extends ConsumerStatefulWidget {
  const _ConfirmSheet({
    required this.order,
    required this.start,
    required this.pickup,
    required this.delivery,
    required this.today,
    required this.idempotencyKey,
  });

  final OrderDto order;
  final RescheduleStart start;
  final SlotOptionDto pickup;
  final SlotOptionDto delivery;
  final String? today;
  final String idempotencyKey;

  @override
  ConsumerState<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends ConsumerState<_ConfirmSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final o = widget.order;
    final dto = RescheduleOrderDto(
      pickupDate: widget.pickup.date,
      pickupSlot: widget.pickup.slot,
      deliveryDate: widget.delivery.date,
      deliverySlot: widget.delivery.slot,
    );
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await container.read(orderRepositoryProvider).reschedule(o.id, dto, idempotencyKey: widget.idempotencyKey);
      container.invalidate(orderProvider(o.id));
      refreshOrdersIn(container);
      // The order screen is behind this one: have the new time ready, so it never shows the old one for a moment.
      await container.read(orderProvider(o.id).future).then((_) {}, onError: (_) {});
      if (mounted) Navigator.pop(context, _Outcome.done);
    } on ApiFailure catch (e) {
      if (rescheduleTimeRefused(e)) {
        container.invalidate(pickupSlotsProvider);
        if (mounted) Navigator.pop(context, _Outcome.timesRefused);
        return;
      }
      if (rescheduleSlotFull(e)) {
        // Back to the picker with fresh windows: the full one now shows as Full. Nothing was changed or used up.
        container.invalidate(pickupSlotsProvider);
        if (mounted) Navigator.pop(context, _Outcome.slotFull);
        return;
      }
      if (e.code == 'IDEMPOTENCY_KEY_REUSED' && mounted) {
        Navigator.pop(context, _Outcome.failed);
        return;
      }
      // The order moved on (picked up, or the last change was used elsewhere): show it as it is now.
      if (e.code == 'RESCHEDULE_NOT_ALLOWED' || e.code == 'RESCHEDULE_LIMIT') {
        container.invalidate(orderProvider(o.id));
        refreshOrdersIn(container);
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = rescheduleFailureText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final o = widget.order;
    final l10n = context.l10n;
    final pickupMoved = slotKey(widget.pickup) != widget.start.pickup;
    final deliveryMoved = slotKey(widget.delivery) != widget.start.delivery;
    final left = o.reschedulesRemaining.toInt() - 1;
    final assigned = o.status == OrderStatus.pickupAssigned && pickupMoved;

    String was(String date, String label) => '${dayLong(date, today: widget.today)}, ${windowFromLabel(label)}';
    String now(SlotOptionDto s) => slotSummary(s, today: widget.today);

    Widget change(String label, String from, String to) => Padding(
      padding: const EdgeInsets.only(bottom: IdSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.caption.copyWith(color: c.textMuted)),
          Text(keepWindowTogether(to), style: t.title),
          Text(keepWindowTogether(l10n.rescheduleOrderWas(from)), style: t.body.copyWith(color: c.textMuted)),
        ],
      ),
    );

    return PopScope(
      canPop: !_busy,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(pickupMoved ? l10n.rescheduleOrderConfirmPickupTitle : l10n.rescheduleOrderConfirmDeliveryTitle, style: t.titleLg),
          ),
          const SizedBox(height: IdSpace.s1),
          Text(l10n.rescheduleOrderPricesSame, style: t.bodyLg.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s4),
          if (pickupMoved) change(l10n.rescheduleOrderPickup, was(o.pickupDate, o.pickupSlotLabel), now(widget.pickup)),
          if (deliveryMoved)
            change(l10n.rescheduleOrderDelivery, was(o.deliveryDate, o.deliverySlotLabel), now(widget.delivery))
          else if (pickupMoved)
            Padding(
              padding: const EdgeInsets.only(bottom: IdSpace.s3),
              child: Text(keepWindowTogether(l10n.rescheduleOrderDeliveryStays(now(widget.delivery))), style: t.body.copyWith(color: c.textMuted)),
            ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(IdRadius.md)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.info, size: IdSize.iconMd, color: c.onPrimarySoft),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (assigned) ...[
                        Text(l10n.rescheduleOrderPartnerAssigned, style: t.body),
                        const SizedBox(height: IdSpace.s2),
                      ],
                      Text(
                        left <= 0 ? l10n.rescheduleOrderLastChange : l10n.rescheduleOrderChangesAfter(left),
                        style: t.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: IdSpace.s3),
            Semantics(
              liveRegion: true,
              child: Text(_error!, style: t.body.copyWith(color: c.danger)),
            ),
          ],
          const SizedBox(height: IdSpace.s4),
          IdButton(label: l10n.rescheduleOrderConfirm, expand: true, loading: _busy, onPressed: _confirm),
          const SizedBox(height: IdSpace.s2),
          IdButton.outline(label: l10n.rescheduleOrderKeepCurrent, expand: true, onPressed: _busy ? null : () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
