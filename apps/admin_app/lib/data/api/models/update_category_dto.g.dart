// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_category_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateCategoryDto _$UpdateCategoryDtoFromJson(Map<String, dynamic> json) =>
    UpdateCategoryDto(
      sortOrder: json['sortOrder'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      expressAllowed: json['expressAllowed'] as bool? ?? false,
      name: json['name'] as String?,
      slug: json['slug'] as String?,
      imageUrl: json['imageUrl'] as String?,
      turnaroundHours: json['turnaroundHours'] as num?,
    );

Map<String, dynamic> _$UpdateCategoryDtoToJson(UpdateCategoryDto instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'slug': ?instance.slug,
      'imageUrl': ?instance.imageUrl,
      'sortOrder': instance.sortOrder,
      'isActive': instance.isActive,
      'turnaroundHours': ?instance.turnaroundHours,
      'expressAllowed': instance.expressAllowed,
    };
