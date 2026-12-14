// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'campaign_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CampaignDto _$CampaignDtoFromJson(Map<String, dynamic> json) => CampaignDto(
  id: json['id'] as String,
  title: json['title'] as String,
  body: json['body'] as String,
  imageUrl: json['imageUrl'] as String?,
  link: json['link'] as String?,
  audience: CampaignAudience.fromJson(json['audience'] as String),
  pincodes: (json['pincodes'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  inactiveDays: json['inactiveDays'] as num?,
  status: CampaignStatus.fromJson(json['status'] as String),
  scheduledAt: DateTime.parse(json['scheduledAt'] as String),
  sentAt: json['sentAt'] == null
      ? null
      : DateTime.parse(json['sentAt'] as String),
  recipientCount: json['recipientCount'] as num,
  deliveredCount: json['deliveredCount'] as num,
  failedCount: json['failedCount'] as num,
  noDeviceCount: json['noDeviceCount'] as num,
  error: json['error'] as String?,
  createdByName: json['createdByName'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$CampaignDtoToJson(CampaignDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'body': instance.body,
      'imageUrl': ?instance.imageUrl,
      'link': ?instance.link,
      'audience': instance.audience,
      'pincodes': instance.pincodes,
      'inactiveDays': ?instance.inactiveDays,
      'status': instance.status,
      'scheduledAt': instance.scheduledAt.toIso8601String(),
      'sentAt': ?instance.sentAt?.toIso8601String(),
      'recipientCount': instance.recipientCount,
      'deliveredCount': instance.deliveredCount,
      'failedCount': instance.failedCount,
      'noDeviceCount': instance.noDeviceCount,
      'error': ?instance.error,
      'createdByName': ?instance.createdByName,
      'createdAt': instance.createdAt.toIso8601String(),
    };
