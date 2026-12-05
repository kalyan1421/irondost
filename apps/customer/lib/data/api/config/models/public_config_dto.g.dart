// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_config_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicConfigDto _$PublicConfigDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'appName',
      'supportPhone',
      'supportEmail',
      'minOrderPaise',
      'deliveryFeePaise',
      'freeDeliveryAbovePaise',
      'minTurnaroundHours',
      'maxAdvanceDays',
      'expressEnabled',
      'expressTurnaroundHours',
      'expressSurchargePercent',
      'expressMinFeePaise',
      'slots',
    ],
    disallowNullValues: const [
      'appName',
      'minOrderPaise',
      'deliveryFeePaise',
      'minTurnaroundHours',
      'maxAdvanceDays',
      'expressEnabled',
      'expressTurnaroundHours',
      'expressSurchargePercent',
      'expressMinFeePaise',
      'slots',
    ],
  );
  return PublicConfigDto(
    appName: json['appName'] as String,
    supportPhone: json['supportPhone'] as String?,
    supportEmail: json['supportEmail'] as String?,
    minOrderPaise: json['minOrderPaise'] as num,
    deliveryFeePaise: json['deliveryFeePaise'] as num,
    freeDeliveryAbovePaise: json['freeDeliveryAbovePaise'] as num?,
    minTurnaroundHours: json['minTurnaroundHours'] as num,
    maxAdvanceDays: json['maxAdvanceDays'] as num,
    expressEnabled: json['expressEnabled'] as bool,
    expressTurnaroundHours: json['expressTurnaroundHours'] as num,
    expressSurchargePercent: json['expressSurchargePercent'] as num,
    expressMinFeePaise: json['expressMinFeePaise'] as num,
    slots: (json['slots'] as List<dynamic>)
        .map((e) => SlotDefinitionDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PublicConfigDto._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicConfigDto._readExtras(
            PublicConfigDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicConfigDtoToJson(PublicConfigDto instance) =>
    <String, dynamic>{
      'appName': instance.appName,
      'supportPhone': instance.supportPhone,
      'supportEmail': instance.supportEmail,
      'minOrderPaise': instance.minOrderPaise,
      'deliveryFeePaise': instance.deliveryFeePaise,
      'freeDeliveryAbovePaise': instance.freeDeliveryAbovePaise,
      'minTurnaroundHours': instance.minTurnaroundHours,
      'maxAdvanceDays': instance.maxAdvanceDays,
      'expressEnabled': instance.expressEnabled,
      'expressTurnaroundHours': instance.expressTurnaroundHours,
      'expressSurchargePercent': instance.expressSurchargePercent,
      'expressMinFeePaise': instance.expressMinFeePaise,
      'slots': instance.slots.map((e) => e.toJson()).toList(),
    };
