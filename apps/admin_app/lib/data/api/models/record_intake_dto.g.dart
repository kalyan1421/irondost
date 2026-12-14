// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record_intake_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RecordIntakeDto _$RecordIntakeDtoFromJson(Map<String, dynamic> json) =>
    RecordIntakeDto(
      count: json['count'] as num,
      photoKeys: (json['photoKeys'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$RecordIntakeDtoToJson(RecordIntakeDto instance) =>
    <String, dynamic>{
      'count': instance.count,
      'note': ?instance.note,
      'photoKeys': instance.photoKeys,
    };
