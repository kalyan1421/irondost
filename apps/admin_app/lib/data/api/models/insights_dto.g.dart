// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'insights_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InsightsDto _$InsightsDtoFromJson(Map<String, dynamic> json) => InsightsDto(
  from: json['from'] as String,
  to: json['to'] as String,
  customers: CustomerInsightsDto.fromJson(
    json['customers'] as Map<String, dynamic>,
  ),
  onTime: OnTimeInsightsDto.fromJson(json['onTime'] as Map<String, dynamic>),
  localities: (json['localities'] as List<dynamic>)
      .map((e) => LocalityInsightDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  funnel: FunnelInsightsDto.fromJson(json['funnel'] as Map<String, dynamic>),
  ratings: RatingInsightsDto.fromJson(json['ratings'] as Map<String, dynamic>),
  generatedAt: DateTime.parse(json['generatedAt'] as String),
);

Map<String, dynamic> _$InsightsDtoToJson(InsightsDto instance) =>
    <String, dynamic>{
      'from': instance.from,
      'to': instance.to,
      'customers': instance.customers,
      'onTime': instance.onTime,
      'localities': instance.localities,
      'funnel': instance.funnel,
      'ratings': instance.ratings,
      'generatedAt': instance.generatedAt.toIso8601String(),
    };
