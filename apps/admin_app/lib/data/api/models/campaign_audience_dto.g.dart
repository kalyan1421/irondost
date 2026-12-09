// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'campaign_audience_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CampaignAudienceDto _$CampaignAudienceDtoFromJson(Map<String, dynamic> json) =>
    CampaignAudienceDto(
      audience: CampaignAudience.fromJson(json['audience'] as String),
      pincodes: (json['pincodes'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      inactiveDays: json['inactiveDays'] as num?,
    );

Map<String, dynamic> _$CampaignAudienceDtoToJson(
  CampaignAudienceDto instance,
) => <String, dynamic>{
  'audience': instance.audience,
  'pincodes': ?instance.pincodes,
  'inactiveDays': ?instance.inactiveDays,
};
