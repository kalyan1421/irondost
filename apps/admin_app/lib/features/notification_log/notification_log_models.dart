import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../insights/insights_models.dart';

const int notificationLogPageSize = 25;

@immutable
class NotificationLogFilter {
  const NotificationLogFilter({
    this.status,
    this.app,
    this.followUp = DeliveryFollowUp.open,
    this.periodDays = 14,
    this.orderNumber = '',
  });

  /// `null` means "problems" (every outcome except `SENT`), matching web default.
  final PushDeliveryStatus? status;

  /// `null` means all apps.
  final ClientApp? app;
  final DeliveryFollowUp followUp;

  /// `14` (default), `30`, or `null` (any time).
  final int? periodDays;
  final String orderNumber;

  bool get isFiltered =>
      status != null ||
      app != null ||
      followUp != DeliveryFollowUp.open ||
      periodDays != 14 ||
      orderNumber.isNotEmpty;

  String? fromDate(String todayIso) {
    if (periodDays == null) return null;
    return addIsoCalendarDays(todayIso, -periodDays!);
  }

  NotificationLogFilter copyWith({
    PushDeliveryStatus? status,
    bool clearStatus = false,
    ClientApp? app,
    bool clearApp = false,
    DeliveryFollowUp? followUp,
    int? periodDays,
    bool clearPeriodDays = false,
    String? orderNumber,
  }) {
    return NotificationLogFilter(
      status: clearStatus ? null : (status ?? this.status),
      app: clearApp ? null : (app ?? this.app),
      followUp: followUp ?? this.followUp,
      periodDays: clearPeriodDays ? null : (periodDays ?? this.periodDays),
      orderNumber: orderNumber ?? this.orderNumber,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is NotificationLogFilter &&
            other.status == status &&
            other.app == app &&
            other.followUp == followUp &&
            other.periodDays == periodDays &&
            other.orderNumber == orderNumber);
  }

  @override
  int get hashCode =>
      Object.hash(status, app, followUp, periodDays, orderNumber);
}

String notificationKindLabel(String type, AppLocalizations l10n) {
  switch (type) {
    case 'order_placed':
      return l10n.notifKindOrderPlaced;
    case 'order_status':
      return l10n.notifKindOrderStatus;
    case 'order_updated':
      return l10n.notifKindOrderUpdated;
    case 'order_cancelled':
      return l10n.notifKindOrderCancelled;
    case 'new_order':
      return l10n.notifKindNewOrder;
    case 'payment_received':
      return l10n.notifKindPaymentReceived;
    case 'refund_started':
    case 'refund_processed':
    case 'refund_failed':
      return l10n.notifKindRefund;
    case 'refund_needed':
      return l10n.notifKindRefundNeeded;
    case 'price_approval':
      return l10n.notifKindPriceApproval;
    case 'issue_update':
      return l10n.notifKindIssueUpdate;
    case 'order_rescheduled':
      return l10n.notifKindOrderRescheduled;
    default:
      final words = type.replaceAll(RegExp(r'[_-]+'), ' ').trim();
      if (words.isEmpty) return l10n.notifKindFallback;
      return '${words[0].toUpperCase()}${words.substring(1)}';
  }
}
