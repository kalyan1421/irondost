// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'create_staff_dto_role.dart';

part 'create_staff_dto.g.dart';

@JsonSerializable()
class CreateStaffDto {
  const CreateStaffDto({
    required this.phone,
    required this.name,
    required this.role,
  });

  factory CreateStaffDto.fromJson(Map<String, Object?> json) =>
      _$CreateStaffDtoFromJson(json);

  final String phone;
  final String name;
  final CreateStaffDtoRole role;

  Map<String, Object?> toJson() => _$CreateStaffDtoToJson(this);
}
