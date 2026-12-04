// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuoteDto _$QuoteDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'lines',
      'subtotalPaise',
      'discountPaise',
      'deliveryFeePaise',
      'expressFeePaise',
      'expressAvailable',
      'totalPaise',
      'freeTravelShortfallPaise',
      'promoCode',
      'promoError',
      'promoShortfallPaise',
      'minOrderShortfallPaise',
      'canPlaceOrder',
      'referralApplied',
      'referralError',
    ],
    disallowNullValues: const [
      'lines',
      'subtotalPaise',
      'discountPaise',
      'deliveryFeePaise',
      'expressFeePaise',
      'expressAvailable',
      'totalPaise',
      'promoError',
      'canPlaceOrder',
      'referralApplied',
      'referralError',
    ],
  );
  return QuoteDto(
    lines: (json['lines'] as List<dynamic>)
        .map((e) => QuoteLineDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    subtotalPaise: json['subtotalPaise'] as num,
    discountPaise: json['discountPaise'] as num,
    deliveryFeePaise: json['deliveryFeePaise'] as num,
    expressFeePaise: json['expressFeePaise'] as num,
    expressAvailable: json['expressAvailable'] as bool,
    totalPaise: json['totalPaise'] as num,
    freeTravelShortfallPaise: json['freeTravelShortfallPaise'] as num?,
    promoCode: json['promoCode'] as String?,
    promoError: QuoteDto._read_promoError(json['promoError']),
    promoShortfallPaise: json['promoShortfallPaise'] as num?,
    minOrderShortfallPaise: json['minOrderShortfallPaise'] as num?,
    canPlaceOrder: json['canPlaceOrder'] as bool,
    referralApplied: json['referralApplied'] as bool,
    referralError: QuoteDto._read_referralError(json['referralError']),
    additionalProperties: QuoteDto._extras(json, 'additionalProperties') == null
        ? const {}
        : QuoteDto._readExtras(QuoteDto._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$QuoteDtoToJson(QuoteDto instance) => <String, dynamic>{
  'lines': instance.lines.map((e) => e.toJson()).toList(),
  'subtotalPaise': instance.subtotalPaise,
  'discountPaise': instance.discountPaise,
  'deliveryFeePaise': instance.deliveryFeePaise,
  'expressFeePaise': instance.expressFeePaise,
  'expressAvailable': instance.expressAvailable,
  'totalPaise': instance.totalPaise,
  'freeTravelShortfallPaise': instance.freeTravelShortfallPaise,
  'promoCode': instance.promoCode,
  'promoError': ?QuoteDto._write_promoError(instance.promoError),
  'promoShortfallPaise': instance.promoShortfallPaise,
  'minOrderShortfallPaise': instance.minOrderShortfallPaise,
  'canPlaceOrder': instance.canPlaceOrder,
  'referralApplied': instance.referralApplied,
  'referralError': ?QuoteDto._write_referralError(instance.referralError),
};
