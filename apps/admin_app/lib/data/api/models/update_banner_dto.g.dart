// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_banner_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateBannerDto _$UpdateBannerDtoFromJson(Map<String, dynamic> json) =>
    UpdateBannerDto(
      sortOrder: json['sortOrder'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      imageUrl: json['imageUrl'] as String?,
      title: json['title'] as String?,
      linkUrl: json['linkUrl'] as String?,
    );

Map<String, dynamic> _$UpdateBannerDtoToJson(UpdateBannerDto instance) =>
    <String, dynamic>{
      'imageUrl': ?instance.imageUrl,
      'title': ?instance.title,
      'linkUrl': ?instance.linkUrl,
      'sortOrder': instance.sortOrder,
      'isActive': instance.isActive,
    };
