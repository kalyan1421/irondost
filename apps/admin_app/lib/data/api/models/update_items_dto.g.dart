// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_items_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateItemsDto _$UpdateItemsDtoFromJson(Map<String, dynamic> json) =>
    UpdateItemsDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => OrderLineInput.fromJson(e as Map<String, dynamic>))
          .toList(),
      expectedRevision: json['expectedRevision'] as num?,
      note: json['note'] as String?,
    );

Map<String, dynamic> _$UpdateItemsDtoToJson(UpdateItemsDto instance) =>
    <String, dynamic>{
      'expectedRevision': ?instance.expectedRevision,
      'items': instance.items,
      'note': ?instance.note,
    };
