// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lapsed_counts_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LapsedCountsDto _$LapsedCountsDtoFromJson(Map<String, dynamic> json) =>
    LapsedCountsDto(
      days30: json['days30'] as num,
      days60: json['days60'] as num,
      days90: json['days90'] as num,
    );

Map<String, dynamic> _$LapsedCountsDtoToJson(LapsedCountsDto instance) =>
    <String, dynamic>{
      'days30': instance.days30,
      'days60': instance.days60,
      'days90': instance.days90,
    };
