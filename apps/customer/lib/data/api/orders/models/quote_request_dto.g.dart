// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_request_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuoteRequestDto _$QuoteRequestDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items'],
    disallowNullValues: const ['items', 'promoCode', 'referralCode', 'express'],
  );
  return QuoteRequestDto(
    items: (json['items'] as List<dynamic>)
        .map((e) => OrderLineInput.fromJson(e as Map<String, dynamic>))
        .toList(),
    promoCode: json['promoCode'] as String?,
    referralCode: json['referralCode'] as String?,
    express: QuoteRequestDto._presentValue(json, 'express') == null
        ? false
        : QuoteRequestDto._read_express(
            QuoteRequestDto._presentValue(json, 'express') as Object,
          ),
    additionalProperties:
        QuoteRequestDto._extras(json, 'additionalProperties') == null
        ? const {}
        : QuoteRequestDto._readExtras(
            QuoteRequestDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$QuoteRequestDtoToJson(QuoteRequestDto instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'promoCode': ?instance.promoCode,
      'referralCode': ?instance.referralCode,
      'express': ?QuoteRequestDto._write_express(instance.express),
    };
