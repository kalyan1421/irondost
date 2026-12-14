import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'new_order_models.dart';

final newOrderRepositoryProvider = Provider<NewOrderRepository>((ref) {
  return NewOrderRepository(
    api: ref.watch(adminApiProvider),
  );
});

/// Repository for the New Order phone-order flow (`lib/features/new_order/`).
class NewOrderRepository {
  const NewOrderRepository({required this.api});

  final IronDostAdminApi api;

  Future<List<CustomerListItemDto>> searchCustomers(String query) async {
    final page = await api.openapi.adminControllerCustomers(
      search: query.trim(),
      page: 1,
      pageSize: 10,
    );
    return page.items;
  }

  Future<UserDto> createCustomer({
    required String normalizedPhone,
    required String name,
    String? email,
  }) {
    final trimmedEmail = email?.trim();
    return api.openapi.adminControllerCreateCustomer(
      body: CreateCustomerDto(
        phone: normalizedPhone,
        name: name.trim(),
        email: (trimmedEmail == null || trimmedEmail.isEmpty)
            ? null
            : trimmedEmail,
      ),
    );
  }

  Future<List<AddressDto>> listAddresses(String customerId) {
    return api.openapi.adminControllerAddressesOf(id: customerId);
  }

  Future<AddressDto> createAddress({
    required String customerId,
    required CreateAddressDto body,
  }) {
    return api.openapi.adminControllerAddAddress(id: customerId, body: body);
  }

  Future<CheckAddressResultDto> checkAddress(AddressDto address) {
    return api.openapi.checkAddressControllerCheck(
      body: CheckAddressDto(
        pincode: address.pincode,
        latitude: address.latitude,
        longitude: address.longitude,
      ),
    );
  }

  Future<List<CatalogCategoryDto>> fetchCatalog() {
    return api.openapi.adminCatalogControllerList();
  }

  Future<PublicConfigDto> fetchPublicConfig() {
    return api.openapi.publicConfigControllerGet();
  }

  Future<QuoteDto> quoteOrder({
    required String customerId,
    required List<OrderLineInput> items,
    required bool express,
    String? promoCode,
  }) {
    final trimmedPromo = promoCode?.trim().toUpperCase();
    return api.openapi.adminOrdersControllerQuote(
      customerId: customerId,
      body: QuoteRequestDto(
        items: items,
        express: express,
        promoCode: (trimmedPromo == null || trimmedPromo.isEmpty)
            ? null
            : trimmedPromo,
      ),
    );
  }

  Future<List<ScheduleSlotOption>> fetchPickupSlots({int days = 7}) async {
    final slots = await api.openapi.schedulingControllerPickupSlots(days: days);
    return _toOptions(slots);
  }

  Future<List<ScheduleSlotOption>> fetchDeliverySlots({
    required String pickupDate,
    required TimeSlot pickupSlot,
    required List<String> categoryIds,
    required bool express,
    int days = 7,
  }) async {
    final slots = await api.openapi.schedulingControllerDeliverySlots(
      pickupDate: pickupDate,
      pickupSlot: pickupSlot,
      categoryIds: categoryIds.isEmpty ? null : categoryIds.join(','),
      days: days,
      express: express,
    );
    return _toOptions(slots);
  }

  Future<OrderDto> placeOrder({
    required AdminPlaceOrderDto body,
    required String idempotencyKey,
  }) {
    return api.openapi.adminOrdersControllerPlace(
      body: body,
      idempotencyKey: idempotencyKey,
    );
  }

  List<ScheduleSlotOption> _toOptions(List<SlotOptionDto> slots) => [
    for (final slot in slots)
      if (slot.slot != TimeSlot.$unknown) ScheduleSlotOption.fromDto(slot),
  ];
}
