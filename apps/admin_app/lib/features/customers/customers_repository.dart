import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

const int customersPageSize = 25;
const int customerOrdersPageSize = 10;
const int maxCustomerAddresses = 10;

class CustomersRepository {
  const CustomersRepository({required this.api});

  final IronDostAdminApi api;

  Future<CustomerPageDto> fetchCustomers({
    required String search,
    required int page,
    int pageSize = customersPageSize,
  }) {
    final trimmed = search.trim();
    return api.openapi.adminControllerCustomers(
      search: trimmed.isEmpty ? null : trimmed,
      page: page,
      pageSize: pageSize,
    );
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

  Future<CustomerDetailDto> fetchCustomer(String id) {
    return api.openapi.adminControllerCustomer(id: id);
  }

  Future<UserDto> updateCustomer({
    required String id,
    required UpdateCustomerDto body,
  }) {
    return api.openapi.adminControllerUpdateCustomer(id: id, body: body);
  }

  Future<void> deleteCustomer(String id) {
    return api.openapi.adminControllerDeleteCustomer(id: id);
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

  Future<AddressDto> updateAddress({
    required String customerId,
    required String addressId,
    required UpdateAddressDto body,
  }) {
    return api.openapi.adminControllerUpdateAddress(
      id: customerId,
      addressId: addressId,
      body: body,
    );
  }

  Future<void> deleteAddress({
    required String customerId,
    required String addressId,
  }) {
    return api.openapi.adminControllerRemoveAddress(
      id: customerId,
      addressId: addressId,
    );
  }

  Future<OrderPageDto> fetchCustomerOrders({
    required String customerId,
    required int page,
    int pageSize = customerOrdersPageSize,
  }) {
    return api.openapi.adminOrdersControllerList(
      customerId: customerId,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<List<OrderDto>> fetchCustomerDuesOrders(String customerId) async {
    final page = await api.openapi.adminOrdersControllerList(
      customerId: customerId,
      status: const <OrderStatus>[OrderStatus.delivered],
      unpaid: true,
      page: 1,
      pageSize: 50,
    );
    return page.items
        .where((o) => o.duesWaivedAt == null && o.amountDuePaise > 0)
        .toList(growable: false);
  }
}

final customersRepositoryProvider = Provider<CustomersRepository>((ref) {
  return CustomersRepository(api: ref.watch(adminApiProvider));
});
