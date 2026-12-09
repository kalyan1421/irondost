// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'driver_summary_job_dto.dart';

part 'driver_summary_dto.g.dart';

@JsonSerializable()
class DriverSummaryDto {
  const DriverSummaryDto({
    required this.date,
    required this.pickupsDone,
    required this.deliveriesDone,
    required this.cashCollectedPaise,
    required this.jobs,
  });

  factory DriverSummaryDto.fromJson(Map<String, Object?> json) =>
      _$DriverSummaryDtoFromJson(json);

  final String date;
  final num pickupsDone;
  final num deliveriesDone;
  final num cashCollectedPaise;

  /// Oldest first.
  final List<DriverSummaryJobDto> jobs;

  Map<String, Object?> toJson() => _$DriverSummaryDtoToJson(this);
}
