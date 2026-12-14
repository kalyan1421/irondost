import 'package:flutter/foundation.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';

/// Represents the single earliest pickup or delivery stop highlighted in "Next up" on Today.
@immutable
class TodayNextStop {
  const TodayNextStop({required this.order, required this.isPickup});

  final OrderDto order;
  final bool isPickup;

  String get slotDate => isPickup ? order.pickupDate : order.deliveryDate;
  TimeSlot get slot => isPickup ? order.pickupSlot : order.deliverySlot;
  String get slotLabel =>
      isPickup ? order.pickupSlotLabel : order.deliverySlotLabel;
  OrderAddressDto get address =>
      isPickup ? order.pickupAddress : order.deliveryAddress;
  String get area => addressAreaLabel(address);
}

/// Aggregated payload for the Today board (`/today`).
@immutable
class TodayBoardData {
  const TodayBoardData({
    required this.today,
    required this.dashboard,
    required this.pickups,
    required this.pickupsCount,
    required this.workshop,
    required this.workshopCount,
    required this.deliveries,
    required this.deliveriesCount,
    required this.nextUp,
  });

  final String today;
  final DashboardDto dashboard;
  final List<OrderDto> pickups;
  final int pickupsCount;
  final List<OrderDto> workshop;
  final int workshopCount;
  final List<OrderDto> deliveries;
  final int deliveriesCount;
  final TodayNextStop? nextUp;

  bool get hasAttention =>
      dashboard.openIssues > 0 ||
      dashboard.pendingAdjustments > 0 ||
      dashboard.refundsDue > 0 ||
      dashboard.undeliveredAlerts > 0;

  bool get hasOrders =>
      pickups.isNotEmpty || workshop.isNotEmpty || deliveries.isNotEmpty;

  bool get isCompletelyEmpty => !hasOrders && !hasAttention;
}

/// Fetches Today's pickups, workshop queue, deliveries, and attention counts using IST (`Asia/Kolkata`).
class TodayRepository {
  const TodayRepository({required this._api, required this._clock});

  final IronDostAdminApi _api;
  final DateTime Function() _clock;

  static const List<OrderStatus> pickupStatuses = <OrderStatus>[
    OrderStatus.pending,
    OrderStatus.pickupAssigned,
  ];

  static const List<OrderStatus> workshopStatuses = <OrderStatus>[
    OrderStatus.pickedUp,
    OrderStatus.processing,
    OrderStatus.readyForDelivery,
  ];

  static const List<OrderStatus> deliveryStatuses = <OrderStatus>[
    OrderStatus.readyForDelivery,
    OrderStatus.deliveryAssigned,
    OrderStatus.outForDelivery,
  ];

