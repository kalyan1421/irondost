// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderItemDto _$OrderItemDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'catalogItemId',
      'name',
      'unit',
      'unitPricePaise',
      'quantity',
      'lineTotalPaise',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'unit',
      'unitPricePaise',
      'quantity',
      'lineTotalPaise',
    ],
  );
  return OrderItemDto(
    id: json['id'] as String,
    catalogItemId: json['catalogItemId'] as String?,
    name: json['name'] as String,
    unit: OrderItemDto._read_unit(json['unit']),
    unitPricePaise: json['unitPricePaise'] as num,
    quantity: json['quantity'] as num,
    lineTotalPaise: json['lineTotalPaise'] as num,
    additionalProperties:
        OrderItemDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderItemDto._readExtras(
            OrderItemDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderItemDtoToJson(OrderItemDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'catalogItemId': instance.catalogItemId,
      'name': instance.name,
      'unit': ?OrderItemDto._write_unit(instance.unit),
      'unitPricePaise': instance.unitPricePaise,
      'quantity': instance.quantity,
      'lineTotalPaise': instance.lineTotalPaise,
    };
