// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

/// Why the referral code was not used. Never blocks the order (canPlaceOrder ignores it).
@JsonEnum()
enum QuoteDtoReferralError {
  @JsonValue('REFERRAL_NOT_FOUND')
  referralNotFound('REFERRAL_NOT_FOUND'),
  @JsonValue('REFERRAL_SELF')
  referralSelf('REFERRAL_SELF'),
  @JsonValue('REFERRAL_NOT_FIRST_ORDER')
  referralNotFirstOrder('REFERRAL_NOT_FIRST_ORDER'),
  @JsonValue('REFERRAL_PHONE_USED')
  referralPhoneUsed('REFERRAL_PHONE_USED'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const QuoteDtoReferralError(this.json);

  factory QuoteDtoReferralError.fromJson(String json) =>
      values.firstWhere((e) => e.json == json, orElse: () => $unknown);

  final String? json;
  String toJson() {
    final value = json;
    if (value == null) {
      throw StateError(
        'Cannot convert enum value with null JSON representation to String. '
        'This usually happens for \$unknown or @JsonValue(null) entries.',
      );
    }
    return value as String;
  }

  @override
  String toString() => json?.toString() ?? super.toString();

  /// Returns all defined enum values excluding the $unknown value.
  static List<QuoteDtoReferralError> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
