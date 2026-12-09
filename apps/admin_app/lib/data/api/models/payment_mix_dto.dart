// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'payment_mix_row_dto.dart';

part 'payment_mix_dto.g.dart';

@JsonSerializable()
class PaymentMixDto {
  const PaymentMixDto({
    required this.from,
    required this.to,
    required this.buckets,
    required this.avgDaysToCollect,
  });

  factory PaymentMixDto.fromJson(Map<String, Object?> json) =>
      _$PaymentMixDtoFromJson(json);

  final String from;
  final String to;

  /// Always all five buckets, in a fixed order.
  final List<PaymentMixRowDto> buckets;

  /// Average days from delivery to the money arriving, for orders paid after delivery in the period. Null when there are none.
  final num? avgDaysToCollect;

  Map<String, Object?> toJson() => _$PaymentMixDtoToJson(this);
}
