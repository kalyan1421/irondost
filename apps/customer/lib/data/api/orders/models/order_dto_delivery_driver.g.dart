// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_dto_delivery_driver.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderDtoDeliveryDriver _$OrderDtoDeliveryDriverFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name', 'phone'],
    disallowNullValues: const ['id'],
  );
  return OrderDtoDeliveryDriver(
    id: json['id'] as String,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    additionalProperties:
        OrderDtoDeliveryDriver._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderDtoDeliveryDriver._readExtras(
            OrderDtoDeliveryDriver._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderDtoDeliveryDriverToJson(
  OrderDtoDeliveryDriver instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'phone': instance.phone,
};
