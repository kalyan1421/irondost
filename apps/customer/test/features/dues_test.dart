import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/orders/dues.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/orders/orders_screen.dart';
import 'package:irondost_customer/features/payment/payment_receipt_screen.dart';
import 'package:irondost_customer/core/order_text.dart';
import 'package:irondost_customer/l10n/app_localizations.dart';

import '../helpers.dart';

/// Pay after delivery: the dues banner on Home, Orders and the order, and the receipt for money taken after delivery.
void main() {
  final due = testDue(orderId: 'o-1', number: 'ID001046', duePaise: 24800);

  OrderDto owed({String id = 'o-1'}) => testOrder(
        id: id,
        status: OrderStatus.delivered,
        method: PaymentMethod.cod,
        deliveredAt: DateTime.utc(2026, 10, 2, 12),
        dueState: DueState.dueAfterDelivery,
      );

  Future<(GoRouter, FakeDuesRepository)> pumpHome(WidgetTester tester, {FakeDuesRepository? dues, Locale locale = english, double textScale = 1}) async {
    tester.view
      ..physicalSize = const Size(390 * 2, 1800 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final fake = dues ?? FakeDuesRepository([due]);
    final router = testRouter({
      Routes.home: () => const HomeScreen(),
      Routes.orderPay: () => const Text('PAY PAGE'),
    }, initial: Routes.home);
    await tester.pumpWidget(
      themedRouter(
        router,
        locale: locale,
        textScale: textScale,
        overrides: [
          ...await basketOverrides(),
          addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
          duesRepositoryProvider.overrideWithValue(fake),
        ],
      ),
    );
    await tester.pumpAndSettle();
    return (router, fake);
  }

  Finder banner() => find.byKey(const Key('dues-banner'));

  group('Home', () {
    testWidgets('shows what is due for the order, and Pay now opens the payment of that order', (tester) async {
      final (router, _) = await pumpHome(tester);
      expect(banner(), findsOneWidget);
      expect(find.text('₹248 is due for order ID001046'), findsOneWidget);
      await tester.tap(find.descendant(of: banner(), matching: find.text('Pay now')));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/order/o-1/pay?due=1');
      expect(find.text('PAY PAGE'), findsOneWidget);
    });

    testWidgets('says the total and opens the oldest order when more than one is unpaid', (tester) async {
      final (router, _) = await pumpHome(tester, dues: FakeDuesRepository([due, testDue(orderId: 'o-2', number: 'ID001050', duePaise: 10000)]));
      expect(find.text('₹348 is due across 2 orders'), findsOneWidget);
      await tester.tap(find.descendant(of: banner(), matching: find.text('Pay now')));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/order/o-1/pay?due=1');
    });

    testWidgets('is not there when nothing is due', (tester) async {
      await pumpHome(tester, dues: FakeDuesRepository());
      expect(banner(), findsNothing);
    });

    testWidgets('is not there when the dues call fails, and Home still works', (tester) async {
      await pumpHome(tester, dues: FakeDuesRepository([due])..failure = const ApiFailure(ApiFailureKind.server, statusCode: 500));
      expect(banner(), findsNothing);
      expect(find.text('Everything for your clothes'), findsOneWidget);
    });

    testWidgets('goes away once the dues are refreshed and are paid', (tester) async {
      final (_, dues) = await pumpHome(tester);
      expect(banner(), findsOneWidget);
      dues.items = [];
      final container = ProviderScope.containerOf(tester.element(find.byType(HomeScreen)));
      refreshDuesIn(container);
      await tester.pumpAndSettle();
      expect(banner(), findsNothing);
    });

    testWidgets('Telugu at 200% text: the banner fits', (tester) async {
      await pumpHome(tester, locale: telugu, textScale: 2);
      expect(banner(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Orders tab', () {
    Future<GoRouter> pumpOrders(WidgetTester tester, {FakeDuesRepository? dues, Locale locale = english, double textScale = 1}) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final router = testRouter({
        Routes.orders: () => const OrdersScreen(),
        Routes.orderPay: () => const Text('PAY PAGE'),
        Routes.orderDetail: () => const Text('DETAIL PAGE'),
      }, initial: Routes.orders);
      await tester.pumpWidget(
        themedRouter(
          router,
          locale: locale,
          textScale: textScale,
          overrides: [
            ...await basketOverrides(),
            orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..listed.add(owed())),
            duesRepositoryProvider.overrideWithValue(dues ?? FakeDuesRepository([due])),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('shows the banner at the top; Pay now opens the payment', (tester) async {
      final router = await pumpOrders(tester);
      expect(find.text('₹248 is due for order ID001046'), findsOneWidget);
      await tester.tap(find.descendant(of: banner(), matching: find.text('Pay now')));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/order/o-1/pay?due=1');
    });

    testWidgets('no banner when nothing is due', (tester) async {
      await pumpOrders(tester, dues: FakeDuesRepository());
      expect(banner(), findsNothing);
    });

    testWidgets('Telugu at 200% text: no overflow', (tester) async {
      await pumpOrders(tester, locale: telugu, textScale: 2);
      expect(banner(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Order detail', () {
    Future<GoRouter> pumpDetail(WidgetTester tester, OrderDto order, {Locale locale = english, double textScale = 1}) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 1400 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = FakeOrderRepository()..orders[order.id] = order;
      final router = testRouter({
        Routes.orders: () => const Text('ORDERS PAGE'),
        Routes.orderDetail: () => OrderDetailScreen(orderId: order.id, initial: order),
        Routes.orderPay: () => const Text('PAY PAGE'),
        Routes.orderPaid: () => PaymentReceiptScreen(orderId: order.id),
      }, initial: Routes.order(order.id));
      await tester.pumpWidget(
        themedRouter(
          router,
          locale: locale,
          textScale: textScale,
          overrides: [...await basketOverrides(), orderRepositoryProvider.overrideWithValue(repo)],
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('an order due after delivery shows the banner and a Pay button that open the payment', (tester) async {
      final router = await pumpDetail(tester, owed());
      expect(banner(), findsOneWidget);
      expect(find.text('₹248 is due for order ID001046'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Pay ₹248'), findsOneWidget);
      await tester.tap(find.descendant(of: banner(), matching: find.text('Pay now')));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/order/o-1/pay?due=1');
    });

    testWidgets('a delivered order that is paid has no banner and offers its receipt', (tester) async {
      final paid = testOrder(
        status: OrderStatus.delivered,
        method: PaymentMethod.cod,
        paymentStatus: PaymentStatus.paid,
        paidPaise: 24800,
        deliveredAt: DateTime.utc(2026, 10, 2, 12),
        payments: [
          OrderPaymentDto(id: 'p1', provider: PaymentProvider.upiShop, amountPaise: 24800, reference: 'UTR123456', capturedAt: DateTime.utc(2026, 10, 3, 12)),
        ],
      );
      final router = await pumpDetail(tester, paid);
      expect(banner(), findsNothing);
      await tester.tap(find.text('Payment receipt'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.paid('o-1'));
      expect(find.text('₹248 · UPI'), findsOneWidget, reason: 'a payment taken at the shop shows as UPI');
      expect(find.text('Paid by UPI'), findsOneWidget);
    });

    testWidgets('Telugu at 200% text: no overflow', (tester) async {
      await pumpDetail(tester, owed(), locale: telugu, textScale: 2);
      expect(banner(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('wording', () {
    testWidgets('how a payment was made', (tester) async {
      await tester.pumpWidget(themed(const SizedBox()));
      final upi = testOrder(payments: [OrderPaymentDto(id: 'p', provider: PaymentProvider.upiShop, amountPaise: 100, reference: null, capturedAt: DateTime.utc(2026, 10, 3))]);
      final cashAndUpi = testOrder(payments: [
        OrderPaymentDto(id: 'p', provider: PaymentProvider.upiShop, amountPaise: 100, reference: null, capturedAt: DateTime.utc(2026, 10, 3)),
        OrderPaymentDto(id: 'q', provider: PaymentProvider.cash, amountPaise: 100, reference: null, capturedAt: DateTime.utc(2026, 10, 3)),
      ]);
      expect(paidHow(upi), 'Paid by UPI');
      expect(paidHow(cashAndUpi), 'Payment received');
    });

    test('Telugu has the new keys', () {
      final te = lookupAppLocalizations(telugu);
      expect(te.duesBannerPayNow, isNot(lookupAppLocalizations(english).duesBannerPayNow));
      expect(te.checkoutScreenCashOnDelivery, contains('UPI'));
    });
  });

  group('DuesBlock', () {
    test('reads the 409 details', () {
      final block = DuesBlock.fromFailure(const ApiFailure(ApiFailureKind.rejected,
          statusCode: 409, code: 'DUES_OUTSTANDING', details: {'orderId': 'o-3', 'orderNumber': 'ID001042', 'duePaise': 24800}));
      expect(block?.orderId, 'o-3');
      expect(block?.orderNumber, 'ID001042');
      expect(block?.duePaise, 24800);
    });

    test('ignores other errors and a 409 without details', () {
      expect(DuesBlock.fromFailure(const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'SLOT_FULL')), isNull);
      expect(DuesBlock.fromFailure(const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'DUES_OUTSTANDING')), isNull);
    });
  });
}
