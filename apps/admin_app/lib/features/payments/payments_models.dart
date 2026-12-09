import 'package:flutter/foundation.dart';

import '../../data/api/export.dart';
import '../../design/widgets/status_chip.dart';
import '../../l10n/l10n.dart';

const int paymentsLedgerPageSize = 25;
const int maxMixRangeDays = 180;

/// Immutable filter state for the Payments ledger (`/more/payments`).
@immutable
class PaymentsLedgerFilter {
  const PaymentsLedgerFilter({
    this.kind,
    this.status,
    this.method,
    this.from = '',
    this.to = '',
    this.search = '',
  });

  final LedgerKind? kind;
  final LedgerStatusFilter? status;
  final LedgerMethod? method;
  final String from;
  final String to;
  final String search;

  bool get hasDateFilter => from.isNotEmpty || to.isNotEmpty;

  bool get isNeedsAttention => status == LedgerStatusFilter.problem;

  bool get isFiltered =>
      kind != null ||
      status != null ||
      method != null ||
      hasDateFilter ||
      search.trim().isNotEmpty;

  PaymentsLedgerFilter withSearch(String nextSearch) {
    return PaymentsLedgerFilter(
      kind: kind,
      status: status,
      method: method,
      from: from,
      to: to,
      search: nextSearch.trim(),
    );
  }

  PaymentsLedgerFilter toggleNeedsAttention() {
    return PaymentsLedgerFilter(
      kind: kind,
      status: isNeedsAttention ? null : LedgerStatusFilter.problem,
      method: method,
      from: from,
      to: to,
      search: search,
    );
  }

  PaymentsLedgerFilter selectKind(LedgerKind? nextKind) {
    return PaymentsLedgerFilter(
      kind: nextKind,
      status: status,
      method: method,
      from: from,
      to: to,
      search: search,
    );
  }

  PaymentsLedgerFilter selectStatus(LedgerStatusFilter? nextStatus) {
    return PaymentsLedgerFilter(
      kind: kind,
      status: nextStatus,
      method: method,
      from: from,
      to: to,
      search: search,
    );
  }

  PaymentsLedgerFilter selectMethod(LedgerMethod? nextMethod) {
    return PaymentsLedgerFilter(
      kind: kind,
      status: status,
      method: nextMethod,
      from: from,
      to: to,
      search: search,
    );
  }

  PaymentsLedgerFilter setDateRange({
    required String nextFrom,
    required String nextTo,
  }) {
    return PaymentsLedgerFilter(
      kind: kind,
      status: status,
      method: method,
      from: nextFrom.trim(),
      to: nextTo.trim(),
      search: search,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PaymentsLedgerFilter &&
            other.kind == kind &&
            other.status == status &&
            other.method == method &&
            other.from == from &&
            other.to == to &&
            other.search == search);
  }

  @override
  int get hashCode => Object.hash(kind, status, method, from, to, search);
}

/// Immutable IST date range (`YYYY-MM-DD`) for `/more/payments/mix`.
@immutable
class PaymentDateRange {
  const PaymentDateRange({required this.from, required this.to});

  final String from;
  final String to;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PaymentDateRange && other.from == from && other.to == to);
  }

  @override
  int get hashCode => Object.hash(from, to);
}

