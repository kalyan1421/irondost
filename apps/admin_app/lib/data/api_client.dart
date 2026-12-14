import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/env.dart';
import '../core/crash_log.dart';
import '../features/auth/auth_repository.dart';
import 'api/export.dart';

export 'api/export.dart';
export 'api_failure.dart';

/// Optional custom [HttpClientAdapter] override for tests so no real sockets open.
final httpClientAdapterProvider = Provider<HttpClientAdapter?>((_) => null);

/// Builds the configured [Dio] instance with bearer injection, one 401 token-refresh retry, and sign-out.
///
/// Pass [auth] directly (tests) or [authOf], which is read on each request. The app uses [authOf] so the Dio
/// provider does not depend on the auth provider while it is built (auth itself calls the API through this Dio).
Dio buildAdminDio({
  AuthRepository? auth,
  AuthRepository Function()? authOf,
  String? baseUrl,
  HttpClientAdapter? adapter,
}) {
  assert(
    (auth == null) != (authOf == null),
    'Pass exactly one of auth or authOf',
  );
  final AuthRepository Function() resolveAuth = authOf ?? () => auth!;
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? AppEnv.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: <String, Object?>{'Accept': 'application/json'},
    ),
  );
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
  }
  dio.interceptors
    ..add(_AuthInterceptor(resolveAuth, dio))
    ..add(_CrashLogInterceptor());
  return dio;
}

/// Shared [Dio] client configured with [AppEnv.apiBaseUrl] and [authRepositoryProvider].
final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final adapter = ref.watch(httpClientAdapterProvider);
  // Read lazily: the auth repository calls the API through this Dio, so watching it here would be a cycle.
  final dio = buildAdminDio(
    authOf: () => ref.read(authRepositoryProvider),
    adapter: adapter,
  );
  ref.onDispose(dio.close);
  return dio;
});

/// Generated typed admin API client (`IronDostAdminApi`).
final Provider<IronDostAdminApi> adminApiProvider = Provider<IronDostAdminApi>(
  (ref) => IronDostAdminApi(ref.watch(dioProvider)),
);

// Plain Interceptor (not QueuedInterceptor) so the retry can re-enter _dio.fetch without deadlocking.
class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._authOf, this._dio);

  final AuthRepository Function() _authOf;
  AuthRepository get _auth => _authOf();
  final Dio _dio;
  static const String _retriedKey = 'admin_auth_retried';

  static bool _isPublicAdminLogin(RequestOptions options) =>
      options.uri.path.endsWith('/v1/auth/admin-login');

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isPublicAdminLogin(options) || options.extra[_retriedKey] == true) {
      return handler.next(options);
    }
    final token = await _auth.token();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  /// On 401 for an authenticated call, refreshes the token once and retries; signs out if still unauthorized.
  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        _isPublicAdminLogin(options) ||
        options.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    String? refreshed;
    try {
      refreshed = await _auth.token(forceRefresh: true);
    } on Object {
      refreshed = null;
    }

    if (refreshed == null || refreshed.isEmpty) {
      await _auth.handleUnauthorized();
      return handler.next(err);
    }

    options
      ..headers['Authorization'] = 'Bearer $refreshed'
      ..extra[_retriedKey] = true;

    try {
      final response = await _dio.fetch<Object?>(options);
      return handler.resolve(response);
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode == 401) {
        await _auth.handleUnauthorized();
      }
      return handler.next(retryError);
    }
  }
}

/// Records failed API call breadcrumbs (HTTP method, path, status/type only — never query strings, headers, or bodies).
class _CrashLogInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    CrashLog.log(
      'api ${err.requestOptions.method} ${err.requestOptions.uri.path} -> ${status ?? err.type.name}',
    );
    handler.next(err);
  }
}
