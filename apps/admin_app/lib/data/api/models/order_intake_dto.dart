// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'staff_ref_dto.dart';

part 'order_intake_dto.g.dart';

@JsonSerializable()
class OrderIntakeDto {
  const OrderIntakeDto({
    required this.count,
    required this.note,
    required this.photoUrls,
    required this.recordedAt,
    this.photoKeys,
    this.recordedBy,
  });

  factory OrderIntakeDto.fromJson(Map<String, Object?> json) =>
      _$OrderIntakeDtoFromJson(json);

  final num count;
  final String? note;

  /// Full-size photo URLs, oldest first.
  final List<String> photoUrls;

  /// Admin and partner views only: the storage keys of the photos, in the same order, to send back when saving again.
  final List<String>? photoKeys;
  final DateTime recordedAt;

  /// Staff member who recorded it. Admin view only.
  final StaffRefDto? recordedBy;

  Map<String, Object?> toJson() => _$OrderIntakeDtoToJson(this);
}
