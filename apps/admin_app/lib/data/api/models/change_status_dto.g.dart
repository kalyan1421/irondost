// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'change_status_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChangeStatusDto _$ChangeStatusDtoFromJson(Map<String, dynamic> json) =>
    ChangeStatusDto(
      status: OrderStatus.fromJson(json['status'] as String),
      note: json['note'] as String?,
      collectedCash: json['collectedCash'] as bool?,
      collectedUpi: json['collectedUpi'] == null
          ? null
          : CollectedUpiDto.fromJson(
              json['collectedUpi'] as Map<String, dynamic>,
            ),
      keepTravelCharge: json['keepTravelCharge'] as bool?,
      code: json['code'] as String?,
      reason: json['reason'] as String?,
      photoKeys: (json['photoKeys'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$ChangeStatusDtoToJson(ChangeStatusDto instance) =>
    <String, dynamic>{
      'status': instance.status,
      'note': ?instance.note,
      'collectedCash': ?instance.collectedCash,
      'collectedUpi': ?instance.collectedUpi,
      'keepTravelCharge': ?instance.keepTravelCharge,
      'code': ?instance.code,
      'reason': ?instance.reason,
      'photoKeys': ?instance.photoKeys,
    };
