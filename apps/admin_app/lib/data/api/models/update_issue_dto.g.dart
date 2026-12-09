// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_issue_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateIssueDto _$UpdateIssueDtoFromJson(Map<String, dynamic> json) =>
    UpdateIssueDto(
      status: json['status'] == null
          ? null
          : IssueStatus.fromJson(json['status'] as String),
      handledById: json['handledById'] as String?,
      resolutionNote: json['resolutionNote'] as String?,
      compensationPaise: json['compensationPaise'] as num?,
      refundId: json['refundId'] as String?,
    );

Map<String, dynamic> _$UpdateIssueDtoToJson(UpdateIssueDto instance) =>
    <String, dynamic>{
      'status': ?instance.status,
      'handledById': ?instance.handledById,
      'resolutionNote': ?instance.resolutionNote,
      'compensationPaise': ?instance.compensationPaise,
      'refundId': ?instance.refundId,
    };
