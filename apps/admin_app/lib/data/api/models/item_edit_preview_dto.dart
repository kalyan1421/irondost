// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'quote_line_dto.dart';

part 'item_edit_preview_dto.g.dart';

@JsonSerializable()
class ItemEditPreviewDto {
  const ItemEditPreviewDto({
    required this.revision,
    required this.oldTotalPaise,
    required this.newTotalPaise,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.deliveryFeePaise,
    required this.oldDeliveryFeePaise,
    required this.expressFeePaise,
    required this.oldExpressFeePaise,
    required this.requiresApproval,
    required this.lines,
  });

  factory ItemEditPreviewDto.fromJson(Map<String, Object?> json) =>
      _$ItemEditPreviewDtoFromJson(json);

  final num revision;
  final num oldTotalPaise;
  final num newTotalPaise;
  final num subtotalPaise;
  final num discountPaise;
  final num deliveryFeePaise;

  /// The travel charge the order has now, so a screen can show it changing.
  final num oldDeliveryFeePaise;

  /// The Express charge on the new items (0 when the order is not Express).
  final num expressFeePaise;

  /// The Express charge the order has now.
  final num oldExpressFeePaise;
  final bool requiresApproval;
  final List<QuoteLineDto> lines;

  Map<String, Object?> toJson() => _$ItemEditPreviewDtoToJson(this);
}
