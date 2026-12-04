// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'adjustment_line_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdjustmentLineDto _$AdjustmentLineDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'catalogItemId',
      'name',
      'unit',
      'unitPricePaise',
      'quantity',
      'lineTotalPaise',
    ],
    disallowNullValues: const [
      'name',
      'unit',
      'unitPricePaise',
      'quantity',
      'lineTotalPaise',
    ],
  );
  return AdjustmentLineDto(
    catalogItemId: json['catalogItemId'] as String?,
    name: json['name'] as String,
    unit: AdjustmentLineDto._read_unit(json['unit']),
    unitPricePaise: json['unitPricePaise'] as num,
    quantity: json['quantity'] as num,
    lineTotalPaise: json['lineTotalPaise'] as num,
    additionalProperties:
        AdjustmentLineDto._extras(json, 'additionalProperties') == null
        ? const {}
        : AdjustmentLineDto._readExtras(
            AdjustmentLineDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdjustmentLineDtoToJson(AdjustmentLineDto instance) =>
    <String, dynamic>{
      'catalogItemId': instance.catalogItemId,
      'name': instance.name,
      'unit': ?AdjustmentLineDto._write_unit(instance.unit),
      'unitPricePaise': instance.unitPricePaise,
      'quantity': instance.quantity,
      'lineTotalPaise': instance.lineTotalPaise,
    };
