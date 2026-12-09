// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_refund_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateRefundDto _$CreateRefundDtoFromJson(Map<String, dynamic> json) =>
    CreateRefundDto(
      amountPaise: json['amountPaise'] as num,
      method: RefundMethod.fromJson(json['method'] as String),
      note: json['note'] as String,
    );

Map<String, dynamic> _$CreateRefundDtoToJson(CreateRefundDto instance) =>
    <String, dynamic>{
      'amountPaise': instance.amountPaise,
      'method': instance.method,
      'note': instance.note,
    };
