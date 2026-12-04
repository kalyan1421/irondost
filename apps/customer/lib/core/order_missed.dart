import '../data/api/exports.dart';
import '../l10n/l10n.dart';
import 'order_status.dart';
import 'slots.dart';

/// The clock that order wording reads ("missed", "late"). The app uses the phone's clock; tests pin it
/// (see `test/flutter_test_config.dart`) so fixture orders booked for a fixed day stay current.
DateTime Function() orderClock = DateTime.now;

/// The end of the order's pickup window, as an instant. The window label is IST, e.g. `11:00–16:00`.
/// Null when the label cannot be read.
DateTime? pickupWindowEnd(OrderDto o) {
  final times = RegExp(r'(\d{1,2}):(\d{2})').allMatches(o.pickupSlotLabel).toList();
  final match = times.length < 2 ? null : times.last;
  final day = DateTime.tryParse(o.pickupDate);
  if (match == null || day == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  // IST is UTC+5:30, so the window's end in UTC is 5½ hours earlier.
  return DateTime.utc(day.year, day.month, day.day, hour, minute).subtract(const Duration(hours: 5, minutes: 30));
}

/// The pickup window has ended and the clothes were never collected: a missed pickup, not a late one.
bool pickupMissed(OrderDto o, {DateTime? now}) {
  if (o.status != OrderStatus.pending && o.status != OrderStatus.pickupAssigned) return false;
  final end = pickupWindowEnd(o);
  return end != null && (now ?? orderClock()).toUtc().isAfter(end);
}

/// "Wed 4 Nov": the day of the pickup that was missed.
String missedPickupDay(OrderDto o) => dayLong(o.pickupDate);

/// The order's status in the customer's words, with a missed pickup named as such: "Missed pickup", else
/// [OrderStatusCopy.customerLabel] ("Booked", "Being cleaned"…).
String orderStatusLabel(OrderDto o, {DateTime? now}) => pickupMissed(o, now: now) ? appStrings.orderMissedLabel : o.status.customerLabel;

/// The tone for [orderStatusLabel]: a missed pickup is a warning, everything else keeps its status tone.
StatusTone orderStatusTone(OrderDto o, {DateTime? now}) => pickupMissed(o, now: now) ? StatusTone.warning : o.status.tone;

/// The headline for an active order on a summary card (Home): "Missed pickup · pick a new time" once the pickup window
/// has passed with nothing collected, else the status ("Booked", "Out for delivery"…).
String activeOrderHeadline(OrderDto o, {DateTime? now}) {
  if (!pickupMissed(o, now: now)) return o.status.customerLabel;
  return o.canReschedule ? appStrings.orderMissedHeadlinePickNewTime : appStrings.orderMissedHeadlineContactUs;
}

/// The action on an active order's summary card: "Pick a new time" for a missed pickup that can be moved
/// (open `Routes.reschedule`), else "Track" (open the order).
String activeOrderActionLabel(OrderDto o, {DateTime? now}) =>
    pickupMissed(o, now: now) && o.canReschedule ? appStrings.orderMissedPickNewTime : appStrings.orderMissedTrack;
