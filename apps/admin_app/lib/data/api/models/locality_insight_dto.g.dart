// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'locality_insight_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LocalityInsightDto _$LocalityInsightDtoFromJson(Map<String, dynamic> json) =>
    LocalityInsightDto(
      pincode: json['pincode'] as String,
      area: json['area'] as String?,
      orders: json['orders'] as num,
      revenuePaise: json['revenuePaise'] as num,
      averageBasketPaise: json['averageBasketPaise'] as num,
    );

Map<String, dynamic> _$LocalityInsightDtoToJson(LocalityInsightDto instance) =>
    <String, dynamic>{
      'pincode': instance.pincode,
      'area': ?instance.area,
      'orders': instance.orders,
      'revenuePaise': instance.revenuePaise,
      'averageBasketPaise': instance.averageBasketPaise,
    };
