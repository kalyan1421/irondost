// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'waive_dues_dto.g.dart';

@JsonSerializable()
class WaiveDuesDto {
  const WaiveDuesDto({
    required this.reason,
  });
  
  factory WaiveDuesDto.fromJson(Map<String, Object?> json) => _$WaiveDuesDtoFromJson(json);
  
  /// Why the money still due is let go. Kept on the order, its history and the audit log.
  final String reason;

  Map<String, Object?> toJson() => _$WaiveDuesDtoToJson(this);
}