  Future<TodayBoardData> fetchBoard() async {
    final today = istToday(_clock());

    final dashboardFuture = _api.openapi.adminControllerDashboard();
    final pickupsFuture = _api.openapi.adminOrdersControllerList(
      pickupFrom: today,
      pickupTo: today,
      status: pickupStatuses,
      excludeCancelled: true,
      page: 1,
      pageSize: 100,
    );
    final workshopFuture = _api.openapi.adminOrdersControllerList(
      status: workshopStatuses,
      excludeCancelled: true,
      page: 1,
      pageSize: 100,
    );
    final deliveriesFuture = _api.openapi.adminOrdersControllerList(
      deliveryFrom: today,
      deliveryTo: today,
      status: deliveryStatuses,
      excludeCancelled: true,
      page: 1,
      pageSize: 100,
    );

    final results = await Future.wait<Object>(<Future<Object>>[
      dashboardFuture,
      pickupsFuture,
      workshopFuture,
      deliveriesFuture,
    ]);
    final dashboard = results[0] as DashboardDto;
    final pickupsPage = results[1] as OrderPageDto;
    final workshopPage = results[2] as OrderPageDto;
    final deliveriesPage = results[3] as OrderPageDto;

    final pickups = List<OrderDto>.of(pickupsPage.items)
      ..sort(_compareByPickupSlot);
    final deliveries = List<OrderDto>.of(deliveriesPage.items)
      ..sort(_compareByDeliverySlot);
    // A ready order due out today is listed under Deliveries today, not twice.
    final deliveryIds = {for (final o in deliveries) o.id};
    final workshop =
        workshopPage.items.where((o) => !deliveryIds.contains(o.id)).toList()
          ..sort(_compareByDeliveryDateAndSlot);
    final workshopDuplicates = workshopPage.items.length - workshop.length;

    final candidates = <TodayNextStop>[
      for (final order in pickups) TodayNextStop(order: order, isPickup: true),
      for (final order in deliveries)
        TodayNextStop(order: order, isPickup: false),
    ]..sort(_compareNextStops);

    return TodayBoardData(
      today: today,
      dashboard: dashboard,
      pickups: pickups,
      pickupsCount: _resolveCount(pickupsPage.total, pickups.length),
      workshop: workshop,
      workshopCount: _resolveCount(
        workshopPage.total - workshopDuplicates,
        workshop.length,
      ),
      deliveries: deliveries,
      deliveriesCount: _resolveCount(deliveriesPage.total, deliveries.length),
      nextUp: candidates.isEmpty ? null : candidates.first,
    );
  }

  Future<OrderDto> changeStatus({
    required String orderId,
    required OrderStatus status,
  }) {
    return _api.openapi.adminOrdersControllerChangeStatus(
      id: orderId,
      body: ChangeStatusDto(status: status),
    );
  }

  static int _resolveCount(num total, int loadedLength) {
    final totalInt = total.toInt();
    return totalInt >= loadedLength ? totalInt : loadedLength;
  }

  static int _compareByPickupSlot(OrderDto a, OrderDto b) {
    final dateCmp = a.pickupDate.compareTo(b.pickupDate);
    if (dateCmp != 0) return dateCmp;
    final ra = parseSlotRange(a.pickupSlotLabel, a.pickupSlot);
    final rb = parseSlotRange(b.pickupSlotLabel, b.pickupSlot);
    final startCmp = ra.startMinutes.compareTo(rb.startMinutes);
    if (startCmp != 0) return startCmp;
    final endCmp = ra.endMinutes.compareTo(rb.endMinutes);
    if (endCmp != 0) return endCmp;
    return a.createdAt.compareTo(b.createdAt);
  }

  static int _compareByDeliverySlot(OrderDto a, OrderDto b) {
    final dateCmp = a.deliveryDate.compareTo(b.deliveryDate);
    if (dateCmp != 0) return dateCmp;
    final ra = parseSlotRange(a.deliverySlotLabel, a.deliverySlot);
    final rb = parseSlotRange(b.deliverySlotLabel, b.deliverySlot);
    final startCmp = ra.startMinutes.compareTo(rb.startMinutes);
    if (startCmp != 0) return startCmp;
    final endCmp = ra.endMinutes.compareTo(rb.endMinutes);
    if (endCmp != 0) return endCmp;
    return a.createdAt.compareTo(b.createdAt);
  }

  static int _compareByDeliveryDateAndSlot(OrderDto a, OrderDto b) {
    return _compareByDeliverySlot(a, b);
  }

  static int _compareNextStops(TodayNextStop a, TodayNextStop b) {
    final dateCmp = a.slotDate.compareTo(b.slotDate);
    if (dateCmp != 0) return dateCmp;
    final ra = parseSlotRange(a.slotLabel, a.slot);
    final rb = parseSlotRange(b.slotLabel, b.slot);
    final startCmp = ra.startMinutes.compareTo(rb.startMinutes);
    if (startCmp != 0) return startCmp;
    final endCmp = ra.endMinutes.compareTo(rb.endMinutes);
    if (endCmp != 0) return endCmp;
    return a.order.createdAt.compareTo(b.order.createdAt);
  }
}
