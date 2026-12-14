// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'referral_order_ref_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferralOrderRefDto _$ReferralOrderRefDtoFromJson(Map<String, dynamic> json) =>
    ReferralOrderRefDto(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String,
      status: OrderStatus.fromJson(json['status'] as String),
      totalPaise: json['totalPaise'] as num,
    );

Map<String, dynamic> _$ReferralOrderRefDtoToJson(
  ReferralOrderRefDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'orderNumber': instance.orderNumber,
  'status': instance.status,
  'totalPaise': instance.totalPaise,
};
