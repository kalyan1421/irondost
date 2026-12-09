// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'audit_entry_dto.g.dart';

@JsonSerializable()
class AuditEntryDto {
  const AuditEntryDto({
    required this.id,
    required this.action,
    required this.entity,
    required this.entityId,
    required this.actorId,
    required this.actorName,
    required this.data,
    required this.createdAt,
  });

  factory AuditEntryDto.fromJson(Map<String, Object?> json) =>
      _$AuditEntryDtoFromJson(json);

  final String id;
  final String action;
  final String entity;
  final String? entityId;
  final String? actorId;
  final String? actorName;
  final dynamic data;
  final DateTime createdAt;

  Map<String, Object?> toJson() => _$AuditEntryDtoToJson(this);
}
