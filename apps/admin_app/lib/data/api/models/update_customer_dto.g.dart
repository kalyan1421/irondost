// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_customer_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateCustomerDto _$UpdateCustomerDtoFromJson(Map<String, dynamic> json) =>
    UpdateCustomerDto(
      phone: json['phone'] as String?,
      name: json['name'] as String?,
      email: json['email'] as String?,
      isActive: json['isActive'] as bool?,
      isTest: json['isTest'] as bool?,
    );

Map<String, dynamic> _$UpdateCustomerDtoToJson(UpdateCustomerDto instance) =>
    <String, dynamic>{
      'phone': ?instance.phone,
      'name': ?instance.name,
      'email': ?instance.email,
      'isActive': ?instance.isActive,
      'isTest': ?instance.isTest,
    };
