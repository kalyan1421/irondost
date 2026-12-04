// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'banner_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BannerDto _$BannerDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'imageUrl',
      'title',
      'linkUrl',
      'sortOrder',
      'isActive',
    ],
    disallowNullValues: const ['id', 'imageUrl', 'sortOrder', 'isActive'],
  );
  return BannerDto(
    id: json['id'] as String,
    imageUrl: json['imageUrl'] as String,
    title: json['title'] as String?,
    linkUrl: json['linkUrl'] as String?,
    sortOrder: json['sortOrder'] as num,
    isActive: json['isActive'] as bool,
    additionalProperties:
        BannerDto._extras(json, 'additionalProperties') == null
        ? const {}
        : BannerDto._readExtras(
            BannerDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$BannerDtoToJson(BannerDto instance) => <String, dynamic>{
  'id': instance.id,
  'imageUrl': instance.imageUrl,
  'title': instance.title,
  'linkUrl': instance.linkUrl,
  'sortOrder': instance.sortOrder,
  'isActive': instance.isActive,
};
