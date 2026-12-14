// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'customer_due_dto.dart';

part 'customer_dues_dto.g.dart';

@JsonSerializable()
class CustomerDuesDto {
  const CustomerDuesDto({
    required this.items,
    required this.totalDuePaise,
  });
  
  factory CustomerDuesDto.fromJson(Map<String, Object?> json) => _$CustomerDuesDtoFromJson(json);
  
  /// Oldest first. Waived orders are not listed.
  final List<CustomerDueDto> items;
  final num totalDuePaise;

  Map<String, Object?> toJson() => _$CustomerDuesDtoToJson(this);
}
