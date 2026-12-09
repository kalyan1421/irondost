import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import 'orders_filter.dart';

const int ordersPageSize = 25;

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(api: ref.watch(adminApiProvider));
});

/// Fetches paginated orders matching [OrdersFilter], including Today Needs-attention links.
class OrdersRepository {
  const OrdersRepository({required this._api});

  final IronDostAdminApi _api;

  Future<OrderPageDto> fetchPage({
    required OrdersFilter filter,
    required int page,
    int pageSize = ordersPageSize,
  }) async {
    if (filter.openIssues || filter.undeliveredAlerts) {
      return _fetchAttentionLinkedOrders(
        filter: filter,
        page: page,
        pageSize: pageSize,
      );
    }

    final statuses = filter.effectiveStatuses;
    final trimmedSearch = filter.search.trim();
    final from = filter.dateFrom.trim();
    final to = filter.dateTo.trim();

    return _api.openapi.adminOrdersControllerList(
      page: page,
      pageSize: pageSize,
      status: statuses.isEmpty ? null : statuses,
      search: trimmedSearch.isEmpty ? null : trimmedSearch,
      refundDue: filter.refundDue ? true : null,
      approvalPending: filter.approvalPending ? true : null,
      express: filter.express ? true : null,
      unpaid: filter.unpaid ? true : null,
      excludeCancelled: filter.excludeCancelled ? true : null,
      overdue: filter.overdue,
      pickupFrom:
          filter.dateType == OrdersDateType.pickup && from.isNotEmpty
          ? from
          : null,
      pickupTo:
          filter.dateType == OrdersDateType.pickup && to.isNotEmpty ? to : null,
      deliveryFrom:
          filter.dateType == OrdersDateType.delivery && from.isNotEmpty
          ? from
          : null,
      deliveryTo:
          filter.dateType == OrdersDateType.delivery && to.isNotEmpty
          ? to
          : null,
      createdFrom:
          filter.dateType == OrdersDateType.created && from.isNotEmpty
          ? from
          : null,
      createdTo:
          filter.dateType == OrdersDateType.created && to.isNotEmpty
          ? to
          : null,
    );
  }

  Future<OrderPageDto> _fetchAttentionLinkedOrders({
    required OrdersFilter filter,
    required int page,
    required int pageSize,
  }) async {
    List<String>? issueOrderIds;
    if (filter.openIssues) {
      final issues = await _api.openapi.adminIssuesControllerList(
        status: IssueStatus.open,
        page: 1,
        pageSize: 100,
      );
      final seen = <String>{};
      issueOrderIds = <String>[
        for (final issue in issues.items)
          if (seen.add(issue.orderId)) issue.orderId,
      ];
    }

    List<String>? alertOrderIds;
    if (filter.undeliveredAlerts) {
      final deliveries = await _api.openapi.notificationDeliveriesControllerList(
        followUp: DeliveryFollowUp.open,
        page: 1,
        pageSize: 100,
      );
      final seen = <String>{};
      alertOrderIds = <String>[
        for (final d in deliveries.items)
          if (d.orderId != null &&
              d.orderId!.isNotEmpty &&
              seen.add(d.orderId!))
            d.orderId!,
      ];
    }

    final List<String> targetIds;
    if (issueOrderIds != null && alertOrderIds != null) {
      final alertSet = alertOrderIds.toSet();
      targetIds = issueOrderIds.where(alertSet.contains).toList();
    } else {
      targetIds = issueOrderIds ?? alertOrderIds ?? const <String>[];
    }

    if (targetIds.isEmpty) {
      return OrderPageDto(
        items: const <OrderDto>[],
        page: page,
        pageSize: pageSize,
        total: 0,
      );
    }

    final fetched = await Future.wait<OrderDto?>(
      targetIds.map((id) async {
        try {
          return await _api.openapi.adminOrdersControllerGet(id: id);
        } on Object catch (error) {
          if (ApiFailure.from(error).statusCode == 404) return null;
          rethrow;
        }
      }),
    );

    final filtered = fetched
        .whereType<OrderDto>()
        .where((order) => _matchesClientFilters(order, filter))
        .toList();

    final start = ((page - 1) * pageSize).clamp(0, filtered.length);
    final end = (start + pageSize).clamp(0, filtered.length);
    return OrderPageDto(
      items: filtered.sublist(start, end),
      page: page,
      pageSize: pageSize,
      total: filtered.length,
    );
  }

  static bool _matchesClientFilters(OrderDto order, OrdersFilter filter) {
    final statuses = filter.effectiveStatuses;
    if (statuses.isNotEmpty && !statuses.contains(order.status)) {
      return false;
    }
    if (filter.excludeCancelled && order.status == OrderStatus.cancelled) {
      return false;
    }
    if (filter.express && !order.isExpress) {
      return false;
    }
    if (filter.unpaid && order.amountDuePaise <= 0) {
      return false;
    }
    if (filter.refundDue && (order.refundablePaise ?? 0) <= 0) {
      return false;
    }
    if (filter.approvalPending) {
      final hasPending = (order.adjustments ?? const <OrderAdjustmentDto>[])
          .any((a) => a.status == AdjustmentStatus.pendingCustomer);
      if (!hasPending) return false;
    }
    final q = filter.search.trim().toLowerCase();
    if (q.isNotEmpty) {
      final compactQ = q.replaceAll(RegExp(r'\s+'), '');
      final matchesNumber = order.orderNumber.toLowerCase().contains(q);
      final matchesName =
          (order.customer?.name ?? '').toLowerCase().contains(q);
      final matchesPhone = (order.customer?.phone ?? '')
          .replaceAll(RegExp(r'\s+'), '')
          .toLowerCase()
          .contains(compactQ);
      if (!matchesNumber && !matchesName && !matchesPhone) {
        return false;
      }
    }
    final from = filter.dateFrom.trim();
    final to = filter.dateTo.trim();
    if (from.isNotEmpty || to.isNotEmpty) {
      final targetDate = switch (filter.dateType) {
        OrdersDateType.pickup => order.pickupDate,
        OrdersDateType.delivery => order.deliveryDate,
        OrdersDateType.created => istToday(order.createdAt),
      };
      if (from.isNotEmpty && targetDate.compareTo(from) < 0) return false;
      if (to.isNotEmpty && targetDate.compareTo(to) > 0) return false;
    }
    return true;
  }
}
