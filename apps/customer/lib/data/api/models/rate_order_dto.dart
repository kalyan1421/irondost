// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'rating_tag.dart';

part 'rate_order_dto.g.dart';

@JsonSerializable()
class RateOrderDto {
  const RateOrderDto({
    required this.stars,
    this.comment,
    this.tags,
  });
  
  factory RateOrderDto.fromJson(Map<String, Object?> json) => _$RateOrderDtoFromJson(json);
  
  final num stars;
  final String? comment;

  /// What stood out. Replaces the earlier tags.
  final List<RatingTag>? tags;

  Map<String, Object?> toJson() => _$RateOrderDtoToJson(this);
}
