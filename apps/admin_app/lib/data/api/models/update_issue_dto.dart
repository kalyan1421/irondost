// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'issue_status.dart';

part 'update_issue_dto.g.dart';

@JsonSerializable()
class UpdateIssueDto {
  const UpdateIssueDto({
    this.status,
    this.handledById,
    this.resolutionNote,
    this.compensationPaise,
    this.refundId,
  });

  factory UpdateIssueDto.fromJson(Map<String, Object?> json) =>
      _$UpdateIssueDtoFromJson(json);

  final IssueStatus? status;
  final String? handledById;
  final String? resolutionNote;

  /// Agreed remedy in paise, with a RESOLVED or REJECTED status. 0 means no money. null clears it.
  final num? compensationPaise;

  /// A refund made on this order that pays the remedy. null unlinks it.
  final String? refundId;

  Map<String, Object?> toJson() => _$UpdateIssueDtoToJson(this);
}
