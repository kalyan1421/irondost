// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'live_activity_token_dto.g.dart';

@JsonSerializable()
class LiveActivityTokenDto {
  const LiveActivityTokenDto({
    required this.fcmToken,
    required this.activityToken,
  });
  
  factory LiveActivityTokenDto.fromJson(Map<String, Object?> json) => _$LiveActivityTokenDtoFromJson(json);
  
  final String fcmToken;
  final String activityToken;

  Map<String, Object?> toJson() => _$LiveActivityTokenDtoToJson(this);
}
