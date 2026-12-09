// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

/// PUBLIC: an ordinary code. REFERRAL_FRIEND: the system REFERRAL discount (never listed to customers).
/// REFERRAL_REWARD: a referrer's personal code; customers only ever see their own.
@JsonEnum()
enum PromotionKind {
  @JsonValue('PUBLIC')
  public('PUBLIC'),
  @JsonValue('REFERRAL_FRIEND')
  referralFriend('REFERRAL_FRIEND'),
  @JsonValue('REFERRAL_REWARD')
  referralReward('REFERRAL_REWARD'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const PromotionKind(this.json);

  factory PromotionKind.fromJson(String json) =>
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
  static List<PromotionKind> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
