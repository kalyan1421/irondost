import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/core/crash_log.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';

import 'test_helpers.dart';

class _FakeFirebaseClientAuth implements FirebaseClientAuth {
  bool signedIn = false;
  String? lastCustomToken;
  String currentIdToken = 'firebase-id-token-1';
  String refreshedIdToken = 'firebase-id-token-2';
  int signOutCount = 0;

  @override
  bool get hasCurrentUser => signedIn;

  @override
  Future<void> signInWithCustomToken(String customToken) async {
    lastCustomToken = customToken;
    signedIn = true;
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    if (!signedIn) return null;
    if (forceRefresh) {
      currentIdToken = refreshedIdToken;
    }
    return currentIdToken;
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    signedIn = false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(CrashLog.resetForTest);

  group('buildAdminDio auth interceptor', () {
    test(
      'adds Authorization Bearer header from AuthRepository.token()',
      () async {
        final auth = FakeAuthRepository.signedIn(token: 'token-abc');
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter(
          (_) => FakeHttpClientAdapter.json(<String, Object?>{'ok': true}),
        );
        final dio = buildAdminDio(
          auth: auth,
          baseUrl: 'https://api.irondost.in',
          adapter: adapter,
        );
        addTearDown(dio.close);

        final response = await dio.get<Map<String, Object?>>('/v1/me');
        expect(response.statusCode, 200);
        expect(adapter.requests, hasLength(1));
        expect(
          adapter.requests.single.headers['Authorization'],
          'Bearer token-abc',
        );
        expect(auth.forceRefreshCalls, 0);
        expect(auth.signOutCalls, 0);
      },
    );

    test(
      'on 401 refreshes token once and retries; succeeds without sign-out',
      () async {
        final auth = FakeAuthRepository.signedIn(
          token: 'expired-token',
          refreshedToken: 'fresh-token',
        );
        addTearDown(auth.dispose);

        var callCount = 0;
        final adapter = FakeHttpClientAdapter((options) {
          callCount++;
          if (callCount == 1) {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 401,
              'code': 'UNAUTHORIZED',
              'message': 'Invalid or expired token',
            }, statusCode: 401);
          }
          return FakeHttpClientAdapter.json(<String, Object?>{'ok': true});
        });

        final dio = buildAdminDio(
          auth: auth,
          baseUrl: 'https://api.irondost.in',
          adapter: adapter,
        );
        addTearDown(dio.close);

        final response = await dio.get<Map<String, Object?>>(
          '/v1/admin/dashboard',
        );
        expect(response.statusCode, 200);
        expect(adapter.requests, hasLength(2));
        expect(
          adapter.requests[0].headers['Authorization'],
          'Bearer expired-token',
        );
        expect(
          adapter.requests[1].headers['Authorization'],
          'Bearer fresh-token',
        );
        expect(auth.forceRefreshCalls, 1);
        expect(auth.signOutCalls, 0);
      },
    );

    test('on 401 refreshes once, retries once, and signs out when retry still returns 401', () async {
      final auth = FakeAuthRepository.signedIn(
        token: 'stale-1',
        refreshedToken: 'stale-2',
      );
      addTearDown(auth.dispose);

      final adapter = FakeHttpClientAdapter(
        (_) => FakeHttpClientAdapter.json(<String, Object?>{
          'statusCode': 401,
          'code': 'UNAUTHORIZED',
          'message': 'Token revoked',
        }, statusCode: 401),
      );

      final dio = buildAdminDio(
        auth: auth,
        baseUrl: 'https://api.irondost.in',
        adapter: adapter,
      );
      addTearDown(dio.close);

      await expectLater(
        () => dio.get<Map<String, Object?>>('/v1/admin/dashboard'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(2));
      expect(adapter.requests[0].headers['Authorization'], 'Bearer stale-1');
      expect(adapter.requests[1].headers['Authorization'], 'Bearer stale-2');
      expect(auth.forceRefreshCalls, 1);
      expect(auth.signOutCalls, 1);
      expect(auth.isSignedIn, isFalse);
    });

    test('does not refresh or sign out when public /v1/auth/admin-login returns 401', () async {
      final auth = FakeAuthRepository.signedOut();
      addTearDown(auth.dispose);

      final adapter = FakeHttpClientAdapter(
        (_) => FakeHttpClientAdapter.json(<String, Object?>{
          'statusCode': 401,
          'code': 'INVALID_CREDENTIALS',
          'message': 'The email or password is not right.',
        }, statusCode: 401),
      );

      final dio = buildAdminDio(
        auth: auth,
        baseUrl: 'https://api.irondost.in',
        adapter: adapter,
      );
      addTearDown(dio.close);

      await expectLater(
        () => dio.post<Map<String, Object?>>(
          '/v1/auth/admin-login',
          data: <String, String>{
            'email': 'asha@irondost.in',
            'password': 'wrong',
          },
        ),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.headers['Authorization'], isNull);
      expect(auth.forceRefreshCalls, 0);
      expect(auth.signOutCalls, 0);
    });
  });

