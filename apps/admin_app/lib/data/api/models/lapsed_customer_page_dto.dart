// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'lapsed_customer_dto.dart';

part 'lapsed_customer_page_dto.g.dart';

@JsonSerializable()
class LapsedCustomerPageDto {
  const LapsedCustomerPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory LapsedCustomerPageDto.fromJson(Map<String, Object?> json) =>
      _$LapsedCustomerPageDtoFromJson(json);

  final List<LapsedCustomerDto> items;
  final num page;
  final num pageSize;
  final num total;

  Map<String, Object?> toJson() => _$LapsedCustomerPageDtoToJson(this);
}
