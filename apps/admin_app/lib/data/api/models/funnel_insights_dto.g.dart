// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'funnel_insights_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FunnelInsightsDto _$FunnelInsightsDtoFromJson(Map<String, dynamic> json) =>
    FunnelInsightsDto(
      signedUp: json['signedUp'] as num,
      savedAddress: json['savedAddress'] as num,
      placedOrder: json['placedOrder'] as num,
      delivered: json['delivered'] as num,
      secondOrder: json['secondOrder'] as num,
    );

Map<String, dynamic> _$FunnelInsightsDtoToJson(FunnelInsightsDto instance) =>
    <String, dynamic>{
      'signedUp': instance.signedUp,
      'savedAddress': instance.savedAddress,
      'placedOrder': instance.placedOrder,
      'delivered': instance.delivered,
      'secondOrder': instance.secondOrder,
    };
