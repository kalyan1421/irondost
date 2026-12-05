// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'slot_definition_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SlotDefinitionDto _$SlotDefinitionDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['slot', 'label'],
    disallowNullValues: const ['slot', 'label'],
  );
  return SlotDefinitionDto(
    slot: SlotDefinitionDto._read_slot(json['slot']),
    label: json['label'] as String,
    additionalProperties:
        SlotDefinitionDto._extras(json, 'additionalProperties') == null
        ? const {}
        : SlotDefinitionDto._readExtras(
            SlotDefinitionDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SlotDefinitionDtoToJson(SlotDefinitionDto instance) =>
    <String, dynamic>{
      'slot': ?SlotDefinitionDto._write_slot(instance.slot),
      'label': instance.label,
    };
