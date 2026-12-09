// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'record_intake_dto.g.dart';

@JsonSerializable()
class RecordIntakeDto {
  const RecordIntakeDto({
    required this.count,
    required this.photoKeys,
    this.note,
  });

  factory RecordIntakeDto.fromJson(Map<String, Object?> json) =>
      _$RecordIntakeDtoFromJson(json);

  /// Pieces counted at pickup
  final num count;
  final String? note;

  /// Keys returned by POST /v1/admin/uploads/intake-photos, not yet on another order. Replaces the saved photos.
  final List<String> photoKeys;

  Map<String, Object?> toJson() => _$RecordIntakeDtoToJson(this);
}
