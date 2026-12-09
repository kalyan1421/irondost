import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

/// Lifecycle order matching web `ORDER_STATUSES` (`apps/admin/src/lib/order-status.ts`).
const List<OrderStatus> allOrderStatuses = <OrderStatus>[
  OrderStatus.pending,
  OrderStatus.pickupAssigned,
  OrderStatus.pickedUp,
  OrderStatus.processing,
  OrderStatus.readyForDelivery,
  OrderStatus.deliveryAssigned,
  OrderStatus.outForDelivery,
  OrderStatus.delivered,
  OrderStatus.cancelled,
];

/// Tabs on the Orders board, matching web `ORDER_TABS`.
enum OrdersTab {
  active(
    key: 'active',
    statuses: <OrderStatus>[
      OrderStatus.pending,
      OrderStatus.pickupAssigned,
      OrderStatus.pickedUp,
      OrderStatus.processing,
      OrderStatus.readyForDelivery,
      OrderStatus.deliveryAssigned,
      OrderStatus.outForDelivery,
    ],
  ),
  pickup(
    key: 'pickup',
    statuses: <OrderStatus>[OrderStatus.pending, OrderStatus.pickupAssigned],
  ),
  workshop(
    key: 'workshop',
    statuses: <OrderStatus>[OrderStatus.pickedUp, OrderStatus.processing],
  ),
  delivery(
    key: 'delivery',
    statuses: <OrderStatus>[
      OrderStatus.readyForDelivery,
      OrderStatus.deliveryAssigned,
      OrderStatus.outForDelivery,
    ],
  ),
  done(key: 'done', statuses: <OrderStatus>[OrderStatus.delivered]),
  cancelled(key: 'cancelled', statuses: <OrderStatus>[OrderStatus.cancelled]),
  all(key: 'all', statuses: <OrderStatus>[]);

  const OrdersTab({required this.key, required this.statuses});

  final String key;
  final List<OrderStatus> statuses;

  static OrdersTab? fromKey(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final tab in values) {
      if (tab.key == raw) return tab;
    }
    return null;
  }

  String label(AppLocalizations l10n) => switch (this) {
    OrdersTab.active => l10n.ordersTabActive,
    OrdersTab.pickup => l10n.ordersTabPickups,
    OrdersTab.workshop => l10n.ordersTabWorkshop,
    OrdersTab.delivery => l10n.ordersTabDeliveries,
    OrdersTab.done => l10n.ordersTabDelivered,
    OrdersTab.cancelled => l10n.ordersTabCancelled,
    OrdersTab.all => l10n.ordersTabAll,
  };
}

/// Which order date column is filtered by `dateFrom` / `dateTo`.
enum OrdersDateType {
  pickup('pickup'),
  delivery('delivery'),
  created('created');

  const OrdersDateType(this.key);

  final String key;

  static OrdersDateType fromKey(String? raw) {
    for (final item in values) {
      if (item.key == raw) return item;
    }
    return OrdersDateType.pickup;
  }

  String label(AppLocalizations l10n) => switch (this) {
    OrdersDateType.pickup => l10n.ordersDateTypePickup,
    OrdersDateType.delivery => l10n.ordersDateTypeDelivery,
    OrdersDateType.created => l10n.ordersDateTypeCreated,
  };
}

/// Immutable filter and tab state for `/orders`.
@immutable
class OrdersFilter {
  const OrdersFilter({
    this.tab = OrdersTab.active,
    this.singleStatus,
    this.search = '',
    this.refundDue = false,
    this.approvalPending = false,
    this.express = false,
    this.unpaid = false,
    this.excludeCancelled = false,
    this.overdue,
    this.dateType = OrdersDateType.pickup,
    this.dateFrom = '',
    this.dateTo = '',
    this.openIssues = false,
    this.undeliveredAlerts = false,
  });

