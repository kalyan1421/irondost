// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'intake_photo_upload_dto.g.dart';

@JsonSerializable()
class IntakePhotoUploadDto {
  const IntakePhotoUploadDto({
    required this.key,
    required this.url,
  });
  
  factory IntakePhotoUploadDto.fromJson(Map<String, Object?> json) => _$IntakePhotoUploadDtoFromJson(json);
  
  /// Storage key to send in photoKeys
  final String key;

  /// URL for a thumbnail: a short-lived signed link when photos are private
  final String url;

  Map<String, Object?> toJson() => _$IntakePhotoUploadDtoToJson(this);
}
