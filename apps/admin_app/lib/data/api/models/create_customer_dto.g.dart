// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_customer_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateCustomerDto _$CreateCustomerDtoFromJson(Map<String, dynamic> json) =>
    CreateCustomerDto(
      phone: json['phone'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
    );

Map<String, dynamic> _$CreateCustomerDtoToJson(CreateCustomerDto instance) =>
    <String, dynamic>{
      'phone': instance.phone,
      'name': instance.name,
      'email': ?instance.email,
    };
