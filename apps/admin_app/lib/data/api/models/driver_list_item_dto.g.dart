// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_list_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DriverListItemDto _$DriverListItemDtoFromJson(Map<String, dynamic> json) =>
    DriverListItemDto(
      id: json['id'] as String,
      phone: json['phone'] as String,
      name: json['name'] as String?,
      isActive: json['isActive'] as bool,
      isOnline: json['isOnline'] as bool,
      vehicleNumber: json['vehicleNumber'] as String?,
      licenseNumber: json['licenseNumber'] as String?,
      latitude: json['latitude'] as num?,
      longitude: json['longitude'] as num?,
      locationUpdatedAt: json['locationUpdatedAt'] == null
          ? null
          : DateTime.parse(json['locationUpdatedAt'] as String),
      lastLoginAt: json['lastLoginAt'] == null
          ? null
          : DateTime.parse(json['lastLoginAt'] as String),
      activeLegs: json['activeLegs'] as num,
      cashHeldPaise: json['cashHeldPaise'] as num,
      overCap: json['overCap'] as bool,
    );

Map<String, dynamic> _$DriverListItemDtoToJson(DriverListItemDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'phone': instance.phone,
      'name': ?instance.name,
      'isActive': instance.isActive,
      'isOnline': instance.isOnline,
      'vehicleNumber': ?instance.vehicleNumber,
      'licenseNumber': ?instance.licenseNumber,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'locationUpdatedAt': ?instance.locationUpdatedAt?.toIso8601String(),
      'lastLoginAt': ?instance.lastLoginAt?.toIso8601String(),
      'activeLegs': instance.activeLegs,
      'cashHeldPaise': instance.cashHeldPaise,
      'overCap': instance.overCap,
    };
