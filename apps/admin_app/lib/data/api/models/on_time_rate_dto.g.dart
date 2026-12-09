// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'on_time_rate_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OnTimeRateDto _$OnTimeRateDtoFromJson(Map<String, dynamic> json) =>
    OnTimeRateDto(
      total: json['total'] as num,
      onTime: json['onTime'] as num,
      rate: json['rate'] as num?,
    );

Map<String, dynamic> _$OnTimeRateDtoToJson(OnTimeRateDto instance) =>
    <String, dynamic>{
      'total': instance.total,
      'onTime': instance.onTime,
      'rate': ?instance.rate,
    };
