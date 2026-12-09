// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'reject_upi_dto.g.dart';

@JsonSerializable()
class RejectUpiDto {
  const RejectUpiDto({
    required this.reason,
  });
  
  factory RejectUpiDto.fromJson(Map<String, Object?> json) => _$RejectUpiDtoFromJson(json);
  
  final String reason;

  Map<String, Object?> toJson() => _$RejectUpiDtoToJson(this);
}
