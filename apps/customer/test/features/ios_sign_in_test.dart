import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/env.dart';
import 'package:irondost_customer/app/redirect.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/google_sign_in_button.dart';
import 'package:irondost_customer/features/auth/name_screen.dart';
import 'package:irondost_customer/features/auth/phone_screen.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/auth/welcome_screen.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

/// The name screen, built once the session has loaded (the router only shows it to a signed-in customer).
Widget _afterSession(Widget screen) => Consumer(
  builder: (context, ref, _) => ref.watch(sessionProvider).hasValue ? screen : const SizedBox.shrink(),
);

/// A signed-in customer with a given profile and a record of sign-outs.
class _Session extends SessionController {
  _Session(this.profile);
  final Profile profile;
  int signOuts = 0;

  @override
  Future<Session> build() async => SignedIn(profile);

  @override
  Future<void> signOut() async {
    signOuts++;
    state = const AsyncData(SignedOut());
  }
}

/// Runs [body] as if on [platform]. The override has to be cleared before the test body ends.
Future<void> onPlatform(TargetPlatform platform, Future<void> Function() body) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

void main() {
  group('Social sign-in options', () {
    testWidgets('Welcome stays as before: no Apple or Google buttons on any phone', (tester) async {
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        await onPlatform(platform, () async {
          await tester.pumpWidget(themed(const WelcomeScreen(), overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())]));
          expect(find.text('Get started'), findsOneWidget);
          expect(find.text('Sign in with Apple'), findsNothing);
          expect(find.text('Sign in with Google'), findsNothing);
          expect(find.text('or'), findsNothing);
        });
      }
    });

    testWidgets('Android mobile number screen: Sign in with Google right below the number box, no Apple', (tester) => onPlatform(TargetPlatform.android, () async {
      expect(GoogleSignInOption.offered, isTrue);
      await tester.pumpWidget(themed(const PhoneScreen(), overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())]));
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('Sign in with Apple'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Sign in with Google')).dy,
        greaterThan(tester.getBottomLeft(find.byType(TextField)).dy),
      );
    }));

    testWidgets('iPhone mobile number screen: Sign in with Apple then Sign in with Google, below the number box', (tester) => onPlatform(TargetPlatform.iOS, () async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(themed(const PhoneScreen(), overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())]));
      expect(find.text('Send code'), findsOneWidget);
      expect(find.text('Sign in with Apple'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);
      final fieldBottom = tester.getBottomLeft(find.byType(TextField)).dy;
      final apple = tester.getTopLeft(find.text('Sign in with Apple')).dy;
      expect(apple, greaterThan(fieldBottom));
      expect(apple, lessThan(tester.getTopLeft(find.text('Sign in with Google')).dy));
    }));

    testWidgets('Send code sits right under the number box, before "or" and the Apple and Google buttons', (tester) => onPlatform(TargetPlatform.iOS, () async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(const PhoneScreen(), overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())]));
      final fieldBottom = tester.getBottomLeft(find.byType(TextField)).dy;
      final sendTop = tester.getTopLeft(find.text('Send code')).dy;
      expect(sendTop, greaterThan(fieldBottom));
      expect(sendTop, lessThan(tester.getTopLeft(find.text('or')).dy));
      expect(tester.getTopLeft(find.text('or')).dy, lessThan(tester.getTopLeft(find.text('Sign in with Apple')).dy));
      // Everything scrolls as one page: nothing is pinned under the list.
      expect(find.descendant(of: find.byType(ListView), matching: find.text('Send code')), findsOneWidget);
    }));

    testWidgets('Sign in with Google shows the Google G mark, like Apple shows its logo', (tester) => onPlatform(TargetPlatform.android, () async {
      await tester.pumpWidget(themed(const PhoneScreen(), overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())]));
      final mark = find.byKey(const ValueKey('google-g-mark'));
      expect(mark, findsOneWidget);
      expect(tester.getCenter(mark).dx, lessThan(tester.getTopLeft(find.text('Sign in with Google')).dx));
    }));

    for (final brightness in Brightness.values) {
      testWidgets('Sign in with Apple is ${brightness == Brightness.dark ? 'white on a dark page' : 'black on a light page'}', (tester) => onPlatform(TargetPlatform.iOS, () async {
        await tester.pumpWidget(themed(const PhoneScreen(), overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())], brightness: brightness));
        final button = tester.widget<FilledButton>(find.ancestor(of: find.text('Sign in with Apple'), matching: find.byType(FilledButton)));
        final fill = button.style!.backgroundColor!.resolve(<WidgetState>{});
        final text = button.style!.foregroundColor!.resolve(<WidgetState>{});
        expect(fill, brightness == Brightness.dark ? Colors.white : Colors.black);
        expect(text, brightness == Brightness.dark ? Colors.black : Colors.white);
      }));
    }

    testWidgets('cancelling Apple shows no snackbar; unavailable and generic failures show their messages', (tester) => onPlatform(TargetPlatform.iOS, () async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final auth = FakeAuth()..appleFailure = const AuthFailure(AuthFailureKind.appleCancelled);
      await tester.pumpWidget(themed(const PhoneScreen(), overrides: [authRepositoryProvider.overrideWithValue(auth)]));

      await tester.tap(find.text('Sign in with Apple'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      auth.appleFailure = const AuthFailure(AuthFailureKind.appleUnavailable);
      await tester.tap(find.text('Sign in with Apple'));
      await tester.pumpAndSettle();
      expect(find.text("Apple sign-in isn't set up in this build yet. Sign in with your mobile number."), findsOneWidget);

      auth.appleFailure = const AuthFailure(AuthFailureKind.unknown);
      await tester.tap(find.text('Sign in with Apple'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't sign in with Apple. Try again, or use your mobile number."), findsOneWidget);
    }));

    testWidgets('while Apple sign-in is running, Google and Apple buttons are disabled against double taps', (tester) => onPlatform(TargetPlatform.iOS, () async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final hold = Completer<void>();
      final auth = FakeAuth()..appleHold = hold;
      final session = _Session(const Profile(id: 'a1', name: 'Asha', isComplete: true));
      await tester.pumpWidget(
        themed(
          const PhoneScreen(),
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            sessionProvider.overrideWith(() => session),
          ],
        ),
      );

      await tester.tap(find.text('Sign in with Apple'));
      await tester.pump();
      expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Sign in with Google')).onPressed, isNull);
      await tester.tap(find.text('Sign in with Google'), warnIfMissed: false);
      await tester.pump();
      expect(auth.googleSignIns, 0);
      expect(auth.appleSignIns, 1);

      hold.complete();
      await tester.pumpAndSettle();
    }));
  });

  group('Name screen', () {
    testWidgets('with the keyboard up, the Full name label stays clear of the step bar (W09)', (tester) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3
        ..viewInsets = const FakeViewPadding(bottom: 336 * 3);
      addTearDown(tester.view.reset);
      final session = _Session(const Profile(id: 'n1', isComplete: false));
      await tester.pumpWidget(themed(_afterSession(const NameScreen()), overrides: [sessionProvider.overrideWith(() => session)]));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField).first);
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(LinearProgressIndicator));
      final label = tester.getRect(find.text('Full name').last);
      expect(label.top, greaterThanOrEqualTo(bar.bottom + 8), reason: 'label $label, bar $bar');
    });

    testWidgets('shows the email a Google customer already has, so saving cannot erase it', (tester) async {
      final session = _Session(const Profile(id: 'g1', email: 'gina@example.com', isComplete: false));
      await tester.pumpWidget(themed(_afterSession(const NameScreen()), overrides: [sessionProvider.overrideWith(() => session)]));
      await tester.pumpAndSettle();
      expect(find.text('gina@example.com'), findsOneWidget);
    });

    testWidgets('an Apple customer with no name or email yet lands on the name screen with blank fields', (tester) async {
      const appleNoName = Profile(id: 'a1', isComplete: false);
      expect(
        redirectFor(
          startup: const AsyncData(Startup(
            config: PublicConfigDto(
              appName: 'IronDost',
              supportPhone: '+917993434932',
              supportEmail: null,
              minOrderPaise: 0,
              deliveryFeePaise: 0,
              freeDeliveryAbovePaise: null,
              minTurnaroundHours: 20,
              maxAdvanceDays: 30,
              expressEnabled: false,
              expressTurnaroundHours: 24,
              expressSurchargePercent: 50,
              expressMinFeePaise: 3000,
              slots: [],
            ),
            installedVersion: '2.4.3',
          )),
          session: const AsyncData(SignedIn(appleNoName)),
          addresses: const AsyncData([]),
          location: Routes.welcome,
        ),
        Routes.setupName,
      );

      final session = _Session(appleNoName);
      await tester.pumpWidget(themed(_afterSession(const NameScreen()), overrides: [sessionProvider.overrideWith(() => session)]));
      await tester.pumpAndSettle();
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].controller!.text, isEmpty);
      expect(fields[1].controller!.text, isEmpty);
    });

    testWidgets('lets someone who picked the wrong account sign out', (tester) async {
      final session = _Session(const Profile(id: 'g1', isComplete: false));
      await tester.pumpWidget(themed(_afterSession(const NameScreen()), overrides: [sessionProvider.overrideWith(() => session)]));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use a different account'));
      await tester.pumpAndSettle();
      expect(session.signOuts, 1);
    });
  });

  group('release configuration', () {
    test('accepts the production settings', () {
      expect(AppEnv.problemFor(apiBaseUrl: 'https://api.example.com', authMode: 'firebase', flavor: 'prod'), isNull);
    });

    test('refuses a dev flavor, dev sign-in or a non-https address', () {
      expect(AppEnv.problemFor(apiBaseUrl: 'https://api.example.com', authMode: 'firebase', flavor: 'dev'), contains('FLAVOR'));
      expect(AppEnv.problemFor(apiBaseUrl: 'https://api.example.com', authMode: 'dev', flavor: 'prod'), contains('AUTH_MODE'));
      expect(AppEnv.problemFor(apiBaseUrl: 'http://localhost:4000', authMode: 'firebase', flavor: 'prod'), contains('https'));
    });

    test('only the prod flavor may ship', () {
      expect(AppEnv.problemFor(apiBaseUrl: 'https://api.example.com', authMode: 'firebase', flavor: 'staging'), contains('FLAVOR'));
      expect(AppEnv.problemFor(apiBaseUrl: 'https://api.example.com', authMode: 'firebase', flavor: 'Prod'), contains('FLAVOR'));
      expect(AppEnv.problemFor(apiBaseUrl: 'https://api.example.com', authMode: 'firebase', flavor: ''), contains('FLAVOR'));
    });
  });
}
