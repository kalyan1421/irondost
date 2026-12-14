// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'order_line_input.dart';

part 'update_items_dto.g.dart';

@JsonSerializable()
class UpdateItemsDto {
  const UpdateItemsDto({
    required this.items,
    this.expectedRevision,
    this.note,
  });
  
  factory UpdateItemsDto.fromJson(Map<String, Object?> json) => _$UpdateItemsDtoFromJson(json);
  
  /// Revision displayed when this edit was started. A stale edit returns ORDER_CHANGED.
  final num? expectedRevision;
  final List<OrderLineInput> items;
  final String? note;

  Map<String, Object?> toJson() => _$UpdateItemsDtoToJson(this);
}
