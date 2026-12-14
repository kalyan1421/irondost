@Tags(['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/checkout/checkout.dart';
import 'package:irondost_customer/features/checkout/checkout_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'golden_helpers.dart';

class _CashCheckout extends CheckoutController {
  @override
  CheckoutState build() => const CheckoutState(method: PaymentMethod.cod);
}

class _PickedSlotSchedule extends ScheduleChoiceController {
  @override
  ScheduleChoice build() => const ScheduleChoice(
    pickupDate: testToday,
    pickup: (date: testToday, slot: TimeSlot.evening),
    delivery: (date: '2026-10-04', slot: TimeSlot.evening),
  );
}

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(const {
      'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}',
    });
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(resetGoldenLocale);

  GoldenTestScenario scenario(String name, Brightness brightness) =>
      goldenRouterScenario(
        name: name,
        router: pushedGoldenRouter(
          Routes.checkout,
          () => const CheckoutScreen(),
        ),
        overrides: [
          ...goldenBasketOverrides(prefs),
          scheduleRepositoryProvider.overrideWithValue(
            FakeScheduleRepository(),
          ),
          scheduleChoiceProvider.overrideWith(_PickedSlotSchedule.new),
          checkoutProvider.overrideWith(_CashCheckout.new),
          addressRepositoryProvider.overrideWithValue(
            FakeAddressRepository([testAddress()]),
          ),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        ],
        brightness: brightness,
      );

  goldenTest(
    'Checkout (slot picked, cash)',
    fileName: 'checkout',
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
