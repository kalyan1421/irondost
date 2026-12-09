// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_photo_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryPhotoDto _$DeliveryPhotoDtoFromJson(Map<String, dynamic> json) =>
    DeliveryPhotoDto(
      url: json['url'] as String,
      takenAt: DateTime.parse(json['takenAt'] as String),
      takenBy: json['takenBy'] == null
          ? null
          : StaffRefDto.fromJson(json['takenBy'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$DeliveryPhotoDtoToJson(DeliveryPhotoDto instance) =>
    <String, dynamic>{
      'url': instance.url,
      'takenAt': instance.takenAt.toIso8601String(),
      'takenBy': ?instance.takenBy,
    };
