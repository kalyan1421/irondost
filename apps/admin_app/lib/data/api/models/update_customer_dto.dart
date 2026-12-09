// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'update_customer_dto.g.dart';

@JsonSerializable()
class UpdateCustomerDto {
  const UpdateCustomerDto({
    this.phone,
    this.name,
    this.email,
    this.isActive,
    this.isTest,
  });

  factory UpdateCustomerDto.fromJson(Map<String, Object?> json) =>
      _$UpdateCustomerDtoFromJson(json);

  final String? phone;
  final String? name;
  final String? email;
  final bool? isActive;

  /// A staff or test account: left out of Insights
  final bool? isTest;

  Map<String, Object?> toJson() => _$UpdateCustomerDtoToJson(this);
}
