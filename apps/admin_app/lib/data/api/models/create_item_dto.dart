// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'item_unit.dart';

part 'create_item_dto.g.dart';

@JsonSerializable()
class CreateItemDto {
  const CreateItemDto({
    required this.categoryId,
    required this.name,
    required this.pricePaise,
    this.unit = ItemUnit.piece,
    this.sortOrder = 0,
    this.isActive = true,
    this.description,
    this.offerPricePaise,
    this.imageUrl,
  });

  factory CreateItemDto.fromJson(Map<String, Object?> json) =>
      _$CreateItemDtoFromJson(json);

  final String categoryId;
  final String name;
  final String? description;
  final ItemUnit unit;

  /// Price in paise (₹15.00 = 1500)
  final num pricePaise;

  /// Discounted price in paise; must be below pricePaise
  final num? offerPricePaise;
  final String? imageUrl;
  final num sortOrder;
  final bool isActive;

  Map<String, Object?> toJson() => _$CreateItemDtoToJson(this);
}
