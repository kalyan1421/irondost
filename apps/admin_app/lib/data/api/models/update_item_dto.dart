// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'item_unit.dart';

part 'update_item_dto.g.dart';

@JsonSerializable()
class UpdateItemDto {
  const UpdateItemDto({
    this.unit = ItemUnit.piece,
    this.sortOrder = 0,
    this.isActive = true,
    this.categoryId,
    this.name,
    this.description,
    this.pricePaise,
    this.offerPricePaise,
    this.imageUrl,
  });

  factory UpdateItemDto.fromJson(Map<String, Object?> json) =>
      _$UpdateItemDtoFromJson(json);

  final String? categoryId;
  final String? name;
  final String? description;
  final ItemUnit unit;

  /// Price in paise (₹15.00 = 1500)
  final num? pricePaise;

  /// Discounted price in paise; must be below pricePaise
  final num? offerPricePaise;
  final String? imageUrl;
  final num sortOrder;
  final bool isActive;

  Map<String, Object?> toJson() => _$UpdateItemDtoToJson(this);
}
