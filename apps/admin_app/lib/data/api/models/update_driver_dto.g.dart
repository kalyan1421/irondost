// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_driver_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateDriverDto _$UpdateDriverDtoFromJson(Map<String, dynamic> json) =>
    UpdateDriverDto(
      phone: json['phone'] as String?,
      name: json['name'] as String?,
      vehicleNumber: json['vehicleNumber'] as String?,
      licenseNumber: json['licenseNumber'] as String?,
      isActive: json['isActive'] as bool?,
    );

Map<String, dynamic> _$UpdateDriverDtoToJson(UpdateDriverDto instance) =>
    <String, dynamic>{
      'phone': ?instance.phone,
      'name': ?instance.name,
      'vehicleNumber': ?instance.vehicleNumber,
      'licenseNumber': ?instance.licenseNumber,
      'isActive': ?instance.isActive,
    };
