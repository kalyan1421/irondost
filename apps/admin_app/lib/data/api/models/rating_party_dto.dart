// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'rating_party_dto.g.dart';

@JsonSerializable()
class RatingPartyDto {
  const RatingPartyDto({
    required this.id,
    required this.name,
  });
  
  factory RatingPartyDto.fromJson(Map<String, Object?> json) => _$RatingPartyDtoFromJson(json);
  
  final String id;
  final String? name;

  Map<String, Object?> toJson() => _$RatingPartyDtoToJson(this);
}
