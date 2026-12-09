// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_summary_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DriverSummaryDto _$DriverSummaryDtoFromJson(Map<String, dynamic> json) =>
    DriverSummaryDto(
      date: json['date'] as String,
      pickupsDone: json['pickupsDone'] as num,
      deliveriesDone: json['deliveriesDone'] as num,
      cashCollectedPaise: json['cashCollectedPaise'] as num,
      jobs: (json['jobs'] as List<dynamic>)
          .map((e) => DriverSummaryJobDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$DriverSummaryDtoToJson(DriverSummaryDto instance) =>
    <String, dynamic>{
      'date': instance.date,
      'pickupsDone': instance.pickupsDone,
      'deliveriesDone': instance.deliveriesDone,
      'cashCollectedPaise': instance.cashCollectedPaise,
      'jobs': instance.jobs,
    };
