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
  });

  factory DeliverWithDuesDto.fromJson(Map<String, Object?> json) =>
      _$DeliverWithDuesDtoFromJson(json);

  /// Why it is delivered with money still due. Kept on the order, its history and the audit log.
  final String reason;

  /// The customer's 4-digit delivery code. Without it, `withoutCodeReason` is required (as for any delivery by staff).
  final String? code;

  /// With no code: why it is delivered without it (kept on the order and in the audit log).
  final String? withoutCodeReason;

  Map<String, Object?> toJson() => _$DeliverWithDuesDtoToJson(this);
}
