// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'order_status.dart';

part 'referral_order_ref_dto.g.dart';

@JsonSerializable()
class ReferralOrderRefDto {
  const ReferralOrderRefDto({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.totalPaise,
  });

  factory ReferralOrderRefDto.fromJson(Map<String, Object?> json) =>
      _$ReferralOrderRefDtoFromJson(json);

  final String id;
  final String orderNumber;
  final OrderStatus status;
  final num totalPaise;

  Map<String, Object?> toJson() => _$ReferralOrderRefDtoToJson(this);
}
