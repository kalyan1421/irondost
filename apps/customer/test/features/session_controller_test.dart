import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/data/wake_retry.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/login_controller.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/push/device_registrar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

/// The real SessionController against a fake HTTP layer: what each API answer turns into.
class _Api implements HttpClientAdapter {
  /// Answers by path: a status and a JSON body.
  final answers = <String, (int, Object)>{};
  final requests = <(String, String, Object?)>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add((options.method, options.path, options.data));
    final (status, body) = answers[options.path] ?? (404, {'statusCode': 404, 'code': 'NOT_FOUND'});
    return ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  }

  @override
  void close({bool force = false}) {}
}

class _NoPush extends DeviceRegistrar {
  _NoPush(super.api);
  @override
  Future<void> register() async {}
  @override
  Future<void> unregister() async {}
}

Map<String, Object?> user({String? name, String? email}) => {
      'id': 'u1',
      'phone': '+919876543210',
      'phoneVerified': true,
      'name': name,
      'email': email,
      'role': 'CUSTOMER',
      'isActive': true,
      'isProfileComplete': name != null,
      'offersPush': true,
      'createdAt': '2026-11-01T00:00:00.000Z',
    };

Map<String, Object> refusal(int status, String code) => {'statusCode': status, 'code': code, 'message': code};

void main() {
  late _Api http;
  late FakeAuth auth;
  late ProviderContainer container;

  setUp(() async {
    WakeRetry.delay = Duration.zero;
    // Signing out also clears any interrupted payment kept in preferences.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    http = _Api();
    auth = FakeAuth()..signedIn = true;
    final api = IronDostApi(Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = http);
    container = ProviderContainer(retry: noAutomaticRetry, overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      apiProvider.overrideWithValue(api),
      deviceRegistrarProvider.overrideWithValue(_NoPush(api)),
      sharedPreferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
  });

  Future<Object?> settle() async {
    try {
      return await container.read(sessionProvider.future);
    } catch (e) {
      return e;
    }
  }

  test('nobody signed in on this phone: signed out, without calling the API', () async {
    auth.signedIn = false;
    expect(await settle(), isA<SignedOut>());
    expect(http.requests, isEmpty);
  });

  test('a new customer is signed in with an incomplete profile (the name screen comes next)', () async {
    http.answers['/v1/auth/session'] = (200, user());
    final s = await settle();
    expect(s, isA<SignedIn>());
    expect((s! as SignedIn).profile.isComplete, isFalse);
    expect(jsonEncode(http.requests.single.$3), contains('"app":"CUSTOMER"'));
  });

  test('a paused account shows the paused screen and stays signed in to Firebase', () async {
    http.answers['/v1/auth/session'] = (403, refusal(403, 'ACCOUNT_DISABLED'));
    expect(await settle(), isA<AccountPaused>());
    expect(auth.signedIn, isTrue);
  });

  test('a staff number in the customer app is signed out', () async {
    http.answers['/v1/auth/session'] = (403, refusal(403, 'WRONG_APP'));
    expect(await settle(), isA<WrongApp>());
    expect(auth.signedIn, isFalse);
  });

  test('a token the API no longer accepts signs the phone out', () async {
    http.answers['/v1/auth/session'] = (401, refusal(401, 'UNAUTHORIZED'));
    expect(await settle(), isA<SignedOut>());
    expect(auth.signedIn, isFalse);
  });

  test('a server error is an error the app can retry, not a sign-out', () async {
    http.answers['/v1/auth/session'] = (500, refusal(500, 'INTERNAL'));
    expect(await settle(), isA<ApiFailure>());
    expect(auth.signedIn, isTrue);

    http.answers['/v1/auth/session'] = (200, user(name: 'Priya Sharma'));
    await container.read(sessionProvider.notifier).retry();
    expect(container.read(sessionProvider).value, isA<SignedIn>());
  });

  test('saving the name completes the profile; a blank email is sent as null', () async {
    http.answers['/v1/auth/session'] = (200, user());
    await settle();
    http.answers['/v1/me'] = (200, user(name: 'Priya Sharma'));

    await container.read(sessionProvider.notifier).saveProfile(name: 'Priya Sharma', email: '');

    final s = container.read(sessionProvider).value! as SignedIn;
    expect(s.profile.isComplete, isTrue);
    expect(s.profile.name, 'Priya Sharma');
    final (method, path, body) = http.requests.last;
    expect((method, path), ('PATCH', '/v1/me'));
    final sent = jsonDecode(jsonEncode(body)) as Map<String, Object?>;
    expect(sent['name'], 'Priya Sharma');
    expect(sent['email'], isNull);
  });

  test('a refused profile save throws (the name screen turns it into a message) and leaves the session as it was', () async {
    http.answers['/v1/auth/session'] = (200, user());
    await settle();
    http.answers['/v1/me'] = (400, refusal(400, 'VALIDATION'));

    await expectLater(container.read(sessionProvider.notifier).saveProfile(name: 'P'), throwsA(isA<DioException>()));
    expect((container.read(sessionProvider).value! as SignedIn).profile.isComplete, isFalse);
  });

  test('signing out forgets the customer', () async {
    http.answers['/v1/auth/session'] = (200, user(name: 'Priya Sharma'));
    await settle();
    await container.read(sessionProvider.notifier).signOut();
    expect(container.read(sessionProvider).value, isA<SignedOut>());
    expect(auth.signedIn, isFalse);
    expect(container.read(signedInUserIdProvider), isNull);
  });

  test('signing out forgets the number typed on the phone screen ("Use a different account")', () async {
    http.answers['/v1/auth/session'] = (200, user(name: 'Priya Sharma'));
    await settle();
    await container.read(loginProvider.notifier).sendCode('12345');
    expect(container.read(loginProvider).phone, '12345');
    await container.read(sessionProvider.notifier).signOut();
    expect(container.read(loginProvider).phone, isEmpty);
  });
}
