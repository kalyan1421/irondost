// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'role.dart';

part 'customer_list_item_dto.g.dart';

@JsonSerializable()
class CustomerListItemDto {
  const CustomerListItemDto({
    required this.id,
    required this.phone,
    required this.phoneVerified,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    required this.isProfileComplete,
    required this.offersPush,
    required this.createdAt,
    required this.orderCount,
    required this.lastOrderAt,
    this.isTest,
  });

  factory CustomerListItemDto.fromJson(Map<String, Object?> json) =>
      _$CustomerListItemDtoFromJson(json);

  final String id;

  /// The number to call: the sign-in number, or the one typed at checkout. Null until a Google customer adds one.
  final String? phone;

  /// True when the number signs the user in (confirmed by an SMS code); false when a customer typed it at checkout.
  final bool phoneVerified;
  final String? name;
  final String? email;
  final Role role;
  final bool isActive;

  /// False until the customer has entered a name.
  final bool isProfileComplete;

  /// Offers and news pushes are on. Order updates are always sent.
  final bool offersPush;

  /// Admin view only: a staff or test account, left out of Insights.
  final bool? isTest;
  final DateTime createdAt;
  final num orderCount;
  final DateTime? lastOrderAt;

  Map<String, Object?> toJson() => _$CustomerListItemDtoToJson(this);
}
