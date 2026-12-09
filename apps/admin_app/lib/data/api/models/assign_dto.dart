// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'dispatch_leg.dart';

part 'assign_dto.g.dart';

@JsonSerializable()
class AssignDto {
  const AssignDto({
    required this.leg,
    required this.driverId,
  });
  
  factory AssignDto.fromJson(Map<String, Object?> json) => _$AssignDtoFromJson(json);
  
  final DispatchLeg leg;
  final String driverId;

  Map<String, Object?> toJson() => _$AssignDtoToJson(this);
}
