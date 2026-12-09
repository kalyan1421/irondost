// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_mix_row_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentMixRowDto _$PaymentMixRowDtoFromJson(Map<String, dynamic> json) =>
    PaymentMixRowDto(
      bucket: PaymentMixBucket.fromJson(json['bucket'] as String),
      count: json['count'] as num,
      amountPaise: json['amountPaise'] as num,
    );

Map<String, dynamic> _$PaymentMixRowDtoToJson(PaymentMixRowDto instance) =>
    <String, dynamic>{
      'bucket': instance.bucket,
      'count': instance.count,
      'amountPaise': instance.amountPaise,
    };
