// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'ledger_amount_dto.g.dart';

@JsonSerializable()
class LedgerAmountDto {
  const LedgerAmountDto({
    required this.count,
    required this.amountPaise,
  });
  
  factory LedgerAmountDto.fromJson(Map<String, Object?> json) => _$LedgerAmountDtoFromJson(json);
  
  final num count;

  /// Sum in paise
  final num amountPaise;

  Map<String, Object?> toJson() => _$LedgerAmountDtoToJson(this);
}
