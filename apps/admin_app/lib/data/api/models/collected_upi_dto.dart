// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'collected_upi_dto.g.dart';

@JsonSerializable()
class CollectedUpiDto {
  const CollectedUpiDto({
    this.reference,
  });
  
  factory CollectedUpiDto.fromJson(Map<String, Object?> json) => _$CollectedUpiDtoFromJson(json);
  
  /// The UPI transaction reference (4 to 40 letters, digits, - or _), when noted.
  final String? reference;

  Map<String, Object?> toJson() => _$CollectedUpiDtoToJson(this);
}