  group('ApiFailure mapping', () {
    final dummyOptions = RequestOptions(path: '/v1/admin/orders');

    test(
      'maps offline, timeout, 401, 4xx with code/message, and 5xx cleanly',
      () {
        final offline = ApiFailure.from(
          DioException(
            requestOptions: dummyOptions,
            type: DioExceptionType.connectionError,
          ),
        );
        expect(offline.kind, ApiFailureKind.offline);
        expect(offline.isConnectivity, isTrue);

        final timeout = ApiFailure.from(
          DioException(
            requestOptions: dummyOptions,
            type: DioExceptionType.receiveTimeout,
          ),
        );
        expect(timeout.kind, ApiFailureKind.timeout);
        expect(timeout.isConnectivity, isTrue);

        final conflict = ApiFailure.from(
          DioException(
            requestOptions: dummyOptions,
            type: DioExceptionType.badResponse,
            response: Response<Object?>(
              requestOptions: dummyOptions,
              statusCode: 409,
              data: <String, Object?>{
                'statusCode': 409,
                'code': 'ALREADY_DECIDED',
                'message': 'Payment was already confirmed.',
              },
            ),
          ),
        );
        expect(conflict.kind, ApiFailureKind.rejected);
        expect(conflict.statusCode, 409);
        expect(conflict.code, 'ALREADY_DECIDED');
        expect(conflict.message, 'Payment was already confirmed.');

        final server = ApiFailure.from(
          DioException(
            requestOptions: dummyOptions,
            type: DioExceptionType.badResponse,
            response: Response<Object?>(
              requestOptions: dummyOptions,
              statusCode: 500,
              data: <String, Object?>{
                'statusCode': 500,
                'message': 'PrismaClientKnownRequestError: raw SQL stack trace',
              },
            ),
          ),
        );
        expect(server.kind, ApiFailureKind.server);
        expect(server.statusCode, 500);
        // Internal 5xx stack details must never be exposed in message.
        expect(server.message, 'Server error. Try again shortly.');
      },
    );
  });

  group('DefaultAuthRepository', () {
    test('completes custom-token email sign-in and sets CrashLog user id without PII', () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final recordedUserIds = <String>[];
      CrashLog.userIdSink = recordedUserIds.add;

      final firebase = _FakeFirebaseClientAuth();
      late final DefaultAuthRepository repo;
      late final Dio dio;

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/auth/admin-login') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'token': 'custom-firebase-token',
          });
        }
        if (options.uri.path == '/v1/auth/session') {
          expect(
            options.headers['Authorization'],
            'Bearer firebase-id-token-1',
          );
          return FakeHttpClientAdapter.json(
            testAdminUser(
              id: 'uuid-staff-42',
              email: 'asha@irondost.in',
              phone: '+919876543210',
              role: Role.superAdmin,
            ).toJson(),
          );
        }
        throw StateError('Unexpected path ${options.uri.path}');
      });

      repo = DefaultAuthRepository(
        api: () => IronDostAdminApi(dio),
        firebaseAuth: firebase,
        firebaseEnabled: true,
        isDev: true,
      );
      dio = buildAdminDio(
        auth: repo,
        baseUrl: 'https://api.irondost.in',
        adapter: adapter,
      );
      addTearDown(() {
        repo.dispose();
        dio.close();
      });

      final user = await repo.signIn(
        email: 'asha@irondost.in',
        password: 'strong-password',
      );

      expect(firebase.lastCustomToken, 'custom-firebase-token');
      expect(user.role, Role.superAdmin);
      expect(repo.isSignedIn, isTrue);
      expect(recordedUserIds, <String>['uuid-staff-42']);

      await repo.signOut();
      expect(repo.isSignedIn, isFalse);
      expect(firebase.signOutCount, 1);
      expect(recordedUserIds.last, isEmpty);
    });

    test('persists dev token in secure storage and refuses email sign-in when Firebase is off', () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      const storage = FlutterSecureStorage();

      late final DefaultAuthRepository repo;
      late final Dio dio;

      final adapter = FakeHttpClientAdapter((options) {
        expect(options.headers['Authorization'], 'Bearer dev:+919876543210');
        return FakeHttpClientAdapter.json(
          testAdminUser(role: Role.admin).toJson(),
        );
      });

      repo = DefaultAuthRepository(
        api: () => IronDostAdminApi(dio),
        storage: storage,
        firebaseEnabled: false,
        isDev: true,
      );
      dio = buildAdminDio(
        auth: repo,
        baseUrl: 'http://localhost:4000',
        adapter: adapter,
      );
      addTearDown(() {
        repo.dispose();
        dio.close();
      });

      await expectLater(
        () => repo.signIn(email: 'asha@irondost.in', password: 'secret'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.kind,
            'kind',
            AuthFailureKind.firebaseNotConfigured,
          ),
        ),
      );

      await repo.devSignIn(phone: '98765 43210');
      expect(repo.isSignedIn, isTrue);
      expect(
        await storage.read(key: DefaultAuthRepository.devTokenStorageKey),
        'dev:+919876543210',
      );
    });
  });
}
