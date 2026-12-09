// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'on_time_rate_dto.g.dart';

@JsonSerializable()
class OnTimeRateDto {
  const OnTimeRateDto({
    required this.total,
    required this.onTime,
    required this.rate,
  });

  factory OnTimeRateDto.fromJson(Map<String, Object?> json) =>
      _$OnTimeRateDtoFromJson(json);

  /// Legs counted (picked up / delivered in the range).
  final num total;
  final num onTime;

  /// onTime / total, 0–1. Null when total is 0.
  final num? rate;

  Map<String, Object?> toJson() => _$OnTimeRateDtoToJson(this);
}
