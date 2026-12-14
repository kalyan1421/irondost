@Tags(['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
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

  const driver = PersonRefDto(
    id: 'd1',
    name: 'Ravi K.',
    phone: '+919876500001',
  );
  final order = testOrder(
    id: 'a2',
    number: 'ID001042',
    status: OrderStatus.processing,
    totalPaise: 18000,
    pieces: 12,
    pickedUpAt: DateTime.utc(2026, 10, 1, 12, 10),
    deliveryDate: '2099-10-06',
    pickupDriver: driver,
  );

  GoldenTestScenario scenario(
    String name, {
    required Brightness brightness,
    Locale locale = english,
  }) => goldenRouterScenario(
    name: name,
    router: pushedGoldenRouter(
      Routes.order(order.id),
      () => OrderDetailScreen(orderId: order.id, initial: order),
    ),
    overrides: [
      ...goldenBasketOverrides(prefs),
      orderRepositoryProvider.overrideWithValue(
        FakeOrderRepository()..orders[order.id] = order,
      ),
    ],
    brightness: brightness,
    locale: locale,
  );

  goldenTest(
    'Order detail (in progress)',
    fileName: 'order_detail_in_progress',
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
