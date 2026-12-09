// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'update_banner_dto.g.dart';

@JsonSerializable()
class UpdateBannerDto {
  const UpdateBannerDto({
    this.sortOrder = 0,
    this.isActive = true,
    this.imageUrl,
    this.title,
    this.linkUrl,
  });

  factory UpdateBannerDto.fromJson(Map<String, Object?> json) =>
      _$UpdateBannerDtoFromJson(json);

  final String? imageUrl;
  final String? title;

  /// Deep link or web URL opened on tap
  final String? linkUrl;
  final num sortOrder;
  final bool isActive;

  Map<String, Object?> toJson() => _$UpdateBannerDtoToJson(this);
}
