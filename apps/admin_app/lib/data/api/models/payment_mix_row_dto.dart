// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'payment_mix_bucket.dart';

part 'payment_mix_row_dto.g.dart';

@JsonSerializable()
class PaymentMixRowDto {
  const PaymentMixRowDto({
    required this.bucket,
    required this.count,
    required this.amountPaise,
  });

  factory PaymentMixRowDto.fromJson(Map<String, Object?> json) =>
      _$PaymentMixRowDtoFromJson(json);

  final PaymentMixBucket bucket;
  final num count;
  final num amountPaise;

  Map<String, Object?> toJson() => _$PaymentMixRowDtoToJson(this);
}
