// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_staff_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateStaffDto _$CreateStaffDtoFromJson(Map<String, dynamic> json) =>
    CreateStaffDto(
      phone: json['phone'] as String,
      name: json['name'] as String,
      role: CreateStaffDtoRole.fromJson(json['role'] as String),
    );

Map<String, dynamic> _$CreateStaffDtoToJson(CreateStaffDto instance) =>
    <String, dynamic>{
      'phone': instance.phone,
      'name': instance.name,
      'role': instance.role,
    };
