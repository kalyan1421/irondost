// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'on_time_insights_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OnTimeInsightsDto _$OnTimeInsightsDtoFromJson(Map<String, dynamic> json) =>
    OnTimeInsightsDto(
      pickup: OnTimeRateDto.fromJson(json['pickup'] as Map<String, dynamic>),
      delivery: OnTimeRateDto.fromJson(
        json['delivery'] as Map<String, dynamic>,
      ),
      partners: (json['partners'] as List<dynamic>)
          .map((e) => PartnerOnTimeDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$OnTimeInsightsDtoToJson(OnTimeInsightsDto instance) =>
    <String, dynamic>{
      'pickup': instance.pickup,
      'delivery': instance.delivery,
      'partners': instance.partners,
    };
