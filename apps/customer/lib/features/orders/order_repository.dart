import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// Placing and reading the signed-in customer's orders.
abstract class OrderRepository {
  /// [idempotencyKey]: one value per checkout attempt. Retrying with the same key returns the order
  /// the first attempt placed instead of placing another.
  Future<OrderDto> place(PlaceOrderDto dto, {required String idempotencyKey});

  Future<OrderDto> get(String id);

  /// One page of the customer's orders: [Scope.active] (not yet delivered or cancelled) or [Scope.past].
  Future<OrderPageDto> list(Scope scope, {int page = 1, int pageSize = 20});

  /// Cancels the order. Allowed until the clothes are picked up; the API refuses after that.
  Future<OrderDto> cancel(String id, {String? reason});

  /// An unpaid online order becomes cash on delivery (after a failed or abandoned payment).
  Future<OrderDto> payOnDelivery(String id);

  /// Drops an online order that was never placed because its payment was not completed (the customer went back to the
  /// basket). The API refuses (409 ORDER_PLACED) once it is paid or switched to pay after delivery.
  Future<void> abandonPayment(String id);

  /// Moves the pickup and delivery time, until the clothes are picked up and a limited number of times. [idempotencyKey]:
  /// one value per change; retrying the same change with the same key returns the order as it is now and uses up nothing.
  Future<OrderDto> reschedule(String id, RescheduleOrderDto dto, {required String idempotencyKey});
}

class ApiOrderRepository implements OrderRepository {
  ApiOrderRepository(this._api);
  final IronDostApi _api;

  @override
  Future<OrderDto> place(PlaceOrderDto dto, {required String idempotencyKey}) =>
      _guard(() => _api.orders.ordersControllerPlace(body: dto, idempotencyKey: idempotencyKey));

  @override
  Future<OrderDto> get(String id) => _guard(() => _api.orders.ordersControllerGet(id: id));

  @override
  Future<OrderPageDto> list(Scope scope, {int page = 1, int pageSize = 20}) =>
      _guard(() => _api.orders.ordersControllerList(scope: scope, page: page, pageSize: pageSize));

  @override
  Future<OrderDto> cancel(String id, {String? reason}) => _guard(() => _api.orders.ordersControllerCancel(id: id, body: CancelOrderDto(reason: reason)));

  @override
  Future<OrderDto> payOnDelivery(String id) => _guard(() => _api.orders.ordersControllerPayOnDelivery(id: id));

  @override
  Future<void> abandonPayment(String id) => _guard(() => _api.orders.ordersControllerAbandonPayment(id: id));

  @override
  Future<OrderDto> reschedule(String id, RescheduleOrderDto dto, {required String idempotencyKey}) =>
      _guard(() => _api.orders.ordersControllerReschedule(id: id, body: dto, idempotencyKey: idempotencyKey));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e, st) {
      // Anything, not only Dio: a body the generated client cannot parse must still reach the UI as an ApiFailure.
      Error.throwWithStackTrace(ApiFailure.from(e), st);
    }
  }
}

final orderRepositoryProvider = Provider<OrderRepository>((ref) => ApiOrderRepository(ref.watch(apiProvider)));

/// One order, fresh from the API. Invalidate it after anything that changes the order (a payment, a cancel).
final orderProvider = FutureProvider.autoDispose.family<OrderDto, String>((ref, id) => ref.watch(orderRepositoryProvider).get(id));
