// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'locality_insight_dto.g.dart';

@JsonSerializable()
class LocalityInsightDto {
  const LocalityInsightDto({
    required this.pincode,
    required this.area,
    required this.orders,
    required this.revenuePaise,
    required this.averageBasketPaise,
  });

  factory LocalityInsightDto.fromJson(Map<String, Object?> json) =>
      _$LocalityInsightDtoFromJson(json);

  final String pincode;
  final String? area;
  final num orders;

  /// Sum of order totals, in paise.
  final num revenuePaise;
  final num averageBasketPaise;

  Map<String, Object?> toJson() => _$LocalityInsightDtoToJson(this);
}
