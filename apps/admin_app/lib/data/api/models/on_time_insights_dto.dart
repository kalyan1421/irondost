// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'on_time_rate_dto.dart';
import 'partner_on_time_dto.dart';

part 'on_time_insights_dto.g.dart';

@JsonSerializable()
class OnTimeInsightsDto {
  const OnTimeInsightsDto({
    required this.pickup,
    required this.delivery,
    required this.partners,
  });

  factory OnTimeInsightsDto.fromJson(Map<String, Object?> json) =>
      _$OnTimeInsightsDtoFromJson(json);

  /// Picked up by the end of the booked pickup window.
  final OnTimeRateDto pickup;

  /// Delivered by the end of the booked delivery window.
  final OnTimeRateDto delivery;
  final List<PartnerOnTimeDto> partners;

  Map<String, Object?> toJson() => _$OnTimeInsightsDtoToJson(this);
}
