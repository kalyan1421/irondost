// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'create_driver_dto.g.dart';

@JsonSerializable()
class CreateDriverDto {
  const CreateDriverDto({
    required this.phone,
    required this.name,
    this.vehicleNumber,
    this.licenseNumber,
  });

  factory CreateDriverDto.fromJson(Map<String, Object?> json) =>
      _$CreateDriverDtoFromJson(json);

  final String phone;
  final String name;
  final String? vehicleNumber;
  final String? licenseNumber;

  Map<String, Object?> toJson() => _$CreateDriverDtoToJson(this);
}
