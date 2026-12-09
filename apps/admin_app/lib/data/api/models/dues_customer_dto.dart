// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'dues_customer_dto.g.dart';

@JsonSerializable()
class DuesCustomerDto {
  const DuesCustomerDto({
    required this.id,
    required this.name,
    required this.phone,
  });

  factory DuesCustomerDto.fromJson(Map<String, Object?> json) =>
      _$DuesCustomerDtoFromJson(json);

  final String id;
  final String? name;
  final String? phone;

  Map<String, Object?> toJson() => _$DuesCustomerDtoToJson(this);
}
