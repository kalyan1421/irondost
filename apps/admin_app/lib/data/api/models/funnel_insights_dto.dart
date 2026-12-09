// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'funnel_insights_dto.g.dart';

@JsonSerializable()
class FunnelInsightsDto {
  const FunnelInsightsDto({
    required this.signedUp,
    required this.savedAddress,
    required this.placedOrder,
    required this.delivered,
    required this.secondOrder,
  });

  factory FunnelInsightsDto.fromJson(Map<String, Object?> json) =>
      _$FunnelInsightsDtoFromJson(json);

  final num signedUp;
  final num savedAddress;
  final num placedOrder;
  final num delivered;
  final num secondOrder;

  Map<String, Object?> toJson() => _$FunnelInsightsDtoToJson(this);
}