/// Adds [days] (may be negative) to a `YYYY-MM-DD` calendar date using noon UTC.
String addIsoDays(String isoDate, int days) {
  final parsed = DateTime.tryParse('${isoDate}T12:00:00Z');
  if (parsed == null) return isoDate;
  final shifted = parsed.add(Duration(days: days));
  final y = shifted.year.toString().padLeft(4, '0');
  final m = shifted.month.toString().padLeft(2, '0');
  final d = shifted.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Number of calendar days from [from] to [to], inclusive.
int spanIsoDays(String from, String to) {
  final start = DateTime.tryParse('${from}T12:00:00Z');
  final end = DateTime.tryParse('${to}T12:00:00Z');
  if (start == null || end == null) return 0;
  return end.difference(start).inDays + 1;
}

/// Last [days] IST days ending on [todayIso] (`from = today - (days - 1)`, `to = today`).
PaymentDateRange presetDateRange(String todayIso, int days) {
  return PaymentDateRange(
    from: addIsoDays(todayIso, -(days - 1)),
    to: todayIso,
  );
}

/// Returns an error string when [from]..[to] is invalid, or `null` when valid.
String? validateMixDateRange(
  String from,
  String to,
  AppLocalizations l10n,
) {
  if (from.compareTo(to) > 0) {
    return l10n.paymentMixRangeOrderError;
  }
  if (spanIsoDays(from, to) > maxMixRangeDays) {
    return l10n.paymentMixRangeTooLongError;
  }
  return null;
}

String ledgerKindFilterLabel(LedgerKind kind, AppLocalizations l10n) {
  return switch (kind) {
    LedgerKind.payment => l10n.paymentsKindPayments,
    LedgerKind.refund || LedgerKind.$unknown => l10n.paymentsKindRefunds,
  };
}

String ledgerStatusFilterLabel(
  LedgerStatusFilter status,
  AppLocalizations l10n,
) {
  return switch (status) {
    LedgerStatusFilter.problem => l10n.paymentsFilterNeedsAttention,
    LedgerStatusFilter.pending => l10n.paymentsStatusPendingRefunds,
    LedgerStatusFilter.failed => l10n.paymentsStatusFailed,
    LedgerStatusFilter.captured => l10n.paymentsStatusPaid,
    LedgerStatusFilter.processed ||
    LedgerStatusFilter.refunded => l10n.paymentsStatusRefunded,
    LedgerStatusFilter.created ||
    LedgerStatusFilter.$unknown => l10n.paymentsStatusCheckoutStarted,
  };
}

String ledgerMethodLabel(LedgerMethod method, AppLocalizations l10n) {
  return switch (method) {
    LedgerMethod.razorpay ||
    LedgerMethod.$unknown => l10n.paymentProviderRazorpay,
    LedgerMethod.cash => l10n.paymentProviderCash,
    LedgerMethod.upiShop => l10n.paymentProviderUpiShop,
    LedgerMethod.bankTransfer => l10n.orderRefundMethodBankTransfer,
  };
}

(String label, StatusTone tone) ledgerEntryStatusChip(
  LedgerStatus status,
  AppLocalizations l10n,
) {
  return switch (status) {
    LedgerStatus.created => (l10n.paymentsBadgeStarted, StatusTone.neutral),
    LedgerStatus.captured => (l10n.paymentsStatusPaid, StatusTone.success),
    LedgerStatus.failed => (l10n.paymentsStatusFailed, StatusTone.danger),
    LedgerStatus.refunded => (l10n.paymentsStatusRefunded, StatusTone.neutral),
    LedgerStatus.pending => (
      l10n.orderRefundStatusPending,
      StatusTone.warning,
    ),
    LedgerStatus.processed => (l10n.paymentsStatusRefunded, StatusTone.success),
    LedgerStatus.$unknown => (l10n.paymentsBadgeStarted, StatusTone.neutral),
  };
}

({String label, String hint}) paymentMixBucketMeta(
  PaymentMixBucket bucket,
  AppLocalizations l10n,
) {
  return switch (bucket) {
    PaymentMixBucket.onlineBeforeArrival => (
      label: l10n.paymentMixBucketOnlineLabel,
      hint: l10n.paymentMixBucketOnlineHint,
    ),
    PaymentMixBucket.upiAtDoor => (
      label: l10n.paymentMixBucketUpiDoorLabel,
      hint: l10n.paymentMixBucketUpiDoorHint,
    ),
    PaymentMixBucket.upiShop => (
      label: l10n.paymentMixBucketUpiShopLabel,
      hint: l10n.paymentMixBucketUpiShopHint,
    ),
    PaymentMixBucket.cash => (
      label: l10n.paymentMixBucketCashLabel,
      hint: l10n.paymentMixBucketCashHint,
    ),
    PaymentMixBucket.waived || PaymentMixBucket.$unknown => (
      label: l10n.paymentMixBucketWaivedLabel,
      hint: l10n.paymentMixBucketWaivedHint,
    ),
  };
}
