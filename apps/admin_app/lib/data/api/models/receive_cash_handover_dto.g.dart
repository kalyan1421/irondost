// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receive_cash_handover_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReceiveCashHandoverDto _$ReceiveCashHandoverDtoFromJson(
  Map<String, dynamic> json,
) => ReceiveCashHandoverDto(
  receivedAmountPaise: json['receivedAmountPaise'] as num,
  note: json['note'] as String?,
);

Map<String, dynamic> _$ReceiveCashHandoverDtoToJson(
  ReceiveCashHandoverDto instance,
) => <String, dynamic>{
  'receivedAmountPaise': instance.receivedAmountPaise,
  'note': ?instance.note,
};
