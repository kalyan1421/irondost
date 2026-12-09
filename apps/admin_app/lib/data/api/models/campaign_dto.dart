// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'campaign_audience.dart';
import 'campaign_status.dart';

part 'campaign_dto.g.dart';

@JsonSerializable()
class CampaignDto {
  const CampaignDto({
    required this.id,
    required this.title,
    required this.body,
    required this.imageUrl,
    required this.link,
    required this.audience,
    required this.pincodes,
    required this.inactiveDays,
    required this.status,
    required this.scheduledAt,
    required this.sentAt,
    required this.recipientCount,
    required this.deliveredCount,
    required this.failedCount,
    required this.noDeviceCount,
    required this.error,
    required this.createdByName,
    required this.createdAt,
  });

  factory CampaignDto.fromJson(Map<String, Object?> json) =>
      _$CampaignDtoFromJson(json);

  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String? link;
  final CampaignAudience audience;
  final List<String> pincodes;
  final num? inactiveDays;
  final CampaignStatus status;
  final DateTime scheduledAt;
  final DateTime? sentAt;
  final num recipientCount;
  final num deliveredCount;
  final num failedCount;
  final num noDeviceCount;
  final String? error;
  final String? createdByName;
  final DateTime createdAt;

  Map<String, Object?> toJson() => _$CampaignDtoToJson(this);
}
