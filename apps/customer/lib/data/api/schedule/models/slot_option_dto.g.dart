// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'slot_option_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SlotOptionDto _$SlotOptionDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'date',
      'slot',
      'label',
      'startsAt',
      'endsAt',
      'available',
      'reason',
    ],
    disallowNullValues: const [
      'date',
      'slot',
      'label',
      'startsAt',
      'endsAt',
      'available',
      'reason',
    ],
  );
  return SlotOptionDto(
    date: json['date'] as String,
    slot: SlotOptionDto._read_slot(json['slot']),
    label: json['label'] as String,
    startsAt: SlotOptionDto._read_startsAt(json['startsAt']),
    endsAt: SlotOptionDto._read_endsAt(json['endsAt']),
    available: json['available'] as bool,
    reason: SlotOptionDto._read_reason(json['reason']),
    additionalProperties:
        SlotOptionDto._extras(json, 'additionalProperties') == null
        ? const {}
        : SlotOptionDto._readExtras(
            SlotOptionDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SlotOptionDtoToJson(SlotOptionDto instance) =>
    <String, dynamic>{
      'date': instance.date,
      'slot': ?SlotOptionDto._write_slot(instance.slot),
      'label': instance.label,
      'startsAt': ?SlotOptionDto._write_startsAt(instance.startsAt),
      'endsAt': ?SlotOptionDto._write_endsAt(instance.endsAt),
      'available': instance.available,
      'reason': ?SlotOptionDto._write_reason(instance.reason),
    };
