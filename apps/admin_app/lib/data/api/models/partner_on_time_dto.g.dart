// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_on_time_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerOnTimeDto _$PartnerOnTimeDtoFromJson(Map<String, dynamic> json) =>
    PartnerOnTimeDto(
      driverId: json['driverId'] as String,
      name: json['name'] as String?,
      pickup: OnTimeRateDto.fromJson(json['pickup'] as Map<String, dynamic>),
      delivery: OnTimeRateDto.fromJson(
        json['delivery'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$PartnerOnTimeDtoToJson(PartnerOnTimeDto instance) =>
    <String, dynamic>{
      'driverId': instance.driverId,
      'name': ?instance.name,
      'pickup': instance.pickup,
      'delivery': instance.delivery,
    };
