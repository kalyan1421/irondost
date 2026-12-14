// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_banner_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateBannerDto _$CreateBannerDtoFromJson(Map<String, dynamic> json) =>
    CreateBannerDto(
      imageUrl: json['imageUrl'] as String,
      sortOrder: json['sortOrder'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      title: json['title'] as String?,
      linkUrl: json['linkUrl'] as String?,
    );

Map<String, dynamic> _$CreateBannerDtoToJson(CreateBannerDto instance) =>
    <String, dynamic>{
      'imageUrl': instance.imageUrl,
      'title': ?instance.title,
      'linkUrl': ?instance.linkUrl,
      'sortOrder': instance.sortOrder,
      'isActive': instance.isActive,
    };
