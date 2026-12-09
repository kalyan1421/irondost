// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dues_summary_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DuesSummaryDto _$DuesSummaryDtoFromJson(Map<String, dynamic> json) =>
    DuesSummaryDto(
      totalDuePaise: json['totalDuePaise'] as num,
      count: json['count'] as num,
      oldestDays: json['oldestDays'] as num,
    );

Map<String, dynamic> _$DuesSummaryDtoToJson(DuesSummaryDto instance) =>
    <String, dynamic>{
      'totalDuePaise': instance.totalDuePaise,
      'count': instance.count,
      'oldestDays': instance.oldestDays,
    };
