// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'campaign_audience.dart';

part 'campaign_audience_dto.g.dart';

@JsonSerializable()
class CampaignAudienceDto {
  const CampaignAudienceDto({
    required this.audience,
    this.pincodes,
    this.inactiveDays,
  });

  factory CampaignAudienceDto.fromJson(Map<String, Object?> json) =>
      _$CampaignAudienceDtoFromJson(json);

  final CampaignAudience audience;

  /// AREA only: 6-digit PIN codes
  final List<String>? pincodes;

  /// INACTIVE only: no order in this many days
  final num? inactiveDays;

  Map<String, Object?> toJson() => _$CampaignAudienceDtoToJson(this);
}
