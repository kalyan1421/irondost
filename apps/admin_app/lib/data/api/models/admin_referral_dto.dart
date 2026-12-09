// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'referral_order_ref_dto.dart';
import 'referral_person_dto.dart';
import 'referral_status.dart';

part 'admin_referral_dto.g.dart';

@JsonSerializable()
class AdminReferralDto {
  const AdminReferralDto({
    required this.id,
    required this.code,
    required this.status,
    required this.referrer,
    required this.friend,
    required this.firstOrder,
    required this.rewardCode,
    required this.createdAt,
    required this.rewardedAt,
  });

  factory AdminReferralDto.fromJson(Map<String, Object?> json) =>
      _$AdminReferralDtoFromJson(json);

  final String id;
  final String code;
  final ReferralStatus status;
  final ReferralPersonDto referrer;
  final ReferralPersonDto friend;
  final ReferralOrderRefDto? firstOrder;

  /// The referrer's reward code, once issued.
  final String? rewardCode;
  final DateTime createdAt;
  final DateTime? rewardedAt;

  Map<String, Object?> toJson() => _$AdminReferralDtoToJson(this);
}
