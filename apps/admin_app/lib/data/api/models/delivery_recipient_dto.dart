// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'delivery_recipient_dto.g.dart';

@JsonSerializable()
class DeliveryRecipientDto {
  const DeliveryRecipientDto({
    required this.id,
    required this.name,
    required this.phone,
  });

  factory DeliveryRecipientDto.fromJson(Map<String, Object?> json) =>
      _$DeliveryRecipientDtoFromJson(json);

  final String id;
  final String? name;

  /// E.164, e.g. +919876543210
  final String? phone;

  Map<String, Object?> toJson() => _$DeliveryRecipientDtoToJson(this);
}
