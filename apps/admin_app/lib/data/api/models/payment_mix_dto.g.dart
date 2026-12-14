// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_mix_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentMixDto _$PaymentMixDtoFromJson(Map<String, dynamic> json) =>
    PaymentMixDto(
      from: json['from'] as String,
      to: json['to'] as String,
      buckets: (json['buckets'] as List<dynamic>)
          .map((e) => PaymentMixRowDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      avgDaysToCollect: json['avgDaysToCollect'] as num?,
    );

Map<String, dynamic> _$PaymentMixDtoToJson(PaymentMixDto instance) =>
    <String, dynamic>{
      'from': instance.from,
      'to': instance.to,
      'buckets': instance.buckets,
      'avgDaysToCollect': ?instance.avgDaysToCollect,
    };
