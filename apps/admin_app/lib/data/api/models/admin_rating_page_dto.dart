// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'admin_rating_dto.dart';

part 'admin_rating_page_dto.g.dart';

@JsonSerializable()
class AdminRatingPageDto {
  const AdminRatingPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.averageStars,
  });

  factory AdminRatingPageDto.fromJson(Map<String, Object?> json) =>
      _$AdminRatingPageDtoFromJson(json);

  final List<AdminRatingDto> items;
  final num page;
  final num pageSize;
  final num total;

  /// Average stars over every rating matching the filters (not just this page). Null when there are none.
  final num? averageStars;

  Map<String, Object?> toJson() => _$AdminRatingPageDtoToJson(this);
}
