@Tags(['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/features/account/account_screen.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';

import '../helpers.dart';
import 'golden_helpers.dart';

void main() {
  GoldenTestScenario scenario(String name, Brightness brightness) {
    final notifications = FakeNotificationRepository()
      ..inbox.add(
        testNotification('n1', createdAt: DateTime.utc(2026, 10, 3, 4)),
      );
    return goldenRouterScenario(
      name: name,
      router: testRouter(
        {Routes.account: () => const AccountScreen()},
        initial: Routes.account,
      ),
      overrides: [
        sessionProvider.overrideWith(SignedInSession.new),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([
            testAddress(),
            testAddress(id: 'a2', label: 'Work', isPrimary: false),
          ]),
        ),
        notificationRepositoryProvider.overrideWithValue(notifications),
        goldenStartupOverride(),
      ],
      brightness: brightness,
    );
  }

  goldenTest(
    'Account',
    fileName: 'account',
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
