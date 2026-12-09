// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'staff_ref_dto.dart';

part 'delivery_photo_dto.g.dart';

@JsonSerializable()
class DeliveryPhotoDto {
  const DeliveryPhotoDto({
    required this.url,
    required this.takenAt,
    this.takenBy,
  });

  factory DeliveryPhotoDto.fromJson(Map<String, Object?> json) =>
      _$DeliveryPhotoDtoFromJson(json);

  /// Full-size URL: a short-lived signed link when photos are private.
  final String url;
  final DateTime takenAt;

  /// The partner who took it. Admin view only.
  final StaffRefDto? takenBy;

  Map<String, Object?> toJson() => _$DeliveryPhotoDtoToJson(this);
}
