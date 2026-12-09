// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_interest_band_total_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AreaInterestBandTotalDto _$AreaInterestBandTotalDtoFromJson(
  Map<String, dynamic> json,
) => AreaInterestBandTotalDto(
  band: DistanceBand.fromJson(json['band'] as String),
  count: json['count'] as num,
);

Map<String, dynamic> _$AreaInterestBandTotalDtoToJson(
  AreaInterestBandTotalDto instance,
) => <String, dynamic>{'band': instance.band, 'count': instance.count};
