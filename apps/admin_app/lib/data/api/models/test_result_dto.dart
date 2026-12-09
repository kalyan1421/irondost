// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'test_result_dto.g.dart';

@JsonSerializable()
class TestResultDto {
  const TestResultDto({
    required this.delivered,
    required this.devices,
  });
  
  factory TestResultDto.fromJson(Map<String, Object?> json) => _$TestResultDtoFromJson(json);
  
  final bool delivered;

  /// Devices the test was sent to
  final num devices;

  Map<String, Object?> toJson() => _$TestResultDtoToJson(this);
}
