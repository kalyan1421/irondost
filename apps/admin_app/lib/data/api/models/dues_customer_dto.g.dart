// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dues_customer_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DuesCustomerDto _$DuesCustomerDtoFromJson(Map<String, dynamic> json) =>
    DuesCustomerDto(
      id: json['id'] as String,
      name: json['name'] as String?,
      phone: json['phone'] as String?,
    );

Map<String, dynamic> _$DuesCustomerDtoToJson(DuesCustomerDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': ?instance.name,
      'phone': ?instance.phone,
    };
