// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'campaign_audience.dart';

part 'create_campaign_dto.g.dart';

@JsonSerializable()
class CreateCampaignDto {
  const CreateCampaignDto({
    required this.audience,
    required this.title,
    required this.body,
    this.pincodes,
    this.inactiveDays,
    this.imageUrl,
    this.link,
    this.scheduledAt,
    this.clientRequestId,
  });

  factory CreateCampaignDto.fromJson(Map<String, Object?> json) =>
      _$CreateCampaignDtoFromJson(json);

  final CampaignAudience audience;

  /// AREA only: 6-digit PIN codes
  final List<String>? pincodes;

  /// INACTIVE only: no order in this many days
  final num? inactiveDays;
  final String title;
  final String body;
  final String? imageUrl;

  /// App route (/offers, /orders/<id>) or https URL
  final String? link;

  /// Send later; leave empty to send now. A time more than a minute in the past is refused (SCHEDULE_IN_PAST).
  final DateTime? scheduledAt;

  /// A new UUID per "Send" press. Retrying the same request with the same value returns the campaign it already created (nothing is sent twice).
  final String? clientRequestId;

  Map<String, Object?> toJson() => _$CreateCampaignDtoToJson(this);
}
