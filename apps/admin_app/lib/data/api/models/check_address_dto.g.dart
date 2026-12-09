// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'check_address_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CheckAddressDto _$CheckAddressDtoFromJson(Map<String, dynamic> json) =>
    CheckAddressDto(
      latitude: json['latitude'] as num?,
      longitude: json['longitude'] as num?,
      pincode: json['pincode'] as String?,
    );

Map<String, dynamic> _$CheckAddressDtoToJson(CheckAddressDto instance) =>
    <String, dynamic>{
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'pincode': ?instance.pincode,
    };
