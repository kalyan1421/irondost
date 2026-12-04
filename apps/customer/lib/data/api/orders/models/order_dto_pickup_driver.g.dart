// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_dto_pickup_driver.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderDtoPickupDriver _$OrderDtoPickupDriverFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name', 'phone'],
    disallowNullValues: const ['id'],
  );
  return OrderDtoPickupDriver(
    id: json['id'] as String,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    additionalProperties:
        OrderDtoPickupDriver._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderDtoPickupDriver._readExtras(
            OrderDtoPickupDriver._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderDtoPickupDriverToJson(
  OrderDtoPickupDriver instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'phone': instance.phone,
};
