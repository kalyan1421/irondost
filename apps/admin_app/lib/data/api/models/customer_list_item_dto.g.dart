// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_list_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerListItemDto _$CustomerListItemDtoFromJson(Map<String, dynamic> json) =>
    CustomerListItemDto(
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
      orderCount: json['orderCount'] as num,
      lastOrderAt: json['lastOrderAt'] == null
          ? null
          : DateTime.parse(json['lastOrderAt'] as String),
      isTest: json['isTest'] as bool?,
    );

Map<String, dynamic> _$CustomerListItemDtoToJson(
  CustomerListItemDto instance,
) => <String, dynamic>{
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
  'orderCount': instance.orderCount,
  'lastOrderAt': ?instance.lastOrderAt?.toIso8601String(),
};
