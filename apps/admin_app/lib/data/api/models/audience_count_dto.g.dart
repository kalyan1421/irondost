// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audience_count_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AudienceCountDto _$AudienceCountDtoFromJson(Map<String, dynamic> json) =>
    AudienceCountDto(
      customers: json['customers'] as num,
      reachable: json['reachable'] as num,
    );

Map<String, dynamic> _$AudienceCountDtoToJson(AudienceCountDto instance) =>
    <String, dynamic>{
      'customers': instance.customers,
      'reachable': instance.reachable,
    };
