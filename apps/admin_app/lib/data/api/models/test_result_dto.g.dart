// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'test_result_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TestResultDto _$TestResultDtoFromJson(Map<String, dynamic> json) =>
    TestResultDto(
      delivered: json['delivered'] as bool,
      devices: json['devices'] as num,
    );

Map<String, dynamic> _$TestResultDtoToJson(TestResultDto instance) =>
    <String, dynamic>{
      'delivered': instance.delivered,
      'devices': instance.devices,
    };
