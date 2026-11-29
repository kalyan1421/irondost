// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'rate_order_dto.g.dart';

@JsonSerializable()
class RateOrderDto {
  const RateOrderDto({
    required this.stars,
    this.comment,
  });
  
  factory RateOrderDto.fromJson(Map<String, Object?> json) => _$RateOrderDtoFromJson(json);
  
  final num stars;
  final String? comment;

  Map<String, Object?> toJson() => _$RateOrderDtoToJson(this);
}
