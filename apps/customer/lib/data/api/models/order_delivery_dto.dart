// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'delivery_photo_dto.dart';

part 'order_delivery_dto.g.dart';

@JsonSerializable()
class OrderDeliveryDto {
  const OrderDeliveryDto({
    required this.photos,
  });
  
  factory OrderDeliveryDto.fromJson(Map<String, Object?> json) => _$OrderDeliveryDtoFromJson(json);
  
  /// Oldest first; at least one on every order a partner marked delivered since photos were required.
  final List<DeliveryPhotoDto> photos;

  Map<String, Object?> toJson() => _$OrderDeliveryDtoToJson(this);
}
