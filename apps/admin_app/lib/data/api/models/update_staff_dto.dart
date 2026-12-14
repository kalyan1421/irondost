// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'update_staff_dto_role.dart';

part 'update_staff_dto.g.dart';

@JsonSerializable()
class UpdateStaffDto {
  const UpdateStaffDto({
    this.name,
    this.role,
    this.isActive,
  });
  
  factory UpdateStaffDto.fromJson(Map<String, Object?> json) => _$UpdateStaffDtoFromJson(json);
  
  final String? name;
  final UpdateStaffDtoRole? role;
  final bool? isActive;

  Map<String, Object?> toJson() => _$UpdateStaffDtoToJson(this);
}
