// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'receive_cash_handover_dto.g.dart';

@JsonSerializable()
class ReceiveCashHandoverDto {
  const ReceiveCashHandoverDto({
    required this.receivedAmountPaise,
    this.note,
  });
  
  factory ReceiveCashHandoverDto.fromJson(Map<String, Object?> json) => _$ReceiveCashHandoverDtoFromJson(json);
  
  /// What staff counted. The handover amount marks it RECEIVED; any other amount DISPUTED.
  final num receivedAmountPaise;
  final String? note;

  Map<String, Object?> toJson() => _$ReceiveCashHandoverDtoToJson(this);
}
