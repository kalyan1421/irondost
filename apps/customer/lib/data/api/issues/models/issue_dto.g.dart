// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'issue_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IssueDto _$IssueDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'orderId',
      'orderNumber',
      'category',
      'status',
      'description',
      'photoUrls',
      'firstResponseDueAt',
      'acknowledgedAt',
      'resolvedAt',
      'resolutionNote',
      'compensationPaise',
      'createdAt',
      'updatedAt',
      'messages',
    ],
    disallowNullValues: const [
      'id',
      'orderId',
      'orderNumber',
      'category',
      'status',
      'description',
      'photoUrls',
      'createdAt',
      'updatedAt',
      'messages',
    ],
  );
  return IssueDto(
    id: json['id'] as String,
    orderId: json['orderId'] as String,
    orderNumber: json['orderNumber'] as String,
    category: IssueDto._read_category(json['category']),
    status: IssueDto._read_status(json['status']),
    description: json['description'] as String,
    photoUrls: (json['photoUrls'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    firstResponseDueAt: IssueDto._read_firstResponseDueAt(
      json['firstResponseDueAt'],
    ),
    acknowledgedAt: IssueDto._read_acknowledgedAt(json['acknowledgedAt']),
    resolvedAt: IssueDto._read_resolvedAt(json['resolvedAt']),
    resolutionNote: json['resolutionNote'] as String?,
    compensationPaise: json['compensationPaise'] as num?,
    handledById: json['handledById'] as String?,
    refundId: json['refundId'] as String?,
    createdAt: IssueDto._read_createdAt(json['createdAt']),
    updatedAt: IssueDto._read_updatedAt(json['updatedAt']),
    messages: (json['messages'] as List<dynamic>)
        .map((e) => IssueMessageDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: IssueDto._extras(json, 'additionalProperties') == null
        ? const {}
        : IssueDto._readExtras(IssueDto._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$IssueDtoToJson(IssueDto instance) => <String, dynamic>{
  'id': instance.id,
  'orderId': instance.orderId,
  'orderNumber': instance.orderNumber,
  'category': ?IssueDto._write_category(instance.category),
  'status': ?IssueDto._write_status(instance.status),
  'description': instance.description,
  'photoUrls': instance.photoUrls,
  'firstResponseDueAt': IssueDto._write_firstResponseDueAt(
    instance.firstResponseDueAt,
  ),
  'acknowledgedAt': IssueDto._write_acknowledgedAt(instance.acknowledgedAt),
  'resolvedAt': IssueDto._write_resolvedAt(instance.resolvedAt),
  'resolutionNote': instance.resolutionNote,
  'compensationPaise': instance.compensationPaise,
  'handledById': ?instance.handledById,
  'refundId': ?instance.refundId,
  'createdAt': ?IssueDto._write_createdAt(instance.createdAt),
  'updatedAt': ?IssueDto._write_updatedAt(instance.updatedAt),
  'messages': instance.messages.map((e) => e.toJson()).toList(),
};
