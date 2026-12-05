@Tags(['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/basket/basket_screen.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'golden_helpers.dart';

/// A pickup window already chosen, so the footer shows "Continue to checkout" ready.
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
      'basket.v1':
          '{"lines":{"shirt":2,"trousers":1,"saree":1},"promoCode":null}',
    });
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(resetGoldenLocale);

  GoldenTestScenario scenario(
    String name, {
    required Brightness brightness,
    Locale locale = english,
  }) => goldenScenario(
    name: name,
    child: const BasketScreen(),
    overrides: [
      ...goldenBasketOverrides(prefs),
      scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
      scheduleChoiceProvider.overrideWith(_PickedSlotSchedule.new),
      addressRepositoryProvider.overrideWithValue(
        FakeAddressRepository([testAddress()]),
      ),
    ],
    brightness: brightness,
    locale: locale,
  );

  goldenTest(
    'Basket with three items',
    fileName: 'basket',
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
