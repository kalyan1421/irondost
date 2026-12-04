import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/account/account_screen.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket_screen.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/checkout/checkout_screen.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/schedule/schedule_screen.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

/// The key screens in Telugu at 1.3× text on a 390 × 844 phone: nothing may overflow, and the words on screen must be
/// Telugu (so a screen that silently stayed English fails too).
void main() {
  const scale = 1.3;
  const config = PublicConfigDto(
    appName: 'IronDost',
    supportPhone: '+917993434932',
    supportEmail: 'help@irondost.test',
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
  );
  final startup = startupProvider.overrideWith((ref) async => const Startup(config: config, installedVersion: '2.2.0'));

  GoRouter at(String path, Widget screen) => GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox()),
          GoRoute(path: path, builder: (_, _) => screen),
        ],
      )..push(path);

  OrderDto order(OrderStatus status, {String id = 'a2'}) => testOrder(
        id: id,
        status: status,
        totalPaise: 18000,
        pieces: 12,
        pickedUpAt: status == OrderStatus.pending ? null : DateTime.utc(2026, 10, 1, 12, 10),
        deliveredAt: status == OrderStatus.delivered ? DateTime.utc(2026, 10, 3, 12, 10) : null,
        paymentStatus: status == OrderStatus.delivered ? PaymentStatus.paid : PaymentStatus.unpaid,
        paidPaise: status == OrderStatus.delivered ? 18000 : 0,
      );

  Future<Widget> orderDetail(OrderStatus status) async {
    final o = order(status);
    return themedRouter(
      at(Routes.order(o.id), OrderDetailScreen(orderId: o.id, initial: o)),
      overrides: [orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders[o.id] = o), ...await basketOverrides()],
      textScale: scale,
      locale: telugu,
    );
  }

  final screens = <String, Future<Widget> Function()>{
    'Home': () async => themed(
          const HomeScreen(),
          overrides: [
            ...await basketOverrides(promotions: [testPromo('WELCOME20', '20% off your first order', minOrderPaise: 29900, maxDiscountPaise: 10000, limit: 1)]),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()..inbox.add(testNotification('n1'))),
            orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..listed.add(order(OrderStatus.processing))),
          ],
          textScale: scale,
          locale: telugu,
        ),
    'Basket': () async => themed(
          const BasketScreen(),
          overrides: await basketOverrides(saved: {'basket.v1': '{"lines":{"shirt":10,"trousers":4,"saree":1},"promoCode":null}'}),
          textScale: scale,
          locale: telugu,
        ),
    'Schedule': () async => themed(
          const ScheduleScreen(),
          overrides: [scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()), startup, ...await basketOverrides(saved: {'basket.v1': '{"lines":{"shirt":2},"promoCode":null}'})],
          textScale: scale,
          locale: telugu,
        ),
    'Checkout': () async {
      final router = testRouter({'/': () => const SizedBox(), Routes.checkout: () => const CheckoutScreen()}, initial: '/');
      unawaited(router.push(Routes.checkout));
      return themedRouter(
        router,
        overrides: [
          ...await basketOverrides(saved: {'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}'}),
          scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
          addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
        ],
        textScale: scale,
        locale: telugu,
      );
    },
    'Order detail (booked)': () => orderDetail(OrderStatus.pending),
    'Order detail (being cleaned)': () => orderDetail(OrderStatus.processing),
    'Order detail (delivered)': () => orderDetail(OrderStatus.delivered),
    'Account': () async => themedRouter(
          testRouter({Routes.account: () => const AccountScreen()}, initial: Routes.account),
          overrides: [
            sessionProvider.overrideWith(SignedInSession.new),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()..inbox.add(testNotification('n1'))),
            startup,
          ],
          textScale: scale,
          locale: telugu,
        ),
  };

  final teluguLetters = RegExp('[ఀ-౿]');

  for (final MapEntry(key: name, value: build) in screens.entries) {
    testWidgets('$name in Telugu at 1.3× text: fits, and reads in Telugu', (tester) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final problems = <String>[];
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        final lines = details.toString().split('\n');
        final what = lines.firstWhere((l) => l.contains('overflowed'), orElse: () => lines.first);
        final where = lines.firstWhere((l) => l.contains('/lib/'), orElse: () => '');
        problems.add('$what ${where.trim()}');
      };
      try {
        await tester.pumpWidget(await build());
        await tester.pump(quoteDebounce + const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
      } finally {
        FlutterError.onError = original;
      }
      expect(problems.toSet().toList(), isEmpty);

      final words = [
        for (final t in tester.widgetList<Text>(find.byType(Text))) ?(t.data ?? t.textSpan?.toPlainText()),
      ];
      expect(words.where(teluguLetters.hasMatch), isNotEmpty, reason: 'no Telugu on screen: $words');
    });
  }
}
