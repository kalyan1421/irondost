// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'audit_entry_dto.dart';

part 'audit_page_dto.g.dart';

@JsonSerializable()
class AuditPageDto {
  const AuditPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory AuditPageDto.fromJson(Map<String, Object?> json) =>
      _$AuditPageDtoFromJson(json);

  final List<AuditEntryDto> items;
  final num page;
  final num pageSize;
  final num total;

  Map<String, Object?> toJson() => _$AuditPageDtoToJson(this);
}
