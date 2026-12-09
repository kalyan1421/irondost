// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'customer_insights_dto.dart';
import 'funnel_insights_dto.dart';
import 'locality_insight_dto.dart';
import 'on_time_insights_dto.dart';
import 'rating_insights_dto.dart';

part 'insights_dto.g.dart';

@JsonSerializable()
class InsightsDto {
  const InsightsDto({
    required this.from,
    required this.to,
    required this.customers,
    required this.onTime,
    required this.localities,
    required this.funnel,
    required this.ratings,
    required this.generatedAt,
  });

  factory InsightsDto.fromJson(Map<String, Object?> json) =>
      _$InsightsDtoFromJson(json);

  final String from;
  final String to;
  final CustomerInsightsDto customers;
  final OnTimeInsightsDto onTime;

  /// Busiest first.
  final List<LocalityInsightDto> localities;
  final FunnelInsightsDto funnel;
  final RatingInsightsDto ratings;
  final DateTime generatedAt;

  Map<String, Object?> toJson() => _$InsightsDtoToJson(this);
}
