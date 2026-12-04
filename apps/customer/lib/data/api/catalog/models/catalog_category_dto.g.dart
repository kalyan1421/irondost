// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_category_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CatalogCategoryDto _$CatalogCategoryDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'slug',
      'imageUrl',
      'sortOrder',
      'isActive',
      'turnaroundHours',
      'customTurnaroundHours',
      'expressAllowed',
      'items',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'slug',
      'sortOrder',
      'isActive',
      'turnaroundHours',
      'expressAllowed',
      'items',
    ],
  );
  return CatalogCategoryDto(
    id: json['id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String,
    imageUrl: json['imageUrl'] as String?,
    sortOrder: json['sortOrder'] as num,
    isActive: json['isActive'] as bool,
    turnaroundHours: json['turnaroundHours'] as num,
    customTurnaroundHours: json['customTurnaroundHours'] as num?,
    expressAllowed: json['expressAllowed'] as bool,
    items: (json['items'] as List<dynamic>)
        .map((e) => CatalogItemDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        CatalogCategoryDto._extras(json, 'additionalProperties') == null
        ? const {}
        : CatalogCategoryDto._readExtras(
            CatalogCategoryDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CatalogCategoryDtoToJson(CatalogCategoryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'slug': instance.slug,
      'imageUrl': instance.imageUrl,
      'sortOrder': instance.sortOrder,
      'isActive': instance.isActive,
      'turnaroundHours': instance.turnaroundHours,
      'customTurnaroundHours': instance.customTurnaroundHours,
      'expressAllowed': instance.expressAllowed,
      'items': instance.items.map((e) => e.toJson()).toList(),
    };
