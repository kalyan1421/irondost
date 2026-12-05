// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'issue_message_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IssueMessageDto _$IssueMessageDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'fromStaff', 'body', 'createdAt'],
    disallowNullValues: const ['id', 'fromStaff', 'body', 'createdAt'],
  );
  return IssueMessageDto(
    id: json['id'] as String,
    fromStaff: json['fromStaff'] as bool,
    body: json['body'] as String,
    createdAt: IssueMessageDto._read_createdAt(json['createdAt']),
    additionalProperties:
        IssueMessageDto._extras(json, 'additionalProperties') == null
        ? const {}
        : IssueMessageDto._readExtras(
            IssueMessageDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$IssueMessageDtoToJson(IssueMessageDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'fromStaff': instance.fromStaff,
      'body': instance.body,
      'createdAt': ?IssueMessageDto._write_createdAt(instance.createdAt),
    };
