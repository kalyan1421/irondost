// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'low_rating_dto.dart';
import 'partner_rating_dto.dart';

part 'rating_insights_dto.g.dart';

@JsonSerializable()
class RatingInsightsDto {
  const RatingInsightsDto({
    required this.count,
    required this.averageStars,
    required this.distribution,
    required this.partners,
    required this.low,
  });

  factory RatingInsightsDto.fromJson(Map<String, Object?> json) =>
      _$RatingInsightsDtoFromJson(json);

  final num count;
  final num? averageStars;

  /// Count per star, index 0 = 1★ … index 4 = 5★.
  final List<num> distribution;
  final List<PartnerRatingDto> partners;

  /// The last 20 ratings of 3★ or fewer, newest first.
  final List<LowRatingDto> low;

  Map<String, Object?> toJson() => _$RatingInsightsDtoToJson(this);
}
