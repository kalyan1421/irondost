// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

@JsonEnum()
enum DistanceBand {
  @JsonValue('UNDER_6')
  under6('UNDER_6'),
  @JsonValue('KM_6_8')
  km68('KM_6_8'),
  @JsonValue('KM_8_10')
  km810('KM_8_10'),
  @JsonValue('KM_10_PLUS')
  km10Plus('KM_10_PLUS'),
  @JsonValue('UNKNOWN')
  unknown('UNKNOWN'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const DistanceBand(this.json);

  factory DistanceBand.fromJson(String json) =>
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
  static List<DistanceBand> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
