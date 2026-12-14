@Tags(<String>['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/features/auth/sign_in_screen.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

void main() {
  GoldenTestScenario scenario() {
    final auth = FakeAuthRepository.signedOut();
    addTearDown(auth.dispose);
    return goldenRouterScenario(
      name: 'light',
      router: singleRouteGoldenRouter(
        AdminRoutes.signIn,
        () => const SignInScreen(),
      ),
      overrides: goldenAdminOverrides(auth: auth),
    );
  }

  goldenTest(
    'Sign-in screen',
    fileName: 'sign_in',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 1,
      children: <GoldenTestScenario>[scenario()],
    ),
  );
}
