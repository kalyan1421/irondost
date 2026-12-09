// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

/// How the partner gave the money to the shop: the cash itself, or a UPI transfer of the same amount.
@JsonEnum()
enum CashHandoverMethod {
  @JsonValue('CASH')
  cash('CASH'),
  @JsonValue('UPI')
  upi('UPI'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const CashHandoverMethod(this.json);

  factory CashHandoverMethod.fromJson(String json) =>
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
  static List<CashHandoverMethod> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
