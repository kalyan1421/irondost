// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item_edit_preview_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemEditPreviewDto _$ItemEditPreviewDtoFromJson(Map<String, dynamic> json) =>
    ItemEditPreviewDto(
      revision: json['revision'] as num,
      oldTotalPaise: json['oldTotalPaise'] as num,
      newTotalPaise: json['newTotalPaise'] as num,
      subtotalPaise: json['subtotalPaise'] as num,
      discountPaise: json['discountPaise'] as num,
      deliveryFeePaise: json['deliveryFeePaise'] as num,
      oldDeliveryFeePaise: json['oldDeliveryFeePaise'] as num,
      expressFeePaise: json['expressFeePaise'] as num,
      oldExpressFeePaise: json['oldExpressFeePaise'] as num,
      requiresApproval: json['requiresApproval'] as bool,
      lines: (json['lines'] as List<dynamic>)
          .map((e) => QuoteLineDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ItemEditPreviewDtoToJson(ItemEditPreviewDto instance) =>
    <String, dynamic>{
      'revision': instance.revision,
      'oldTotalPaise': instance.oldTotalPaise,
      'newTotalPaise': instance.newTotalPaise,
      'subtotalPaise': instance.subtotalPaise,
      'discountPaise': instance.discountPaise,
      'deliveryFeePaise': instance.deliveryFeePaise,
      'oldDeliveryFeePaise': instance.oldDeliveryFeePaise,
      'expressFeePaise': instance.expressFeePaise,
      'oldExpressFeePaise': instance.oldExpressFeePaise,
      'requiresApproval': instance.requiresApproval,
      'lines': instance.lines,
    };
