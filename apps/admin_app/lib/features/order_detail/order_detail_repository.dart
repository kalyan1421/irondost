import '../../data/api_client.dart';

/// Data access for a single order (`/orders/:id`) and simple status transitions.
class OrderDetailRepository {
  const OrderDetailRepository({required this._api});

  final IronDostAdminApi _api;

  Future<OrderDto> fetchOrder(String id) {
    return _api.openapi.adminOrdersControllerGet(id: id);
  }

  Future<OrderDto> changeStatus({
    required String id,
    required OrderStatus status,
  }) {
    return _api.openapi.adminOrdersControllerChangeStatus(
      id: id,
      body: ChangeStatusDto(status: status),
    );
  }
}
