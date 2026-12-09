// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'dues_summary_dto.g.dart';

@JsonSerializable()
class DuesSummaryDto {
  const DuesSummaryDto({
    required this.totalDuePaise,
    required this.count,
    required this.oldestDays,
  });

  factory DuesSummaryDto.fromJson(Map<String, Object?> json) =>
      _$DuesSummaryDtoFromJson(json);

  /// All money due on delivered orders, waived ones excluded, in paise.
  final num totalDuePaise;

  /// Orders in dues.
  final num count;

  /// Whole days since the oldest one was delivered; 0 when there are none.
  final num oldestDays;

  Map<String, Object?> toJson() => _$DuesSummaryDtoToJson(this);
}
