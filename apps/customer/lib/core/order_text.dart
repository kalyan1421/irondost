import '../data/api/export.dart';
import '../l10n/l10n.dart';
import 'money.dart';
import 'slots.dart';
import 'quantities.dart';

/// "Shirt / T-shirt ×10 · Trousers / Jeans ×4 · Saree ×1": what is in an order, on one or two lines.
String itemsSummary(OrderDto order) =>
    [for (final i in order.items) i.unit == ItemUnit.piece ? '${i.name} ×${i.quantity.toInt()}' : '${i.name} · ${quantitySummary([(i.unit, i.quantity)])}']
        .join(' · ');

/// "6 items · Bedsheet, Dupatta +4": the count, then the first two things by name, for a one-line summary on a card.
/// Sizes in brackets ("Bedsheet (single)") are left to the bill.
String itemsBrief(OrderDto order) {
  final names = [for (final i in order.items) i.name.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim()];
  if (names.isEmpty) return piecesLabel(order);
  final more = names.length - 2;
  return '${piecesLabel(order)} · ${names.take(2).join(', ')}${more > 0 ? ' +$more' : ''}'; // l10n-ignore: separators around item names
}

int pieceCount(OrderDto order) =>
    order.items.fold<num>(0, (a, i) => a + i.quantity).toInt();

/// "17 items".
String piecesLabel(OrderDto order) => quantitySummary(order.items.map((i) => (i.unit, i.quantity)));

/// Whether the customer can still pay: unpaid, not cancelled, and either online (the payment never finished)
/// or past pickup (cash is due at delivery, or can be paid online now).
bool canPayNow(OrderDto o) {
  if (o.adjustments?.any((a) => a.status == AdjustmentStatus.pendingCustomer) ?? false) return false;
  if (o.status == OrderStatus.cancelled || o.amountDuePaise <= 0) return false;
  if (o.paymentMethod == PaymentMethod.online) return true;
  return o.paidPaise > 0 || o.status.index >= OrderStatus.pickedUp.index;
}

/// The booking's payment choice is not evidence of how money was actually received.
String paidHow(OrderDto o) {
  final payments = o.payments ?? const <OrderPaymentDto>[];
  final cash = payments.any((p) => p.provider == PaymentProvider.cash);
  final online = payments.any((p) => p.provider == PaymentProvider.razorpay);
  final upi = payments.any((p) => p.provider == PaymentProvider.upiShop);
  if (upi && !cash && !online) return appStrings.orderTextPaidByUpi;
  if (upi) return appStrings.orderTextPaymentReceived;
  if (cash && online) return appStrings.orderTextPaidOnlineAndCash;
  if (cash) return appStrings.orderTextPaidInCash;
  if (online) return appStrings.orderTextPaidOnline;
  return appStrings.orderTextPaymentReceived;
}

num completedRefundPaise(OrderDto o) => (o.refunds ?? const <RefundDto>[])
    .where((r) => r.status == RefundStatus.processed).fold<num>(0, (n, r) => n + r.amountPaise);

num pendingRefundPaise(OrderDto o) {
  if (o.refunds == null) return o.refundedPaise; // Older servers only expose the reserved total; never call it completed.
  return o.refunds!.where((r) => r.status == RefundStatus.pending).fold<num>(0, (n, r) => n + r.amountPaise);
}

String refundMethod(RefundMethod method) => switch (method) {
  RefundMethod.razorpay => appStrings.orderTextRefundMethodOnline,
  RefundMethod.cash => appStrings.orderTextRefundMethodCash,
  RefundMethod.bankTransfer => appStrings.orderTextRefundMethodBank,
  RefundMethod.$unknown => appStrings.orderTextRefundMethodOther,
};

String refundState(RefundStatus status) => switch (status) {
  RefundStatus.pending => appStrings.orderTextRefundPending,
  RefundStatus.processed => appStrings.orderTextRefundCompleted,
  RefundStatus.failed => appStrings.orderTextRefundFailed,
  RefundStatus.$unknown => appStrings.orderTextRefundUnknown,
};

/// The travel charge staff kept because the partner had already travelled: not refunded, so no refund accounts for it.
/// Never more than was paid.
num keptTravelPaise(OrderDto o) => o.travelChargeKept ? (o.deliveryFeePaise < o.paidPaise ? o.deliveryFeePaise : o.paidPaise) : 0;

/// Money paid that no refund, pending or completed, accounts for (the kept travel charge is not owed back).
num unaccountedRefundPaise(OrderDto o) =>
    (o.paidPaise - completedRefundPaise(o) - pendingRefundPaise(o) - keptTravelPaise(o)).clamp(0, o.paidPaise);

/// The one thing refund rows cannot say: paid money with no refund behind it. Null when every rupee is accounted for.
String? refundGapNote(OrderDto o) {
  final gap = unaccountedRefundPaise(o);
  return gap > 0 ? appStrings.orderTextRefundGap(rupees(gap)) : null;
}

String refundSummary(OrderDto o) {
  final completed = completedRefundPaise(o);
  final pending = pendingRefundPaise(o);
  return [
    if (completed > 0) appStrings.orderTextRefundedSentence(rupees(completed)),
    if (pending > 0) appStrings.orderTextRefundPendingSentence(rupees(pending)),
    ?refundGapNote(o),
  ].join(' ');
}

/// What happened to the money on a finished order: "Paid online", "Paid in cash", "Nothing charged", "₹120 refunded".
String settledNote(OrderDto o) {
  if (o.status == OrderStatus.cancelled) {
    if (o.paidPaise <= 0) return appStrings.orderTextNothingCharged;
    final owed = o.paidPaise - keptTravelPaise(o);
    if (owed <= 0) return appStrings.orderTextTravelChargeKept;
    return completedRefundPaise(o) >= owed
        ? appStrings.orderTextRefunded(rupees(completedRefundPaise(o)))
        : appStrings.orderTextRefundPendingShort;
  }
  if (o.paymentStatus == PaymentStatus.paid) return paidHow(o);
  return o.amountDuePaise > 0 ? appStrings.orderTextDue(rupees(o.amountDuePaise)) : appStrings.orderTextPaid;
}

/// Presentation only: identifies an elapsed delivery window without changing dispatch state.
bool deliveryEstimateMissed(OrderDto order, {DateTime? now}) {
  if (order.status == OrderStatus.pending || order.status == OrderStatus.pickupAssigned || order.status == OrderStatus.delivered ||
      order.status == OrderStatus.cancelled) {
    return false;
  }
  final current = now ?? DateTime.now();
  final match = RegExp(r'^\d{1,2}:\d{2}\s*[–-]\s*(\d{1,2}):(\d{2})$')
      .firstMatch(order.deliverySlotLabel.trim());
  if (match == null) return order.deliveryDate.compareTo(istToday(current)) < 0;
  final date = DateTime.tryParse('${order.deliveryDate}T00:00:00Z');
  if (date == null) return false;
  final end = date
      .add(Duration(hours: int.parse(match[1]!), minutes: int.parse(match[2]!)))
      .subtract(const Duration(hours: 5, minutes: 30));
  return !current.toUtc().isBefore(end);
}
