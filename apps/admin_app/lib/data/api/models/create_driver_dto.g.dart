// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_driver_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateDriverDto _$CreateDriverDtoFromJson(Map<String, dynamic> json) =>
    CreateDriverDto(
      phone: json['phone'] as String,
      name: json['name'] as String,
      vehicleNumber: json['vehicleNumber'] as String?,
      licenseNumber: json['licenseNumber'] as String?,
    );

Map<String, dynamic> _$CreateDriverDtoToJson(CreateDriverDto instance) =>
    <String, dynamic>{
      'phone': instance.phone,
      'name': instance.name,
      'vehicleNumber': ?instance.vehicleNumber,
      'licenseNumber': ?instance.licenseNumber,
    };
