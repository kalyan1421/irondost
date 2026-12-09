// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'delivery_dto.dart';

part 'delivery_page_dto.g.dart';

@JsonSerializable()
class DeliveryPageDto {
  const DeliveryPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory DeliveryPageDto.fromJson(Map<String, Object?> json) =>
      _$DeliveryPageDtoFromJson(json);

  final List<DeliveryDto> items;
  final num page;
  final num pageSize;
  final num total;

  Map<String, Object?> toJson() => _$DeliveryPageDtoToJson(this);
}
