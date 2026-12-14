// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_interest_group_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AreaInterestGroupDto _$AreaInterestGroupDtoFromJson(
  Map<String, dynamic> json,
) => AreaInterestGroupDto(
  pincode: json['pincode'] as String,
  locality: json['locality'] as String,
  band: DistanceBand.fromJson(json['band'] as String),
  count: json['count'] as num,
  nearestKm: json['nearestKm'] as num?,
  newestAt: DateTime.parse(json['newestAt'] as String),
);

Map<String, dynamic> _$AreaInterestGroupDtoToJson(
  AreaInterestGroupDto instance,
) => <String, dynamic>{
  'pincode': instance.pincode,
  'locality': instance.locality,
  'band': instance.band,
  'count': instance.count,
  'nearestKm': ?instance.nearestKm,
  'newestAt': instance.newestAt.toIso8601String(),
};
