import '../data/api/export.dart';
import '../l10n/l10n.dart';
import 'order_missed.dart';
import 'order_status.dart';
import 'order_text.dart';
import 'slots.dart';

enum ProgressState { done, current, future }

class TimelineStep {
  const TimelineStep(this.title, this.state, [this.meta]);

  final String title;
  final ProgressState state;
  final String? meta;
}

/// The five customer-facing steps for an order that is still moving: Booked, Picked up, Cleaning,
/// Out for delivery, Delivered. Cancelled orders have no timeline. Once the pickup window has passed with nothing
/// collected ([pickupMissed]), Booked says so and the later steps drop their now-meaningless estimates.
List<TimelineStep> buildTimeline(OrderDto o, {String? today, DateTime? clock}) {
  final step = o.status.timelineStep;
  final now = today ?? istToday(clock);
  final missed = pickupMissed(o, now: clock);
  DateTime? when(OrderStatus s) => o.events?.where((e) => e.toStatus == s).map((e) => e.createdAt).firstOrNull;
  String time(DateTime t) => istDateTimeLabel(t);

  // Checked and ready means the cleaning is finished: show that step done, so it never reads "Cleaning" under a
  // "Checked and ready" header.
  final cleaned = o.status == OrderStatus.readyForDelivery;
  ProgressState state(int n) => n < step || step == 5 || (cleaned && n == 3)
      ? ProgressState.done
      : (n == step ? ProgressState.current : ProgressState.future);

  final partner = (o.status == OrderStatus.outForDelivery ? o.deliveryDriver : null)?.name?.split(' ').first;
  final outAt = when(OrderStatus.outForDelivery);
  final s = appStrings;
  final readyAt = when(OrderStatus.readyForDelivery);

  return [
    TimelineStep(
      s.orderTimelineBooked,
      state(1),
      switch (o.status) {
        _ when missed => s.orderTimelinePickupMissedOn(missedPickupDay(o)),
        OrderStatus.pending => o.dispatchFailedAt != null ? s.orderTimelineLookingSince(time(o.createdAt)) : s.orderTimelineFindingPartner,
        OrderStatus.pickupAssigned => s.orderTimelinePartnerAssigned,
        _ => time(o.createdAt),
      },
    ),
    TimelineStep(
      s.orderTimelinePickedUp,
      state(2),
      step >= 2
          ? [if (o.pickedUpAt != null) time(o.pickedUpAt!), s.orderTimelineCounted(piecesLabel(o))].join(' · ')
          : missed
              ? null
              : '${dayLong(o.pickupDate, today: now)}, ${windowFromLabel(o.pickupSlotLabel)}',
    ),
    // Washing, ironing or dry cleaning. Leaving it (ready for delivery) is the owner's hand check of every piece.
    TimelineStep(
      s.orderTimelineCleaning,
      state(3),
      switch (o.status) {
        OrderStatus.processing => s.orderTimelineBeingCleaned,
        OrderStatus.readyForDelivery => s.orderTimelineCheckedReady,
        _ => step > 3 && readyAt != null ? s.orderTimelineCheckedAt(time(readyAt)) : null,
      },
    ),
    TimelineStep(
      s.orderTimelineOutForDelivery,
      state(4),
      switch (o.status) {
        OrderStatus.deliveryAssigned => s.orderTimelinePartnerAssigned,
        OrderStatus.outForDelivery => outAt == null
            ? s.orderTimelineOnTheWay
            : partner == null
                ? s.orderTimelineYourPartnerLeftAt(time(outAt).split(', ').last)
                : s.orderTimelineNamedPartnerLeftAt(partner, time(outAt).split(', ').last),
        _ => step > 4 && outAt != null ? time(outAt) : null,
      },
    ),
    TimelineStep(
      s.orderTimelineDelivered,
      state(5),
      step == 5 && o.deliveredAt != null
          ? time(o.deliveredAt!)
          : missed
              ? null
              : '${dayLong(o.deliveryDate, today: now)}, ${windowFromLabel(o.deliverySlotLabel)}',
    ),
  ];
}

/// What the customer can do at the stage the order is at.
enum StageAction {
  /// Before pickup: tell the workshop how to treat the clothes.
  careNote,

  /// A new total is waiting for the customer's OK.
  approvePrice,

  /// After delivery: something wrong with an item.
  reportIssue,
}

/// One line on what is happening to the order right now, in the customer's words.
String nowLine(OrderDto o, {DateTime? now}) => switch (o.status) {
      _ when pickupMissed(o, now: now) => appStrings.orderTimelineNowMissed(missedPickupDay(o)),
      OrderStatus.pending => o.dispatchFailedAt != null
          ? appStrings.orderTimelineNowStillFinding
          : appStrings.orderTimelineNowLiningUp,
      OrderStatus.pickupAssigned => appStrings.orderTimelineNowPartnerOnWay,
      OrderStatus.pickedUp => appStrings.orderTimelineNowToWorkshop,
      OrderStatus.processing => appStrings.orderTimelineNowBeingWashed,
      OrderStatus.readyForDelivery => appStrings.orderTimelineNowCheckedPacked,
      OrderStatus.deliveryAssigned => appStrings.orderTimelineNowBringingBack,
      OrderStatus.outForDelivery => appStrings.orderTimelineNowOnWayBack,
      OrderStatus.delivered => appStrings.orderTimelineNowDelivered,
      OrderStatus.cancelled => appStrings.orderTimelineNowCancelled,
      OrderStatus.$unknown => appStrings.orderTimelineNowUpdating,
    };

/// The action that fits where the order is: approving a new price comes first whenever one waits, then a care note
/// before pickup, then reporting a problem after delivery.
StageAction? stageAction(OrderDto o) {
  if (o.adjustments?.any((a) => a.status == AdjustmentStatus.pendingCustomer) ?? false) return StageAction.approvePrice;
  // A missed pickup's next step is a new time (in the hero), not a care note.
  if (pickupMissed(o)) return null;
  if (o.status == OrderStatus.pending || o.status == OrderStatus.pickupAssigned) return StageAction.careNote;
  if (o.status == OrderStatus.delivered) return StageAction.reportIssue;
  return null;
}
