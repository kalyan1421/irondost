// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'test_campaign_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TestCampaignDto _$TestCampaignDtoFromJson(Map<String, dynamic> json) =>
    TestCampaignDto(
      audience: CampaignAudience.fromJson(json['audience'] as String),
      title: json['title'] as String,
      body: json['body'] as String,
      phone: json['phone'] as String,
      pincodes: (json['pincodes'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      inactiveDays: json['inactiveDays'] as num?,
      imageUrl: json['imageUrl'] as String?,
      link: json['link'] as String?,
      scheduledAt: json['scheduledAt'] == null
          ? null
          : DateTime.parse(json['scheduledAt'] as String),
      clientRequestId: json['clientRequestId'] as String?,
    );

Map<String, dynamic> _$TestCampaignDtoToJson(TestCampaignDto instance) =>
    <String, dynamic>{
      'audience': instance.audience,
      'pincodes': ?instance.pincodes,
      'inactiveDays': ?instance.inactiveDays,
      'title': instance.title,
      'body': instance.body,
      'imageUrl': ?instance.imageUrl,
      'link': ?instance.link,
      'scheduledAt': ?instance.scheduledAt?.toIso8601String(),
      'clientRequestId': ?instance.clientRequestId,
      'phone': instance.phone,
    };
