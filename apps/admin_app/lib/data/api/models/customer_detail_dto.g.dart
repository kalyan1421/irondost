// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_detail_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerDetailDto _$CustomerDetailDtoFromJson(Map<String, dynamic> json) =>
    CustomerDetailDto(
      id: json['id'] as String,
      phone: json['phone'] as String?,
      phoneVerified: json['phoneVerified'] as bool,
      name: json['name'] as String?,
      email: json['email'] as String?,
      role: Role.fromJson(json['role'] as String),
      isActive: json['isActive'] as bool,
      isProfileComplete: json['isProfileComplete'] as bool,
      offersPush: json['offersPush'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      referredBy: json['referredBy'] == null
          ? null
          : ReferredByDto.fromJson(json['referredBy'] as Map<String, dynamic>),
      isTest: json['isTest'] as bool?,
    );

Map<String, dynamic> _$CustomerDetailDtoToJson(CustomerDetailDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'phone': ?instance.phone,
      'phoneVerified': instance.phoneVerified,
      'name': ?instance.name,
      'email': ?instance.email,
      'role': instance.role,
      'isActive': instance.isActive,
      'isProfileComplete': instance.isProfileComplete,
      'offersPush': instance.offersPush,
      'isTest': ?instance.isTest,
      'createdAt': instance.createdAt.toIso8601String(),
      'referredBy': ?instance.referredBy,
    };
