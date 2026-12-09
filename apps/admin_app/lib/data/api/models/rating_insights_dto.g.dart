// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rating_insights_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RatingInsightsDto _$RatingInsightsDtoFromJson(Map<String, dynamic> json) =>
    RatingInsightsDto(
      count: json['count'] as num,
      averageStars: json['averageStars'] as num?,
      distribution: (json['distribution'] as List<dynamic>)
          .map((e) => e as num)
          .toList(),
      partners: (json['partners'] as List<dynamic>)
          .map((e) => PartnerRatingDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      low: (json['low'] as List<dynamic>)
          .map((e) => LowRatingDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$RatingInsightsDtoToJson(RatingInsightsDto instance) =>
    <String, dynamic>{
      'count': instance.count,
      'averageStars': ?instance.averageStars,
      'distribution': instance.distribution,
      'partners': instance.partners,
      'low': instance.low,
    };
