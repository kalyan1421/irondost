// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';

import 'clients/openapi_client.dart';

/// Laundry API `v1.0`.
///
/// Firebase phone-OTP ID token as Bearer. Money in paise. Dates are IST (YYYY-MM-DD).
class IronDostAdminApi {
  IronDostAdminApi(
    Dio dio, {
    String? baseUrl,
  })  : _dio = dio,
        _baseUrl = baseUrl;

  final Dio _dio;
  final String? _baseUrl;

  static String get version => '1.0';

  OpenapiClient? _openapi;

  OpenapiClient get openapi => _openapi ??= OpenapiClient(_dio, baseUrl: _baseUrl);
}
