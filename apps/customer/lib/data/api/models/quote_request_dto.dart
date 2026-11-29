// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'order_line_input.dart';

part 'quote_request_dto.g.dart';

@JsonSerializable()
class QuoteRequestDto {
  const QuoteRequestDto({
    required this.items,
    this.promoCode,
    this.referralCode,
  });
  
  factory QuoteRequestDto.fromJson(Map<String, Object?> json) => _$QuoteRequestDtoFromJson(json);
  
  final List<OrderLineInput> items;
  final String? promoCode;

  /// A friend's referral code (from an irondost.in/r/<code> link). Gives ₹50 off the customer's first order. An unusable code never blocks the order: it is dropped and reported in referralError. A typed promoCode replaces the referral discount, but the referral is still recorded.
  final String? referralCode;

  Map<String, Object?> toJson() => _$QuoteRequestDtoToJson(this);
}
