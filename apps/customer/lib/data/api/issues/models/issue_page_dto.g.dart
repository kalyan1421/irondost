// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'issue_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IssuePageDto _$IssuePageDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'page', 'pageSize', 'total'],
    disallowNullValues: const ['items', 'page', 'pageSize', 'total'],
  );
  return IssuePageDto(
    items: (json['items'] as List<dynamic>)
        .map((e) => IssueDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    page: json['page'] as num,
    pageSize: json['pageSize'] as num,
    total: json['total'] as num,
    additionalProperties:
        IssuePageDto._extras(json, 'additionalProperties') == null
        ? const {}
        : IssuePageDto._readExtras(
            IssuePageDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$IssuePageDtoToJson(IssuePageDto instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
    };
