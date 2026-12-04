// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_dto_customer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderDtoCustomer _$OrderDtoCustomerFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name', 'phone'],
    disallowNullValues: const ['id'],
  );
  return OrderDtoCustomer(
    id: json['id'] as String,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    additionalProperties:
        OrderDtoCustomer._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderDtoCustomer._readExtras(
            OrderDtoCustomer._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderDtoCustomerToJson(OrderDtoCustomer instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'phone': instance.phone,
    };
