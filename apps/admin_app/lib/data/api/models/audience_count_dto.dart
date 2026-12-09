// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'audience_count_dto.g.dart';

@JsonSerializable()
class AudienceCountDto {
  const AudienceCountDto({
    required this.customers,
    required this.reachable,
  });
  
  factory AudienceCountDto.fromJson(Map<String, Object?> json) => _$AudienceCountDtoFromJson(json);
  
  /// Customers who match
  final num customers;

  /// Of those, how many have the app registered for notifications
  final num reachable;

  Map<String, Object?> toJson() => _$AudienceCountDtoToJson(this);
}
