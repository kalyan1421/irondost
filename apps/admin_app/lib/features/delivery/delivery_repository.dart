import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// API operations for the admin Delivery flow (`POST /status` with `DELIVERED` or `POST /deliver-with-dues`).
class DeliveryRepository {
  const DeliveryRepository({required this._api});

  final IronDostAdminApi _api;

  Future<OrderDto> fetchOrder(String id) {
    return _api.openapi.adminOrdersControllerGet(id: id);
  }

  Future<OrderDto> markDelivered({
    required String orderId,
    String? code,
    String? noCodeReason,
    List<String>? photoKeys,
    bool? collectedCash,
    CollectedUpiDto? collectedUpi,
  }) {
    assert(
      !(collectedCash == true && collectedUpi != null),
      'Send either collectedCash or collectedUpi, never both.',
    );
    final trimmedReason = noCodeReason?.trim();
    return _api.openapi.adminOrdersControllerChangeStatus(
      id: orderId,
      body: ChangeStatusDto(
        status: OrderStatus.delivered,
        code: code?.trim(),
        reason: (trimmedReason == null || trimmedReason.isEmpty)
            ? null
            : trimmedReason,
        photoKeys: (photoKeys == null || photoKeys.isEmpty) ? null : photoKeys,
        collectedCash: collectedCash,
        collectedUpi: collectedUpi,
      ),
    );
  }

  Future<OrderDto> deliverWithDues({
    required String orderId,
    required String duesReason,
    String? code,
    String? withoutCodeReason,
    List<String>? photoKeys,
  }) {
    final trimmedNoCode = withoutCodeReason?.trim();
    return _api.openapi.adminOrdersControllerDeliverWithDues(
      id: orderId,
      body: DeliverWithDuesDto(
        reason: duesReason.trim(),
        code: code?.trim(),
        withoutCodeReason: (trimmedNoCode == null || trimmedNoCode.isEmpty)
            ? null
            : trimmedNoCode,
        photoKeys: (photoKeys == null || photoKeys.isEmpty) ? null : photoKeys,
      ),
    );
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  return DeliveryRepository(api: ref.watch(adminApiProvider));
});
