// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audit_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AuditPageDto _$AuditPageDtoFromJson(Map<String, dynamic> json) => AuditPageDto(
  items: (json['items'] as List<dynamic>)
      .map((e) => AuditEntryDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  page: json['page'] as num,
  pageSize: json['pageSize'] as num,
  total: json['total'] as num,
);

Map<String, dynamic> _$AuditPageDtoToJson(AuditPageDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
    };
