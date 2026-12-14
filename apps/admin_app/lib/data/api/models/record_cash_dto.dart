// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'record_cash_dto.g.dart';

@JsonSerializable()
class RecordCashDto {
  const RecordCashDto({
    required this.amountPaise,
  });
  
  factory RecordCashDto.fromJson(Map<String, Object?> json) => _$RecordCashDtoFromJson(json);
  
  /// Amount received, in paise
  final num amountPaise;

  Map<String, Object?> toJson() => _$RecordCashDtoToJson(this);
}
