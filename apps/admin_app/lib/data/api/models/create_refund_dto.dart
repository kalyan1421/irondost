// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'refund_method.dart';

part 'create_refund_dto.g.dart';

@JsonSerializable()
class CreateRefundDto {
  const CreateRefundDto({
    required this.amountPaise,
    required this.method,
    required this.note,
  });

  factory CreateRefundDto.fromJson(Map<String, Object?> json) =>
      _$CreateRefundDtoFromJson(json);

  /// Amount to refund, in paise. At most what was paid minus earlier refunds.
  final num amountPaise;

  /// RAZORPAY sends the money back to the card/UPI the customer paid with. CASH and BANK_TRANSFER record money staff already returned outside the app.
  final RefundMethod method;

  /// Shown to the customer in the app and in their notification
  final String note;

  Map<String, Object?> toJson() => _$CreateRefundDtoToJson(this);
}
