@Tags(['golden'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/orders/care_note_view.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'golden_helpers.dart';

void main() {
  late SharedPreferences prefs;
  late Uint8List placeholderPhotoBytes;

  setUpAll(() {
    placeholderPhotoBytes = File(
      'test/fixtures/admin-offer-banner.webp',
    ).readAsBytesSync();
  });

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
  final pickedUp = DateTime.utc(2026, 10, 1, 12, 10);
  final deliveredAt = DateTime.utc(2026, 10, 3, 14, 12);
  final order = testOrder(
    id: 'd1',
    number: 'ID001038',
    status: OrderStatus.delivered,
    method: PaymentMethod.cod,
    paymentStatus: PaymentStatus.paid,
    paidPaise: 18000,
    totalPaise: 18000,
    pieces: 12,
    pickedUpAt: pickedUp,
    deliveredAt: deliveredAt,
    deliveryDriver: driver,
    delivery: OrderDeliveryDto(
      photos: [
        DeliveryPhotoDto(
          url: 'asset://test-fixtures/delivery-photo',
          takenAt: deliveredAt,
        ),
      ],
    ),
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
      orderPhotoProvider.overrideWith(
        (ref, url) => MemoryImage(placeholderPhotoBytes),
      ),
    ],
    brightness: brightness,
    locale: locale,
  );

  goldenTest(
    'Order detail (delivered with delivery photo)',
    fileName: 'order_detail_delivered',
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
