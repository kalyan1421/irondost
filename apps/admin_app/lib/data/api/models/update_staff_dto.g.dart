// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_staff_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateStaffDto _$UpdateStaffDtoFromJson(Map<String, dynamic> json) =>
    UpdateStaffDto(
      name: json['name'] as String?,
      role: json['role'] == null
          ? null
          : UpdateStaffDtoRole.fromJson(json['role'] as String),
      isActive: json['isActive'] as bool?,
    );

Map<String, dynamic> _$UpdateStaffDtoToJson(UpdateStaffDto instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'role': ?instance.role,
      'isActive': ?instance.isActive,
    };
