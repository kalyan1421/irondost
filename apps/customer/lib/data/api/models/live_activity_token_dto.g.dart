// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'live_activity_token_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LiveActivityTokenDto _$LiveActivityTokenDtoFromJson(
  Map<String, dynamic> json,
) => LiveActivityTokenDto(
  fcmToken: json['fcmToken'] as String,
  activityToken: json['activityToken'] as String,
);

Map<String, dynamic> _$LiveActivityTokenDtoToJson(
  LiveActivityTokenDto instance,
) => <String, dynamic>{
  'fcmToken': instance.fcmToken,
  'activityToken': instance.activityToken,
};
