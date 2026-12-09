import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// API operations for the admin Pickup flow (`items/quote`, `PUT /items`, `PUT /intake`, `POST /status`).
class PickupRepository {
  const PickupRepository({required this._api});

  final IronDostAdminApi _api;

  Future<OrderDto> fetchOrder(String id) {
    return _api.openapi.adminOrdersControllerGet(id: id);
  }

  Future<List<CatalogCategoryDto>> fetchCatalog() {
    return _api.openapi.adminCatalogControllerList();
  }

  Future<ItemEditPreviewDto> quoteItems({
    required String orderId,
    required List<OrderLineInput> items,
    num? expectedRevision,
  }) {
    return _api.openapi.adminOrdersControllerPreviewItems(
      id: orderId,
      body: UpdateItemsDto(items: items, expectedRevision: expectedRevision),
    );
  }

  Future<OrderDto> updateItems({
    required String orderId,
    required List<OrderLineInput> items,
    num? expectedRevision,
    String? note,
  }) {
    final trimmedNote = note?.trim();
    return _api.openapi.adminOrdersControllerUpdateItems(
      id: orderId,
      body: UpdateItemsDto(
        items: items,
        expectedRevision: expectedRevision,
        note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      ),
    );
  }

  Future<OrderDto> recordIntake({
    required String orderId,
    required int count,
    required List<String> photoKeys,
    String? note,
  }) {
    final trimmedNote = note?.trim();
    return _api.openapi.adminOrdersControllerRecordIntake(
      id: orderId,
      body: RecordIntakeDto(
        count: count,
        photoKeys: photoKeys,
        note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      ),
    );
  }

  Future<OrderDto> markPickedUp(String orderId) {
    return _api.openapi.adminOrdersControllerChangeStatus(
      id: orderId,
      body: const ChangeStatusDto(status: OrderStatus.pickedUp),
    );
  }
}

final pickupRepositoryProvider = Provider<PickupRepository>((ref) {
  return PickupRepository(api: ref.watch(adminApiProvider));
});
