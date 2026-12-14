@Tags(['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/phone_screen.dart';

import '../helpers.dart';
import 'golden_helpers.dart';

void main() {
  GoldenTestScenario scenario(String name, Brightness brightness) =>
      goldenRouterScenario(
        name: name,
        router: pushedGoldenRouter(Routes.login, () => const PhoneScreen()),
        overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())],
        brightness: brightness,
      );

  goldenTest(
    'Sign-in (phone entry)',
    fileName: 'sign_in',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        scenario('light', Brightness.light),
        scenario('dark', Brightness.dark),
      ],
    ),
  );
}
