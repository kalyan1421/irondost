// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_line_input.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderLineInput _$OrderLineInputFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['catalogItemId', 'quantity'],
    disallowNullValues: const ['catalogItemId', 'quantity'],
  );
  return OrderLineInput(
    catalogItemId: json['catalogItemId'] as String,
    quantity: json['quantity'] as num,
    additionalProperties:
        OrderLineInput._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderLineInput._readExtras(
            OrderLineInput._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderLineInputToJson(OrderLineInput instance) =>
    <String, dynamic>{
      'catalogItemId': instance.catalogItemId,
      'quantity': instance.quantity,
    };
