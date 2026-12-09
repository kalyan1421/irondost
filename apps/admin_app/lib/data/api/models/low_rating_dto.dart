// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'low_rating_dto.g.dart';

@JsonSerializable()
class LowRatingDto {
  const LowRatingDto({
    required this.orderId,
    required this.orderNumber,
    required this.stars,
    required this.comment,
    required this.customerName,
    required this.createdAt,
  });

  factory LowRatingDto.fromJson(Map<String, Object?> json) =>
      _$LowRatingDtoFromJson(json);

  final String orderId;
  final String orderNumber;
  final num stars;
  final String? comment;
  final String? customerName;
  final DateTime createdAt;

  Map<String, Object?> toJson() => _$LowRatingDtoToJson(this);
}
