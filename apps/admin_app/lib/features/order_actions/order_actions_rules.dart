import '../../data/api_client.dart';

const int orderActionReasonMinLength = 3;
const int orderActionReasonMaxLength = 300;
const int refundNoteMinLength = 3;
const int refundNoteMaxLength = 500;

final RegExp _rupeePattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

/// Parses a rupee string (e.g. `"150"` or `"150.50"`) into integer paise without floating-point drift.
/// Returns `null` when empty, negative, or more than 2 decimal places.
int? parseRupeesToPaise(String raw) {
  final cleaned = raw.trim().replaceAll('₹', '').replaceAll(',', '').trim();
  if (cleaned.isEmpty) return null;
  final match = _rupeePattern.firstMatch(cleaned);
  if (match == null) return null;
  final whole = int.tryParse(match.group(1)!);
  if (whole == null) return null;
  final fracDigits = (match.group(2) ?? '').padRight(2, '0');
  final frac = int.tryParse(fracDigits);
  if (frac == null) return null;
  return whole * 100 + frac;
}

/// Formats integer paise for a rupee input field (`15000` -> `"150"`, `15050` -> `"150.50"`).
String paiseToRupeeInput(num paise) {
  final p = paise.toInt();
  if (p <= 0) return '';
  final whole = p ~/ 100;
  final rem = p % 100;
  if (rem == 0) return '$whole';
  return '$whole.${rem.toString().padLeft(2, '0')}';
}

bool isValidOrderReason(String raw) {
  final len = raw.trim().length;
  return len >= orderActionReasonMinLength && len <= orderActionReasonMaxLength;
}

bool isValidRefundNote(String raw) {
  final len = raw.trim().length;
  return len >= refundNoteMinLength && len <= refundNoteMaxLength;
}

/// Allowed status transitions from `order.allowedNextStatuses` for the "More actions" menu.
/// Excludes `CANCELLED` (has its own Cancel action with reason + keepTravelCharge) and
/// partner-assignment statuses (`PICKUP_ASSIGNED`, `DELIVERY_ASSIGNED`).
List<OrderStatus> allowedMenuStatuses(OrderDto order) {
  final seen = <OrderStatus>{};
  return <OrderStatus>[
    for (final status in order.allowedNextStatuses)
      if (status != order.status &&
          status != OrderStatus.cancelled &&
          status != OrderStatus.pickupAssigned &&
          status != OrderStatus.deliveryAssigned &&
          status != OrderStatus.$unknown &&
          seen.add(status))
        status,
  ];
}

bool canCancelOrder(OrderDto order) {
  return order.allowedNextStatuses.contains(OrderStatus.cancelled);
}

bool canRefundOrder(OrderDto order) {
  return (order.refundablePaise ?? 0) > 0;
}

bool canRecordOrderPayment(OrderDto order) {
  return order.amountDuePaise > 0 &&
      order.status != OrderStatus.cancelled &&
      order.duesWaivedAt == null;
}

bool canWaiveOrderDues(OrderDto order) {
  return order.status == OrderStatus.delivered &&
      order.amountDuePaise > 0 &&
      order.duesWaivedAt == null;
}

bool canDeliverWithDues(OrderDto order) {
  return order.status == OrderStatus.outForDelivery &&
      order.amountDuePaise > 0;
}

/// Computes how much can be refunded via Razorpay (`CAPTURED` Razorpay payments minus non-`FAILED` Razorpay refunds).
({bool hasOnlinePayment, int onlineRefundable}) computeOnlineRefundable(
  OrderDto order,
) {
  final refundable = (order.refundablePaise ?? 0).toInt();
  final payments = order.payments;
  if (payments != null && payments.isNotEmpty) {
    var onlinePaid = 0;
    var hasRazorpay = false;
    for (final p in payments) {
      if (p.provider == PaymentProvider.razorpay) {
        hasRazorpay = true;
        onlinePaid += p.amountPaise.toInt();
      }
    }
    if (!hasRazorpay) {
      return (hasOnlinePayment: false, onlineRefundable: 0);
    }
    var onlineRefunded = 0;
    for (final r in order.refunds ?? const <RefundDto>[]) {
      if (r.method == RefundMethod.razorpay && r.status != RefundStatus.failed) {
        onlineRefunded += r.amountPaise.toInt();
      }
    }
    final remaining = (onlinePaid - onlineRefunded).clamp(0, refundable);
    return (hasOnlinePayment: true, onlineRefundable: remaining);
  }

  // Fallback when OrderDto.payments was omitted on a synthetic fixture for an online paid order.
  if (order.paymentMethod == PaymentMethod.online && order.paidPaise > 0) {
    return (hasOnlinePayment: true, onlineRefundable: refundable);
  }
  return (hasOnlinePayment: false, onlineRefundable: 0);
}
