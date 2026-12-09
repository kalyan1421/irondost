// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'partner_rating_dto.g.dart';

@JsonSerializable()
class PartnerRatingDto {
  const PartnerRatingDto({
    required this.driverId,
    required this.name,
    required this.count,
    required this.averageStars,
  });

  factory PartnerRatingDto.fromJson(Map<String, Object?> json) =>
      _$PartnerRatingDtoFromJson(json);

  final String driverId;
  final String? name;

  /// Ratings of orders this partner picked up or delivered.
  final num count;
  final num averageStars;

  Map<String, Object?> toJson() => _$PartnerRatingDtoToJson(this);
}
