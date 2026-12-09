// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'create_customer_dto.g.dart';

@JsonSerializable()
class CreateCustomerDto {
  const CreateCustomerDto({
    required this.phone,
    required this.name,
    this.email,
  });

  factory CreateCustomerDto.fromJson(Map<String, Object?> json) =>
      _$CreateCustomerDtoFromJson(json);

  final String phone;
  final String name;
  final String? email;

  Map<String, Object?> toJson() => _$CreateCustomerDtoToJson(this);
}
