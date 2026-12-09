// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'lapsed_counts_dto.g.dart';

@JsonSerializable()
class LapsedCountsDto {
  const LapsedCountsDto({
    required this.days30,
    required this.days60,
    required this.days90,
  });

  factory LapsedCountsDto.fromJson(Map<String, Object?> json) =>
      _$LapsedCountsDtoFromJson(json);

  /// Last order 30–59 days ago
  final num days30;

  /// Last order 60–89 days ago
  final num days60;

  /// Last order 90 or more days ago
  final num days90;

  Map<String, Object?> toJson() => _$LapsedCountsDtoToJson(this);
}
