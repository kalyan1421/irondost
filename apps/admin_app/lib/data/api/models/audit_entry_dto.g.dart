// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audit_entry_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AuditEntryDto _$AuditEntryDtoFromJson(Map<String, dynamic> json) =>
    AuditEntryDto(
      id: json['id'] as String,
      action: json['action'] as String,
      entity: json['entity'] as String,
      entityId: json['entityId'] as String?,
      actorId: json['actorId'] as String?,
      actorName: json['actorName'] as String?,
      data: json['data'],
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$AuditEntryDtoToJson(AuditEntryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'action': instance.action,
      'entity': instance.entity,
      'entityId': ?instance.entityId,
      'actorId': ?instance.actorId,
      'actorName': ?instance.actorName,
      'data': ?instance.data,
      'createdAt': instance.createdAt.toIso8601String(),
    };
