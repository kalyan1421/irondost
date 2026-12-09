// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assign_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AssignDto _$AssignDtoFromJson(Map<String, dynamic> json) => AssignDto(
  leg: DispatchLeg.fromJson(json['leg'] as String),
  driverId: json['driverId'] as String,
);

Map<String, dynamic> _$AssignDtoToJson(AssignDto instance) => <String, dynamic>{
  'leg': instance.leg,
  'driverId': instance.driverId,
};
