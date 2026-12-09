// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'payment_provider.dart';
import 'payment_record_status.dart';

part 'payment_dto.g.dart';

@JsonSerializable()
class PaymentDto {
  const PaymentDto({
    required this.id,
    required this.provider,
    required this.status,
    required this.amountPaise,
    required this.createdAt,
    this.razorpayPaymentId,
    this.reference,
    this.rejectedReason,
  });

  factory PaymentDto.fromJson(Map<String, Object?> json) =>
      _$PaymentDtoFromJson(json);

  final String id;
  final PaymentProvider provider;
  final PaymentRecordStatus status;
  final num amountPaise;
  final String? razorpayPaymentId;
  final String? reference;
  final String? rejectedReason;
  final DateTime createdAt;

  Map<String, Object?> toJson() => _$PaymentDtoToJson(this);
}
