// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deliver_with_dues_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliverWithDuesDto _$DeliverWithDuesDtoFromJson(Map<String, dynamic> json) =>
    DeliverWithDuesDto(
      reason: json['reason'] as String,
      code: json['code'] as String?,
      withoutCodeReason: json['withoutCodeReason'] as String?,
      photoKeys: (json['photoKeys'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$DeliverWithDuesDtoToJson(DeliverWithDuesDto instance) =>
    <String, dynamic>{
      'reason': instance.reason,
      'code': ?instance.code,
      'withoutCodeReason': ?instance.withoutCodeReason,
      'photoKeys': ?instance.photoKeys,
    };
