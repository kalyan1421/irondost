// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'record_admin_upi_dto.g.dart';

@JsonSerializable()
class RecordAdminUpiDto {
  const RecordAdminUpiDto({
    this.reference,
  });
  
  factory RecordAdminUpiDto.fromJson(Map<String, Object?> json) => _$RecordAdminUpiDtoFromJson(json);
  
  /// The UPI transaction reference (4 to 40 letters, digits, - or _), when noted.
  final String? reference;

  Map<String, Object?> toJson() => _$RecordAdminUpiDtoToJson(this);
}
