// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'lapsed_customer_dto.g.dart';

@JsonSerializable()
class LapsedCustomerDto {
  const LapsedCustomerDto({
    required this.id,
    required this.name,
    required this.phone,
    required this.orderCount,
    required this.lastOrderAt,
    required this.lastOrderNumber,
    this.lastOrderPincode,
  });

  factory LapsedCustomerDto.fromJson(Map<String, Object?> json) =>
      _$LapsedCustomerDtoFromJson(json);

  final String id;
  final String? name;
  final String? phone;
  final num orderCount;
  final DateTime lastOrderAt;
  final String lastOrderNumber;
  final String? lastOrderPincode;

  Map<String, Object?> toJson() => _$LapsedCustomerDtoToJson(this);
}
