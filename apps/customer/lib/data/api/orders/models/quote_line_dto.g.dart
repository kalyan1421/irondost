// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_line_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuoteLineDto _$QuoteLineDtoFromJson(Map<String, dynamic> json) {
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
      'catalogItemId',
      'name',
      'unit',
      'unitPricePaise',
      'quantity',
      'lineTotalPaise',
    ],
  );
  return QuoteLineDto(
    catalogItemId: json['catalogItemId'] as String,
    name: json['name'] as String,
    unit: QuoteLineDto._read_unit(json['unit']),
    unitPricePaise: json['unitPricePaise'] as num,
    quantity: json['quantity'] as num,
    lineTotalPaise: json['lineTotalPaise'] as num,
    additionalProperties:
        QuoteLineDto._extras(json, 'additionalProperties') == null
        ? const {}
        : QuoteLineDto._readExtras(
            QuoteLineDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$QuoteLineDtoToJson(QuoteLineDto instance) =>
    <String, dynamic>{
      'catalogItemId': instance.catalogItemId,
      'name': instance.name,
      'unit': ?QuoteLineDto._write_unit(instance.unit),
      'unitPricePaise': instance.unitPricePaise,
      'quantity': instance.quantity,
      'lineTotalPaise': instance.lineTotalPaise,
    };
