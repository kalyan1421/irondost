import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../dues/dues_providers.dart';
import '../orders/orders_providers.dart';
import '../payments/payments_providers.dart';
import '../realtime/realtime.dart';
import '../today/today_providers.dart';
import 'order_detail_repository.dart';

final orderDetailRepositoryProvider = Provider<OrderDetailRepository>((ref) {
  return OrderDetailRepository(api: ref.watch(adminApiProvider));
});

final orderDetailProvider = AsyncNotifierProvider.autoDispose
    .family<OrderDetailNotifier, OrderDto, String>(OrderDetailNotifier.new);

class OrderDetailNotifier extends AsyncNotifier<OrderDto> {
  OrderDetailNotifier(this.orderId);

  final String orderId;

  @override
  Future<OrderDto> build() async {
    final repo = ref.watch(orderDetailRepositoryProvider);

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      if (!next.hasValue) return;
      final event = next.requireValue;
      if (event is OrderUpdatedEvent && event.orderId == orderId) {
        unawaited(refreshSilently());
      }
    });

    return repo.fetchOrder(orderId);
  }

  Future<void> refreshSilently() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(orderDetailRepositoryProvider)
          .fetchOrder(orderId);
      if (ref.mounted) {
        ref.invalidate(orderPaymentsProvider(orderId));
        state = AsyncData<OrderDto>(fresh);
      }
    } on Object {
      // Preserve current order view on transient live-refresh failure.
    }
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    ref.invalidate(orderPaymentsProvider(orderId));
    try {
      final fresh = await ref
          .read(orderDetailRepositoryProvider)
          .fetchOrder(orderId);
      if (ref.mounted) {
        state = AsyncData<OrderDto>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<OrderDto>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<OrderDto>();
    final next = await AsyncValue.guard(
      () => ref.read(orderDetailRepositoryProvider).fetchOrder(orderId),
    );
    if (ref.mounted) {
      state = next;
    }
  }

  /// Calls `POST /v1/admin/orders/{id}/status`, refreshes this order, and invalidates Today.
  Future<OrderDto> advanceStatus(OrderStatus nextStatus) async {
    final repo = ref.read(orderDetailRepositoryProvider);
    final updated = await repo.changeStatus(id: orderId, status: nextStatus);
    return applyUpdatedOrder(updated);
  }

  /// Applies an already-mutated [OrderDto] (from Pickup, Delivery, or Order actions), refreshes full detail, and invalidates Today & Orders.
  Future<OrderDto> applyUpdatedOrder(OrderDto updated) async {
    if (ref.mounted) {
      state = AsyncData<OrderDto>(updated);
      ref
        ..invalidate(orderPaymentsProvider(orderId))
        ..invalidate(todayBoardProvider)
        ..invalidate(ordersListProvider)
        ..invalidate(paymentsLedgerProvider)
        ..invalidate(duesSummaryProvider)
        ..invalidate(duesListProvider);
    }
    final repo = ref.read(orderDetailRepositoryProvider);
    OrderDto fresh = updated;
    try {
      fresh = await repo.fetchOrder(orderId);
      if (ref.mounted) {
        state = AsyncData<OrderDto>(fresh);
      }
    } on Object {
      fresh = updated;
    }
    return fresh;
  }
}
