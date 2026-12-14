// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_rating_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerRatingDto _$PartnerRatingDtoFromJson(Map<String, dynamic> json) =>
    PartnerRatingDto(
      driverId: json['driverId'] as String,
      name: json['name'] as String?,
      count: json['count'] as num,
      averageStars: json['averageStars'] as num,
    );

Map<String, dynamic> _$PartnerRatingDtoToJson(PartnerRatingDto instance) =>
    <String, dynamic>{
      'driverId': instance.driverId,
      'name': ?instance.name,
      'count': instance.count,
      'averageStars': instance.averageStars,
    };
