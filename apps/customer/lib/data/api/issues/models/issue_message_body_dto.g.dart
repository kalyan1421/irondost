// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'issue_message_body_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IssueMessageBodyDto _$IssueMessageBodyDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['body'],
    disallowNullValues: const ['body'],
  );
  return IssueMessageBodyDto(
    body: json['body'] as String,
    additionalProperties:
        IssueMessageBodyDto._extras(json, 'additionalProperties') == null
        ? const {}
        : IssueMessageBodyDto._readExtras(
            IssueMessageBodyDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$IssueMessageBodyDtoToJson(
  IssueMessageBodyDto instance,
) => <String, dynamic>{'body': instance.body};
