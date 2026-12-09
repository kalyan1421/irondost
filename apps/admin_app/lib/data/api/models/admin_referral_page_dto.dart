// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'admin_referral_dto.dart';

part 'admin_referral_page_dto.g.dart';

@JsonSerializable()
class AdminReferralPageDto {
  const AdminReferralPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory AdminReferralPageDto.fromJson(Map<String, Object?> json) =>
      _$AdminReferralPageDtoFromJson(json);

  final List<AdminReferralDto> items;
  final num page;
  final num pageSize;
  final num total;

  Map<String, Object?> toJson() => _$AdminReferralPageDtoToJson(this);
}
