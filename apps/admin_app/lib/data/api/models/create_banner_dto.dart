// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'create_banner_dto.g.dart';

@JsonSerializable()
class CreateBannerDto {
  const CreateBannerDto({
    required this.imageUrl,
    this.sortOrder = 0,
    this.isActive = true,
    this.title,
    this.linkUrl,
  });

  factory CreateBannerDto.fromJson(Map<String, Object?> json) =>
      _$CreateBannerDtoFromJson(json);

  final String imageUrl;
  final String? title;

  /// Deep link or web URL opened on tap
  final String? linkUrl;
  final num sortOrder;
  final bool isActive;

  Map<String, Object?> toJson() => _$CreateBannerDtoToJson(this);
}
