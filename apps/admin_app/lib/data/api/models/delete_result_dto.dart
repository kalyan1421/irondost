// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'delete_result_dto.g.dart';

@JsonSerializable()
class DeleteResultDto {
  const DeleteResultDto({
    required this.deleted,
  });
  
  factory DeleteResultDto.fromJson(Map<String, Object?> json) => _$DeleteResultDtoFromJson(json);
  
  /// false when the record was kept but deactivated because orders use it
  final bool deleted;

  Map<String, Object?> toJson() => _$DeleteResultDtoToJson(this);
}
