// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'update_category_dto.g.dart';

@JsonSerializable()
class UpdateCategoryDto {
  const UpdateCategoryDto({
    this.sortOrder = 0,
    this.isActive = true,
    this.expressAllowed = false,
    this.name,
    this.slug,
    this.imageUrl,
    this.turnaroundHours,
  });

  factory UpdateCategoryDto.fromJson(Map<String, Object?> json) =>
      _$UpdateCategoryDtoFromJson(json);

  final String? name;
  final String? slug;
  final String? imageUrl;
  final num sortOrder;
  final bool isActive;

  /// Hours from pickup to the earliest delivery for this service. Null = the business-wide minimum turnaround.
  final num? turnaroundHours;

  /// This service can be done Express (next day). On for laundry and ironing; never for dry cleaning or home items.
  final bool expressAllowed;

  Map<String, Object?> toJson() => _$UpdateCategoryDtoToJson(this);
}
