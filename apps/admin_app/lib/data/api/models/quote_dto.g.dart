// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuoteDto _$QuoteDtoFromJson(Map<String, dynamic> json) => QuoteDto(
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
  promoError: json['promoError'] == null
      ? null
      : QuoteDtoPromoError.fromJson(json['promoError'] as String),
  promoShortfallPaise: json['promoShortfallPaise'] as num?,
  minOrderShortfallPaise: json['minOrderShortfallPaise'] as num?,
  canPlaceOrder: json['canPlaceOrder'] as bool,
  referralApplied: json['referralApplied'] as bool,
  referralError: json['referralError'] == null
      ? null
      : QuoteDtoReferralError.fromJson(json['referralError'] as String),
);

Map<String, dynamic> _$QuoteDtoToJson(QuoteDto instance) => <String, dynamic>{
  'lines': instance.lines,
  'subtotalPaise': instance.subtotalPaise,
  'discountPaise': instance.discountPaise,
  'deliveryFeePaise': instance.deliveryFeePaise,
  'expressFeePaise': instance.expressFeePaise,
  'expressAvailable': instance.expressAvailable,
  'totalPaise': instance.totalPaise,
  'freeTravelShortfallPaise': ?instance.freeTravelShortfallPaise,
  'promoCode': ?instance.promoCode,
  'promoError': ?instance.promoError,
  'promoShortfallPaise': ?instance.promoShortfallPaise,
  'minOrderShortfallPaise': ?instance.minOrderShortfallPaise,
  'canPlaceOrder': instance.canPlaceOrder,
  'referralApplied': instance.referralApplied,
  'referralError': ?instance.referralError,
};
