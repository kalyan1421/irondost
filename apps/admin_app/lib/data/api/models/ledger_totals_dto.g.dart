// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_totals_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LedgerTotalsDto _$LedgerTotalsDtoFromJson(
  Map<String, dynamic> json,
) => LedgerTotalsDto(
  captured: LedgerAmountDto.fromJson(json['captured'] as Map<String, dynamic>),
  refunded: LedgerAmountDto.fromJson(json['refunded'] as Map<String, dynamic>),
  refundPending: LedgerAmountDto.fromJson(
    json['refundPending'] as Map<String, dynamic>,
  ),
  failed: LedgerAmountDto.fromJson(json['failed'] as Map<String, dynamic>),
);

Map<String, dynamic> _$LedgerTotalsDtoToJson(LedgerTotalsDto instance) =>
    <String, dynamic>{
      'captured': instance.captured,
      'refunded': instance.refunded,
      'refundPending': instance.refundPending,
      'failed': instance.failed,
    };
