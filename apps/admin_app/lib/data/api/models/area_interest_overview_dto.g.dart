// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_interest_overview_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AreaInterestOverviewDto _$AreaInterestOverviewDtoFromJson(
  Map<String, dynamic> json,
) => AreaInterestOverviewDto(
  openTotal: json['openTotal'] as num,
  bands: (json['bands'] as List<dynamic>)
      .map((e) => AreaInterestBandTotalDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  areas: (json['areas'] as List<dynamic>)
      .map((e) => AreaInterestGroupDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  items: (json['items'] as List<dynamic>)
      .map((e) => AreaInterestItemDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  page: json['page'] as num,
  pageSize: json['pageSize'] as num,
  total: json['total'] as num,
);

Map<String, dynamic> _$AreaInterestOverviewDtoToJson(
  AreaInterestOverviewDto instance,
) => <String, dynamic>{
  'openTotal': instance.openTotal,
  'bands': instance.bands,
  'areas': instance.areas,
  'items': instance.items,
  'page': instance.page,
  'pageSize': instance.pageSize,
  'total': instance.total,
};
