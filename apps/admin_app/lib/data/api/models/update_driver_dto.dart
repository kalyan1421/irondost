// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'update_driver_dto.g.dart';

@JsonSerializable()
class UpdateDriverDto {
  const UpdateDriverDto({
    this.phone,
    this.name,
    this.vehicleNumber,
    this.licenseNumber,
    this.isActive,
  });

  factory UpdateDriverDto.fromJson(Map<String, Object?> json) =>
      _$UpdateDriverDtoFromJson(json);

  final String? phone;
  final String? name;
  final String? vehicleNumber;
  final String? licenseNumber;
  final bool? isActive;

  Map<String, Object?> toJson() => _$UpdateDriverDtoToJson(this);
}
