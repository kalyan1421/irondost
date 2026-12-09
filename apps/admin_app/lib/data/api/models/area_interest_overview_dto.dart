// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'area_interest_band_total_dto.dart';
import 'area_interest_group_dto.dart';
import 'area_interest_item_dto.dart';

part 'area_interest_overview_dto.g.dart';

@JsonSerializable()
class AreaInterestOverviewDto {
  const AreaInterestOverviewDto({
    required this.openTotal,
    required this.bands,
    required this.areas,
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory AreaInterestOverviewDto.fromJson(Map<String, Object?> json) =>
      _$AreaInterestOverviewDtoFromJson(json);

  /// Requests staff have not told yet
  final num openTotal;

  /// Open requests per distance band, nearest first. Bands with none are left out.
  final List<AreaInterestBandTotalDto> bands;

  /// Open requests per PIN code, locality and band, most first
  final List<AreaInterestGroupDto> areas;

  /// The requests matching `status`, newest first
  final List<AreaInterestItemDto> items;
  final num page;
  final num pageSize;

  /// Requests matching `status`
  final num total;

  Map<String, Object?> toJson() => _$AreaInterestOverviewDtoToJson(this);
}
