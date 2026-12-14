// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateItemDto _$CreateItemDtoFromJson(Map<String, dynamic> json) =>
    CreateItemDto(
      categoryId: json['categoryId'] as String,
      name: json['name'] as String,
      pricePaise: json['pricePaise'] as num,
      unit: json['unit'] == null
          ? ItemUnit.piece
          : ItemUnit.fromJson(json['unit'] as String),
      sortOrder: json['sortOrder'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      description: json['description'] as String?,
      offerPricePaise: json['offerPricePaise'] as num?,
      imageUrl: json['imageUrl'] as String?,
    );

Map<String, dynamic> _$CreateItemDtoToJson(CreateItemDto instance) =>
    <String, dynamic>{
      'categoryId': instance.categoryId,
      'name': instance.name,
      'description': ?instance.description,
      'unit': instance.unit,
      'pricePaise': instance.pricePaise,
      'offerPricePaise': ?instance.offerPricePaise,
      'imageUrl': ?instance.imageUrl,
      'sortOrder': instance.sortOrder,
      'isActive': instance.isActive,
    };
