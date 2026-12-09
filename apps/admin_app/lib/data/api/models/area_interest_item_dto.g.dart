// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_interest_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AreaInterestItemDto _$AreaInterestItemDtoFromJson(Map<String, dynamic> json) =>
    AreaInterestItemDto(
      id: json['id'] as String,
      customerId: json['customerId'] as String,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      pincode: json['pincode'] as String,
      locality: json['locality'] as String,
      distanceKm: json['distanceKm'] as num?,
      band: DistanceBand.fromJson(json['band'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      notifiedAt: json['notifiedAt'] == null
          ? null
          : DateTime.parse(json['notifiedAt'] as String),
    );

Map<String, dynamic> _$AreaInterestItemDtoToJson(
  AreaInterestItemDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'customerId': instance.customerId,
  'customerName': ?instance.customerName,
  'customerPhone': ?instance.customerPhone,
  'pincode': instance.pincode,
  'locality': instance.locality,
  'distanceKm': ?instance.distanceKm,
  'band': instance.band,
  'createdAt': instance.createdAt.toIso8601String(),
  'notifiedAt': ?instance.notifiedAt?.toIso8601String(),
};
