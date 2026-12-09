// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

/// NONE: nothing to pay now. PAY_AT_DELIVERY: a pay-on-delivery order that is not delivered yet and has money due. DUE_AFTER_DELIVERY: delivered and still unpaid (and not waived); booking a new order is refused until it is paid.
@JsonEnum()
enum DueState {
  @JsonValue('NONE')
  none('NONE'),
  @JsonValue('PAY_AT_DELIVERY')
  payAtDelivery('PAY_AT_DELIVERY'),
  @JsonValue('DUE_AFTER_DELIVERY')
  dueAfterDelivery('DUE_AFTER_DELIVERY'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const DueState(this.json);

  factory DueState.fromJson(String json) =>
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
  static List<DueState> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
