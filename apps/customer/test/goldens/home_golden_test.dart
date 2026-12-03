@Tags(['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'golden_helpers.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(const {});
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(resetGoldenLocale);

  List<Override> overrides() {
    final orders = FakeOrderRepository()
      ..listed.add(
        testOrder(
          id: 'o-1',
          number: 'ID001042',
          status: OrderStatus.processing,
          deliveryDate: '2099-10-06',
          pieces: 12,
          totalPaise: 18000,
        ),
      );
    final notifications = FakeNotificationRepository()
      ..inbox.add(
        testNotification('n1', createdAt: DateTime.utc(2026, 10, 3, 4)),
      );
    return [
      ...goldenBasketOverrides(prefs, catalog: goldenHomeCatalog()),
      addressRepositoryProvider.overrideWithValue(
        FakeAddressRepository([testAddress()]),
      ),
      orderRepositoryProvider.overrideWithValue(orders),
      notificationRepositoryProvider.overrideWithValue(notifications),
    ];
  }

  GoldenTestScenario scenario(
    String name, {
    required Brightness brightness,
    Locale locale = english,
  }) => goldenRouterScenario(
    name: name,
    router: testRouter(
      {Routes.home: () => const HomeScreen()},
      initial: Routes.home,
    ),
    overrides: overrides(),
    brightness: brightness,
    locale: locale,
  );

  goldenTest(
    'Home (signed in, active order, popular prices)',
    fileName: 'home',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 4,
      children: [
        scenario('light', brightness: Brightness.light),
        scenario('dark', brightness: Brightness.dark),
        scenario('telugu light', brightness: Brightness.light, locale: telugu),
        scenario('telugu dark', brightness: Brightness.dark, locale: telugu),
      ],
    ),
  );
}
