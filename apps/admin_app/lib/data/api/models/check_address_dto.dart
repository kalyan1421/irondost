// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'check_address_dto.g.dart';

@JsonSerializable()
class CheckAddressDto {
  const CheckAddressDto({
    this.latitude,
    this.longitude,
    this.pincode,
  });
  
  factory CheckAddressDto.fromJson(Map<String, Object?> json) => _$CheckAddressDtoFromJson(json);
  
  /// Send with longitude
  final num? latitude;

  /// Send with latitude
  final num? longitude;
  final String? pincode;

  Map<String, Object?> toJson() => _$CheckAddressDtoToJson(this);
}
