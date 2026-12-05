// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_issue_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateIssueDto _$CreateIssueDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['category', 'description'],
    disallowNullValues: const ['category', 'description', 'photoUrls'],
  );
  return CreateIssueDto(
    category: CreateIssueDto._read_category(json['category']),
    description: json['description'] as String,
    photoUrls: (json['photoUrls'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        CreateIssueDto._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateIssueDto._readExtras(
            CreateIssueDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateIssueDtoToJson(CreateIssueDto instance) =>
    <String, dynamic>{
      'category': ?CreateIssueDto._write_category(instance.category),
      'description': instance.description,
      'photoUrls': ?instance.photoUrls,
    };
