// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cash_handover_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CashHandoverDto _$CashHandoverDtoFromJson(Map<String, dynamic> json) =>
    CashHandoverDto(
      id: json['id'] as String,
      driver: PersonRefDto.fromJson(json['driver'] as Map<String, dynamic>),
      businessDate: json['businessDate'] as String,
      amountPaise: json['amountPaise'] as num,
      status: CashHandoverStatus.fromJson(json['status'] as String),
      method: CashHandoverMethod.fromJson(json['method'] as String),
      receivedAmountPaise: json['receivedAmountPaise'] as num?,
      receivedAt: json['receivedAt'] == null
          ? null
          : DateTime.parse(json['receivedAt'] as String),
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      collections: (json['collections'] as List<dynamic>)
          .map((e) => CashCollectionDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      receivedBy: json['receivedBy'] == null
          ? null
          : StaffRefDto.fromJson(json['receivedBy'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$CashHandoverDtoToJson(CashHandoverDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'driver': instance.driver,
      'businessDate': instance.businessDate,
      'amountPaise': instance.amountPaise,
      'status': instance.status,
      'method': instance.method,
      'receivedAmountPaise': ?instance.receivedAmountPaise,
      'receivedAt': ?instance.receivedAt?.toIso8601String(),
      'receivedBy': ?instance.receivedBy,
      'note': ?instance.note,
      'createdAt': instance.createdAt.toIso8601String(),
      'collections': instance.collections,
    };
