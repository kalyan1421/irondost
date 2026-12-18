// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'rating_tag.dart';

part 'order_rating_dto.g.dart';

@JsonSerializable()
class OrderRatingDto {
  const OrderRatingDto({
    required this.stars,
    required this.comment,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
  });
  
  factory OrderRatingDto.fromJson(Map<String, Object?> json) => _$OrderRatingDtoFromJson(json);
  
  final num stars;
  final String? comment;
  final List<RatingTag> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => _$OrderRatingDtoToJson(this);
}
