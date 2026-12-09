import 'dart:io';

import 'package:dio/dio.dart';

import '../l10n/l10n.dart';

enum ApiFailureKind {
  /// No connection, DNS failure, or the request never reached the server.
  offline,

  /// The server took too long to respond.
  timeout,

  /// 5xx: the API or an upstream service failed.
  server,

  /// 401: invalid or expired credentials.
  unauthorized,

  /// Any other 4xx response (`{ statusCode, code, message, details? }`).
  rejected,
}

/// Typed API error mapped from [DioException] with safe English messages.
class ApiFailure implements Exception {
  ApiFailure(
    this.kind, {
    this.statusCode,
    this.code,
    String? message,
    this.details,
  }) : message =
           message ??
           switch (kind) {
             ApiFailureKind.offline =>
               'No internet connection. Check your network and try again.',
             ApiFailureKind.timeout => 'The request timed out. Try again.',
             ApiFailureKind.server => 'Server error. Try again shortly.',
             ApiFailureKind.unauthorized =>
               'Your session expired. Sign in again.',
             ApiFailureKind.rejected => 'Request could not be completed.',
           };

  final ApiFailureKind kind;
  final int? statusCode;
  final String? code;
  final String message;
  final Map<String, Object?>? details;

  bool get isConnectivity =>
      kind == ApiFailureKind.offline || kind == ApiFailureKind.timeout;

  bool get isTooManyRequests =>
      statusCode == 429 || code == 'TOO_MANY_ATTEMPTS';

  /// Localized English message suitable for displaying in the UI.
  String userMessage(AppLocalizations l10n) {
    if (isTooManyRequests) {
      return l10n.apiErrorTooManyRequests;
    }
    return switch (kind) {
      ApiFailureKind.offline => l10n.apiErrorOffline,
      ApiFailureKind.timeout => l10n.apiErrorTimeout,
      ApiFailureKind.server => l10n.apiErrorServer,
      ApiFailureKind.unauthorized => l10n.apiErrorUnauthorized,
      ApiFailureKind.rejected =>
        message.isNotEmpty ? message : l10n.apiErrorRejected,
    };
  }

  factory ApiFailure.from(Object error) {
    if (error is ApiFailure) return error;
    if (error is! DioException) {
      return ApiFailure(ApiFailureKind.server);
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiFailure(ApiFailureKind.timeout);
      case DioExceptionType.connectionError:
        return ApiFailure(_classifyConnectionFailure(error));
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode ?? 0;
        final body = error.response?.data;
        final map = body is Map<Object?, Object?>
            ? body
            : const <Object?, Object?>{};
        final rawCode = map['code'];
        final apiCode = rawCode is String && rawCode.isNotEmpty
            ? rawCode
            : null;
        final rawMessage = map['message'];
        String? apiMessage;
        if (rawMessage is String && rawMessage.trim().isNotEmpty) {
          apiMessage = rawMessage.trim();
        } else if (rawMessage is List<Object?>) {
          final joined = rawMessage
              .whereType<String>()
              .map((line) => line.trim())
              .where((line) => line.isNotEmpty)
              .join('\n');
          if (joined.isNotEmpty) apiMessage = joined;
        }
        final rawDetails = map['details'];
        final parsedDetails = rawDetails is Map<Object?, Object?>
            ? <String, Object?>{
                for (final entry in rawDetails.entries)
                  if (entry.key is String) entry.key as String: entry.value,
              }
            : null;
        if (status >= 500) {
          // Never expose internal 5xx server error strings to the UI.
          return ApiFailure(
            ApiFailureKind.server,
            statusCode: status,
            code: apiCode,
            details: parsedDetails,
          );
        }
        if (status == 401) {
          return ApiFailure(
            ApiFailureKind.unauthorized,
            statusCode: status,
            code: apiCode,
            message: apiMessage,
            details: parsedDetails,
          );
        }
        return ApiFailure(
          ApiFailureKind.rejected,
          statusCode: status,
          code: apiCode,
          message:
              apiMessage ??
              (status == 429
                  ? 'Too many requests. Wait a moment and try again.'
                  : null),
          details: parsedDetails,
        );
      case DioExceptionType.badCertificate:
        return ApiFailure(ApiFailureKind.server);
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        final inner = error.error;
        if (inner is ApiFailure) return inner;
        return ApiFailure(_classifyConnectionFailure(error));
    }
  }

  /// Distinguishes a server-side refusal/reset (device is online, API is down) from lack of network/DNS.
  static ApiFailureKind _classifyConnectionFailure(DioException error) {
    final inner = error.error;
    if (inner is HttpException || inner is TlsException) {
      return ApiFailureKind.server;
    }
    if (inner is SocketException) {
      final code = inner.osError?.errorCode;
      // ECONNREFUSED (Darwin 61, Linux/Android 111, Win 10061),
      // ECONNRESET (Darwin 54, Linux/Android 104, Win 10054), EPIPE (32).
      if (code == 61 ||
          code == 111 ||
          code == 10061 ||
          code == 54 ||
          code == 104 ||
          code == 10054 ||
          code == 32) {
        return ApiFailureKind.server;
      }
      final detail =
          '${inner.message} ${inner.osError?.message ?? ''} ${error.message ?? ''}'
              .toLowerCase();
      if (_isServerSocketText(detail)) {
        return ApiFailureKind.server;
      }
      return ApiFailureKind.offline;
    }
    final fallbackText = '${error.message ?? ''} ${inner ?? ''}'.toLowerCase();
    if (_isServerSocketText(fallbackText)) {
      return ApiFailureKind.server;
    }
    return ApiFailureKind.offline;
  }

  static bool _isServerSocketText(String lowerText) {
    return lowerText.contains('connection refused') ||
        lowerText.contains('connection reset') ||
        lowerText.contains('broken pipe') ||
        lowerText.contains('connection closed before full header');
  }

  @override
  String toString() => 'ApiFailure($kind, status=$statusCode, code=$code)';
}
