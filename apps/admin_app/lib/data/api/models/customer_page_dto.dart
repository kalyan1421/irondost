// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'customer_list_item_dto.dart';

part 'customer_page_dto.g.dart';

@JsonSerializable()
class CustomerPageDto {
  const CustomerPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory CustomerPageDto.fromJson(Map<String, Object?> json) =>
      _$CustomerPageDtoFromJson(json);

  final List<CustomerListItemDto> items;
  final num page;
  final num pageSize;
  final num total;

  Map<String, Object?> toJson() => _$CustomerPageDtoToJson(this);
}