  final OrdersTab? tab;
  final OrderStatus? singleStatus;
  final String search;
  final bool refundDue;
  final bool approvalPending;
  final bool express;
  final bool unpaid;
  final bool excludeCancelled;
  final Overdue? overdue;
  final OrdersDateType dateType;
  final String dateFrom;
  final String dateTo;

  /// Today Needs attention links (`openIssues=1`, `undeliveredAlerts=1`).
  final bool openIssues;
  final bool undeliveredAlerts;

  List<OrderStatus> get effectiveStatuses {
    if (singleStatus != null && allOrderStatuses.contains(singleStatus)) {
      return <OrderStatus>[singleStatus!];
    }
    return tab?.statuses ?? const <OrderStatus>[];
  }

  bool get hasDateFilter => dateFrom.isNotEmpty || dateTo.isNotEmpty;

  bool get isFiltered =>
      search.trim().isNotEmpty ||
      singleStatus != null ||
      refundDue ||
      approvalPending ||
      express ||
      unpaid ||
      excludeCancelled ||
      overdue != null ||
      hasDateFilter ||
      openIssues ||
      undeliveredAlerts;

  factory OrdersFilter.fromQueryParameters(Map<String, String> params) {
    OrderStatus? parsedStatus;
    final rawStatus = params['status']?.trim();
    if (rawStatus != null && rawStatus.isNotEmpty) {
      final candidate = OrderStatus.fromJson(rawStatus);
      if (allOrderStatuses.contains(candidate)) {
        parsedStatus = candidate;
      }
    }

    final refundDue = params['refundDue'] == '1' || params['refundDue'] == 'true';
    final approvalPending =
        params['approvalPending'] == '1' || params['approvalPending'] == 'true';
    final openIssues =
        params['openIssues'] == '1' || params['openIssues'] == 'true';
    final undeliveredAlerts =
        params['undeliveredAlerts'] == '1' ||
        params['undeliveredAlerts'] == 'true';
    final express = params['express'] == '1' || params['express'] == 'true';
    final unpaid = params['unpaid'] == '1' || params['unpaid'] == 'true';
    final excludeCancelled =
        params['excludeCancelled'] == '1' ||
        params['excludeCancelled'] == 'true';

    Overdue? overdue;
    final rawOverdue = params['overdue']?.trim();
    if (rawOverdue == 'pickup') {
      overdue = Overdue.pickup;
    } else if (rawOverdue == 'delivery') {
      overdue = Overdue.delivery;
    }

    final pickupFrom = params['from']?.trim() ?? params['pickupFrom']?.trim() ?? '';
    final pickupTo = params['to']?.trim() ?? params['pickupTo']?.trim() ?? '';
    final deliveryFrom = params['deliveryFrom']?.trim() ?? '';
    final deliveryTo = params['deliveryTo']?.trim() ?? '';
    final createdFrom = params['createdFrom']?.trim() ?? '';
    final createdTo = params['createdTo']?.trim() ?? '';

    final OrdersDateType dateType;
    if (params['dateType'] != null) {
      dateType = OrdersDateType.fromKey(params['dateType']);
    } else if (createdFrom.isNotEmpty || createdTo.isNotEmpty) {
      dateType = OrdersDateType.created;
    } else if (deliveryFrom.isNotEmpty || deliveryTo.isNotEmpty) {
      dateType = OrdersDateType.delivery;
    } else {
      dateType = OrdersDateType.pickup;
    }

    final dateFrom = switch (dateType) {
      OrdersDateType.created => createdFrom,
      OrdersDateType.delivery => deliveryFrom,
      OrdersDateType.pickup => pickupFrom,
    };
    final dateTo = switch (dateType) {
      OrdersDateType.created => createdTo,
      OrdersDateType.delivery => deliveryTo,
      OrdersDateType.pickup => pickupTo,
    };

    final explicitTab = OrdersTab.fromKey(params['tab']);
    final OrdersTab? tab;
    if (parsedStatus != null || refundDue) {
      tab = null;
    } else if (explicitTab != null) {
      tab = explicitTab;
    } else if (approvalPending ||
        overdue != null ||
        openIssues ||
        undeliveredAlerts) {
      tab = OrdersTab.all;
    } else {
      tab = OrdersTab.active;
    }

    return OrdersFilter(
      tab: tab,
      singleStatus: parsedStatus,
      search: (params['q'] ?? params['search'] ?? '').trim(),
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter selectTab(OrdersTab nextTab) {
    return OrdersFilter(
      tab: nextTab,
      singleStatus: null,
      search: search,
      refundDue: false,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter withSearch(String nextSearch) {
    return OrdersFilter(
      tab: tab,
      singleStatus: singleStatus,
      search: nextSearch.trim(),
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter toggleRefundDue() {
    final next = !refundDue;
    return OrdersFilter(
      tab: next ? null : (tab ?? OrdersTab.active),
      singleStatus: next ? null : singleStatus,
      search: search,
      refundDue: next,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter toggleApprovalPending() {
    final next = !approvalPending;
    return OrdersFilter(
      tab: next ? OrdersTab.all : (tab ?? OrdersTab.active),
      singleStatus: next ? null : singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: next,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter toggleExpress() {
    return OrdersFilter(
      tab: tab,
      singleStatus: singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: !express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter toggleUnpaid() {
    final next = !unpaid;
    return OrdersFilter(
      tab: tab,
      singleStatus: singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: next,
      excludeCancelled: next ? true : false,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter selectOverdue(Overdue? nextOverdue) {
    return OrdersFilter(
      tab: nextOverdue != null ? OrdersTab.all : (tab ?? OrdersTab.active),
      singleStatus: nextOverdue != null ? null : singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: nextOverdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter selectSingleStatus(OrderStatus? nextStatus) {
    return OrdersFilter(
      tab: nextStatus != null ? null : (tab ?? OrdersTab.active),
      singleStatus: nextStatus,
      search: search,
      refundDue: nextStatus != null ? false : refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter setDateRange({
    required OrdersDateType type,
    required String from,
    required String to,
  }) {
    return OrdersFilter(
      tab: tab,
      singleStatus: singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: type,
      dateFrom: from.trim(),
      dateTo: to.trim(),
      openIssues: openIssues,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter clearOpenIssues() {
    return OrdersFilter(
      tab: tab,
      singleStatus: singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: false,
      undeliveredAlerts: undeliveredAlerts,
    );
  }

  OrdersFilter clearUndeliveredAlerts() {
    return OrdersFilter(
      tab: tab,
      singleStatus: singleStatus,
      search: search,
      refundDue: refundDue,
      approvalPending: approvalPending,
      express: express,
      unpaid: unpaid,
      excludeCancelled: excludeCancelled,
      overdue: overdue,
      dateType: dateType,
      dateFrom: dateFrom,
      dateTo: dateTo,
      openIssues: openIssues,
      undeliveredAlerts: false,
    );
  }

  OrdersFilter clearAll() {
    return OrdersFilter(tab: tab ?? OrdersTab.active);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is OrdersFilter &&
            other.tab == tab &&
            other.singleStatus == singleStatus &&
            other.search == search &&
            other.refundDue == refundDue &&
            other.approvalPending == approvalPending &&
            other.express == express &&
            other.unpaid == unpaid &&
            other.excludeCancelled == excludeCancelled &&
            other.overdue == overdue &&
            other.dateType == dateType &&
            other.dateFrom == dateFrom &&
            other.dateTo == dateTo &&
            other.openIssues == openIssues &&
            other.undeliveredAlerts == undeliveredAlerts);
  }

  @override
  int get hashCode => Object.hash(
    tab,
    singleStatus,
    search,
    refundDue,
    approvalPending,
    express,
    unpaid,
    excludeCancelled,
    overdue,
    dateType,
    dateFrom,
    dateTo,
    openIssues,
    undeliveredAlerts,
  );
}
