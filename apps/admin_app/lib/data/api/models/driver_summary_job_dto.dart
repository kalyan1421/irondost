// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'driver_summary_job_dto_leg.dart';

part 'driver_summary_job_dto.g.dart';

@JsonSerializable()
class DriverSummaryJobDto {
  const DriverSummaryJobDto({
    required this.orderId,
    required this.orderNumber,
    required this.leg,
    required this.doneAt,
    required this.cashCollectedPaise,
  });

  factory DriverSummaryJobDto.fromJson(Map<String, Object?> json) =>
      _$DriverSummaryJobDtoFromJson(json);

  final String orderId;
  final String orderNumber;
  final DriverSummaryJobDtoLeg leg;

  /// When it was marked done (ISO instant).
  final String doneAt;

  /// Cash this partner recorded at this delivery (0 for pickups and prepaid orders).
  final num cashCollectedPaise;

  Map<String, Object?> toJson() => _$DriverSummaryJobDtoToJson(this);
}
