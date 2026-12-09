// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_intake_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderIntakeDto _$OrderIntakeDtoFromJson(Map<String, dynamic> json) =>
    OrderIntakeDto(
      count: json['count'] as num,
      note: json['note'] as String?,
      photoUrls: (json['photoUrls'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      photoKeys: (json['photoKeys'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      recordedBy: json['recordedBy'] == null
          ? null
          : StaffRefDto.fromJson(json['recordedBy'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$OrderIntakeDtoToJson(OrderIntakeDto instance) =>
    <String, dynamic>{
      'count': instance.count,
      'note': ?instance.note,
      'photoUrls': instance.photoUrls,
      'photoKeys': ?instance.photoKeys,
      'recordedAt': instance.recordedAt.toIso8601String(),
      'recordedBy': ?instance.recordedBy,
    };
