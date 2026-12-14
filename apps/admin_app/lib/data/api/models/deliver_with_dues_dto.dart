// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'deliver_with_dues_dto.g.dart';

@JsonSerializable()
class DeliverWithDuesDto {
  const DeliverWithDuesDto({
    required this.reason,
    this.code,
    this.withoutCodeReason,
    this.photoKeys,
  });
  
  factory DeliverWithDuesDto.fromJson(Map<String, Object?> json) => _$DeliverWithDuesDtoFromJson(json);
  
  /// Why it is delivered with money still due. Kept on the order, its history and the audit log.
  final String reason;

  /// The customer's 4-digit delivery code. Without it, `withoutCodeReason` is required (as for any delivery by staff).
  final String? code;

  /// With no code: why it is delivered without it (kept on the order and in the audit log).
  final String? withoutCodeReason;

  /// 0 to 3 handover photo keys from POST /v1/admin/uploads/delivery-photos, uploaded by this staff member in the last 12 hours and not on another order (as on the ordinary delivery).
  final List<String>? photoKeys;

  Map<String, Object?> toJson() => _$DeliverWithDuesDtoToJson(this);
}
