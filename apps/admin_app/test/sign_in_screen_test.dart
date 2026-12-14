import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  Finder emailField() => find.byKey(const ValueKey<String>('sign-in-email'));
  Finder passwordField() =>
      find.byKey(const ValueKey<String>('sign-in-password'));
  Finder togglePasswordButton() =>
      find.byKey(const ValueKey<String>('sign-in-toggle-password'));
  Finder submitButton() => find.byKey(const ValueKey<String>('sign-in-submit'));
  Finder devPhoneField() =>
      find.byKey(const ValueKey<String>('sign-in-dev-phone'));
  Finder devSubmitButton() =>
      find.byKey(const ValueKey<String>('sign-in-dev-submit'));

  group('SignInScreen', () {
    testWidgets('validates required and malformed email/password fields', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedOut();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(submitButton());
      await tester.pump();

      expect(find.text(en.signInEmailRequired), findsOneWidget);
      expect(find.text(en.signInPasswordRequired), findsOneWidget);
      expect(auth.signInAttempts, isEmpty);

      await tester.enterText(emailField(), 'not-an-email');
      await tester.enterText(passwordField(), 'secret123');
      await tester.tap(submitButton());
      await tester.pump();

      expect(find.text(en.signInEmailInvalid), findsOneWidget);
      expect(auth.signInAttempts, isEmpty);
    });

    testWidgets('toggles password visibility and submits via keyboard done', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedOut();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
        ),
      );
      await tester.pumpAndSettle();

      EditableText editablePassword() => tester.widget<EditableText>(
        find.descendant(
          of: passwordField(),
          matching: find.byType(EditableText),
        ),
      );

      expect(editablePassword().obscureText, isTrue);

      await tester.tap(togglePasswordButton());
      await tester.pump();
      expect(editablePassword().obscureText, isFalse);

      await tester.tap(togglePasswordButton());
      await tester.pump();
      expect(editablePassword().obscureText, isTrue);

      await tester.enterText(emailField(), 'asha@irondost.in');
      await tester.enterText(passwordField(), 'correct-horse-battery');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(auth.signInAttempts, hasLength(1));
      expect(auth.signInAttempts.single.email, 'asha@irondost.in');
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets(
      'shows loading spinner and disables submit while sign-in is in flight',
      (tester) async {
        final completer = Completer<UserDto>();
        final auth = FakeAuthRepository.signedOut()
          ..signInCompleter = completer;
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [authRepositoryProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(emailField(), 'asha@irondost.in');
        await tester.enterText(passwordField(), 'secret123');
        await tester.tap(submitButton());
        await tester.pump();

        final button = tester.widget<FilledButton>(submitButton());
        expect(button.onPressed, isNull);
        expect(
          find.descendant(
            of: submitButton(),
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );

        completer.complete(testAdminUser());
        await tester.pumpAndSettle();

        expect(find.byType(TodayScreen), findsOneWidget);
      },
    );

    testWidgets(
      'displays clear error messages for 401, 429, offline, and Firebase off',
      (tester) async {
        final auth = FakeAuthRepository.signedOut();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [authRepositoryProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(emailField(), 'asha@irondost.in');
        await tester.enterText(passwordField(), 'wrong-pass');

        // 401 Unauthorized (wrong password)
        auth.signInError = ApiFailure(
          ApiFailureKind.unauthorized,
          statusCode: 401,
          code: 'INVALID_CREDENTIALS',
        );
        await tester.tap(submitButton());
        await tester.pumpAndSettle();
        expect(find.text(en.signInErrorWrongPassword), findsOneWidget);

        // 429 Too Many Requests
        auth.signInError = ApiFailure(
          ApiFailureKind.rejected,
          statusCode: 429,
          code: 'TOO_MANY_ATTEMPTS',
        );
        await tester.tap(submitButton());
        await tester.pumpAndSettle();
        expect(find.text(en.signInErrorTooManyTries), findsOneWidget);

        // Offline
        auth.signInError = ApiFailure(ApiFailureKind.offline);
        await tester.tap(submitButton());
        await tester.pumpAndSettle();
        expect(find.text(en.signInErrorOffline), findsOneWidget);

        // Firebase not configured in build
        auth.signInError = const AuthFailure(
          AuthFailureKind.firebaseNotConfigured,
        );
        await tester.tap(submitButton());
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Email sign-in needs Firebase, which is not set up in this build',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'signs out immediately and shows staff-only message when account is CUSTOMER',
      (tester) async {
        final auth = FakeAuthRepository.signedOut()
          ..signInResult = testAdminUser(role: Role.customer);
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [authRepositoryProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(emailField(), 'customer@example.com');
        await tester.enterText(passwordField(), 'password123');
        await tester.tap(submitButton());
        await tester.pumpAndSettle();

        expect(find.byType(SignInScreen), findsOneWidget);
        expect(
          find.text('This app is for IronDost staff only.'),
          findsOneWidget,
        );
        expect(auth.isSignedIn, isFalse);
        expect(auth.signOutCalls, 1);
      },
    );

    testWidgets('dev sign-in validates Indian phone and signs in as admin', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedOut();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(devSubmitButton());
      await tester.enterText(devPhoneField(), '12345');
      await tester.tap(devSubmitButton());
      await tester.pump();
      expect(find.text(en.signInDevPhoneInvalid), findsOneWidget);

      await tester.enterText(devPhoneField(), '+91 98765 43210');
      await tester.tap(devSubmitButton());
      await tester.pumpAndSettle();

      expect(auth.devSignInAttempts, <String>['+91 98765 43210']);
      expect(auth.activeToken, 'dev:+919876543210');
      expect(find.byType(TodayScreen), findsOneWidget);
    });
  });
}
