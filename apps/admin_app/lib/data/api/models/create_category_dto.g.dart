// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_category_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateCategoryDto _$CreateCategoryDtoFromJson(Map<String, dynamic> json) =>
    CreateCategoryDto(
      name: json['name'] as String,
      slug: json['slug'] as String,
      sortOrder: json['sortOrder'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      expressAllowed: json['expressAllowed'] as bool? ?? false,
      imageUrl: json['imageUrl'] as String?,
      turnaroundHours: json['turnaroundHours'] as num?,
    );

Map<String, dynamic> _$CreateCategoryDtoToJson(CreateCategoryDto instance) =>
    <String, dynamic>{
      'name': instance.name,
      'slug': instance.slug,
      'imageUrl': ?instance.imageUrl,
      'sortOrder': instance.sortOrder,
      'isActive': instance.isActive,
      'turnaroundHours': ?instance.turnaroundHours,
      'expressAllowed': instance.expressAllowed,
    };
