import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/login_controller.dart';
import 'package:irondost_customer/features/auth/session.dart';

import '../helpers.dart';

/// Session that records sign-ins instead of calling the API.
class _FakeSession extends SessionController {
  int signIns = 0;

  @override
  Future<Session> build() async => const SignedOut();

  @override
  Future<void> signedIn() async {
    signIns++;
    state = const AsyncData(SignedIn(Profile(id: 'u1', phone: '+919876543210', isComplete: false)));
  }
}

void main() {
  late FakeAuth auth;
  late _FakeSession session;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuth();
    session = _FakeSession();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        sessionProvider.overrideWith(() => session),
      ],
    );
    addTearDown(container.dispose);
  });

  LoginController login() => container.read(loginProvider.notifier);
  LoginState state() => container.read(loginProvider);

  test('rejects a number that is not a 10-digit Indian mobile, without sending', () async {
    expect(await login().sendCode('12345'), isFalse);
    expect(state().error, AuthFailureKind.invalidNumber);
    expect(auth.sentTo, isEmpty);
  });

  test('sends the code, then signs in with it', () async {
    expect(await login().sendCode('9876543210'), isTrue);
    expect(state().challenge?.phone, '9876543210');
    expect(state().resendAt, isNotNull);

    await login().verify('482916');
    expect(auth.signedIn, isTrue);
    expect(session.signIns, 1);
    expect(state().error, isNull);
  });

  test('keeps the customer on the code screen after a wrong code', () async {
    await login().sendCode('9876543210');
    auth.confirmFailure = const AuthFailure(AuthFailureKind.invalidCode);
    await login().verify('000000');
    expect(state().error, AuthFailureKind.invalidCode);
    expect(state().busy, isFalse);
    expect(session.signIns, 0);
  });

  test('locks after too many requests and still opens the code screen to explain', () async {
    auth.sendFailure = const AuthFailure(AuthFailureKind.tooManyRequests);
    expect(await login().sendCode('9876543210'), isTrue);
    expect(state().locked, isTrue);
  });

  test('resend uses the previous challenge', () async {
    await login().sendCode('9876543210');
    await login().resend();
    expect(auth.sentTo, ['9876543210', '9876543210']);
    expect(state().challenge?.verificationId, 'v-2');
  });

  group('Google', () {
    test('signs in with Google and starts the session', () async {
      expect(await login().signInWithGoogle(), isNull);
      expect(auth.googleSignIns, 1);
      expect(session.signIns, 1);
      expect(state().googleBusy, isFalse);
    });

    test('closing the account picker is reported as cancelled and signs nobody in', () async {
      auth.googleFailure = const AuthFailure(AuthFailureKind.googleCancelled);
      expect(await login().signInWithGoogle(), AuthFailureKind.googleCancelled);
      expect(session.signIns, 0);
      expect(state().googleBusy, isFalse);
    });

    test('a build without Google set up says so', () async {
      auth.googleFailure = const AuthFailure(AuthFailureKind.googleUnavailable);
      expect(await login().signInWithGoogle(), AuthFailureKind.googleUnavailable);
      expect(session.signIns, 0);
    });
  });

  group('Apple', () {
    test('signs in with Apple and starts the session', () async {
      expect(await login().signInWithApple(), isNull);
      expect(auth.appleSignIns, 1);
      expect(session.signIns, 1);
      expect(state().appleBusy, isFalse);
      expect(state().error, isNull);
    });

    test('cancelling the Apple sheet returns appleCancelled with no stored error and starts no session', () async {
      auth.appleFailure = const AuthFailure(AuthFailureKind.appleCancelled);
      expect(await login().signInWithApple(), AuthFailureKind.appleCancelled);
      expect(session.signIns, 0);
      expect(state().appleBusy, isFalse);
      expect(state().error, isNull);
    });

    test('reports appleUnavailable when Apple sign-in cannot run', () async {
      auth.appleFailure = const AuthFailure(AuthFailureKind.appleUnavailable);
      expect(await login().signInWithApple(), AuthFailureKind.appleUnavailable);
      expect(session.signIns, 0);
      expect(state().appleBusy, isFalse);
    });

    test('busy flags block double taps across Apple, Google and phone sign-in', () async {
      final appleHold = Completer<void>();
      auth.appleHold = appleHold;

      final firstApple = login().signInWithApple();
      expect(state().appleBusy, isTrue);
      expect(await login().signInWithApple(), isNull);
      expect(await login().signInWithGoogle(), isNull);
      expect(await login().sendCode('9876543210'), isFalse);
      expect(auth.appleSignIns, 1);
      expect(auth.googleSignIns, 0);
      expect(auth.sentTo, isEmpty);

      appleHold.complete();
      expect(await firstApple, isNull);
      expect(state().appleBusy, isFalse);

      final googleHold = Completer<void>();
      auth.googleHold = googleHold;
      final firstGoogle = login().signInWithGoogle();
      expect(state().googleBusy, isTrue);
      expect(await login().signInWithApple(), isNull);
      expect(auth.appleSignIns, 1);
      googleHold.complete();
      await firstGoogle;
    });

    test('DevAuthRepository signs in as dev-apple:dev.apple@example.com and clears on sign-out', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final dev = DevAuthRepository();
      expect(await dev.hasCredentials(), isFalse);

      await dev.signInWithApple();
      expect(await dev.hasCredentials(), isTrue);
      expect(await dev.token(), 'dev-apple:dev.apple@example.com');
      await dev.revokeAppleIfNeeded();

      // Switching to Google replaces the dev Apple credential, and vice versa.
      await dev.signInWithGoogle();
      expect(await dev.token(), 'dev-google:dev.customer@example.com');
      await dev.signInWithApple();
      expect(await dev.token(), 'dev-apple:dev.apple@example.com');

      await dev.signOut();
      expect(await dev.hasCredentials(), isFalse);
      expect(await dev.token(), isNull);
    });
  });
}
