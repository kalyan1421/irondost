// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_summary_job_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DriverSummaryJobDto _$DriverSummaryJobDtoFromJson(Map<String, dynamic> json) =>
    DriverSummaryJobDto(
      orderId: json['orderId'] as String,
      orderNumber: json['orderNumber'] as String,
      leg: DriverSummaryJobDtoLeg.fromJson(json['leg'] as String),
      doneAt: json['doneAt'] as String,
      cashCollectedPaise: json['cashCollectedPaise'] as num,
    );

Map<String, dynamic> _$DriverSummaryJobDtoToJson(
  DriverSummaryJobDto instance,
) => <String, dynamic>{
  'orderId': instance.orderId,
  'orderNumber': instance.orderNumber,
  'leg': instance.leg,
  'doneAt': instance.doneAt,
  'cashCollectedPaise': instance.cashCollectedPaise,
};
