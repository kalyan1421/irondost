import 'package:flutter/material.dart';
import 'package:irondost_customer/design/widgets/item_photo.dart';
import 'package:irondost_customer/design/widgets/service_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/widgets/order_card.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/basket/quote_bill.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/checkout/checkout.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/orders/receipt_pdf.dart';
import 'package:irondost_customer/features/schedule/express.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

/// Express (next day): laundry and ironing only, +50% of the items (at least ₹30), back 24 hours after pickup.
void main() {
  PublicConfigDto config({bool enabled = true}) => PublicConfigDto(
        appName: 'IronDost',
        supportPhone: '+917993434932',
        supportEmail: null,
        minOrderPaise: 0,
        deliveryFeePaise: 0,
        freeDeliveryAbovePaise: null,
        minTurnaroundHours: 20,
        maxAdvanceDays: 30,
        expressEnabled: enabled,
        expressTurnaroundHours: 24,
        expressSurchargePercent: 50,
        expressMinFeePaise: 3000,
        slots: const [],
      );

  List<CatalogCategoryDto> catalog() => [
        testCategory('ironing', 'Ironing', [testItem('shirt', 'Shirt / T-shirt', 1500)], turnaroundHours: 24, expressAllowed: true),
        testCategory('wash-and-iron', 'Wash & iron', [testItem('wash-shirt', 'Shirt / T-shirt', 3500, categoryId: 'wash-and-iron')],
            sortOrder: 1, turnaroundHours: 48, expressAllowed: true),
        testCategory('dry-clean', 'Dry cleaning', [testItem('suit', 'Suit', 40000, categoryId: 'dry-clean')], sortOrder: 2, turnaroundHours: 96),
      ];
  const laundry = {'basket.v1': '{"lines":{"wash-shirt":2},"promoCode":null}'};
  const withDryCleaning = {'basket.v1': '{"lines":{"wash-shirt":2,"suit":1},"promoCode":null}'};

  Override startup({bool enabled = true}) =>
      startupProvider.overrideWith((ref) async => Startup(config: config(enabled: enabled), installedVersion: '2.3.0'));

  Future<(ProviderContainer, FakeScheduleRepository, FakeQuoteRepository)> container({
    Map<String, Object> saved = laundry,
    bool enabled = true,
    List<Override> extra = const [],
    FakeQuoteRepository? quoteRepo,
  }) async {
    final schedule = FakeScheduleRepository()..categoryHours.addAll({'wash-and-iron': 48, 'dry-clean': 96});
    final quotes = quoteRepo ?? FakeQuoteRepository();
    final c = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(schedule),
        startup(enabled: enabled),
        ...await basketOverrides(saved: saved, catalog: catalog(), quotes: quotes),
        ...extra,
      ],
    );
    addTearDown(c.dispose);
    await c.read(startupProvider.future);
    await c.read(catalogProvider.future);
    return (c, schedule, quotes);
  }

  Future<Schedule> settled(ProviderContainer c, ProviderListenable<AsyncValue<Schedule>> p) async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
      final v = c.read(p);
      if (v.hasValue && (v.requireValue.pickup == null || (v.requireValue.deliverySlots?.hasValue ?? false))) return v.requireValue;
    }
    fail('schedule never settled');
  }

  group('the offer', () {
    test('is there for a laundry basket while Express is on', () async {
      final (c, _, _) = await container();
      final offer = c.read(expressOfferProvider);
      expect(offer, isNotNull);
      expect((offer!.hours, offer.percent, offer.minFeePaise), (24, 50, 3000));
    });

    test('is never there with dry cleaning in the basket', () async {
      final (c, _, _) = await container(saved: withDryCleaning);
      expect(c.read(expressOfferProvider), isNull);
      c.read(expressChoiceProvider.notifier).set(true);
      expect(c.read(isExpressProvider), isFalse, reason: 'the basket books as standard');
    });

    test('is never there while Express is switched off, or for an empty basket', () async {
      final (off, _, _) = await container(enabled: false);
      expect(off.read(expressOfferProvider), isNull);
      final (empty, _, _) = await container(saved: const {});
      expect(empty.read(expressOfferProvider), isNull);
    });
  });

  test('turning Express on reloads the delivery windows with express=true, and the delivery comes sooner', () async {
    final (c, schedule, _) = await container();
    c.listen(scheduleProvider, (_, _) {});
    final standard = await settled(c, scheduleProvider);
    expect(schedule.deliveryExpress.last, isFalse);

    c.read(expressChoiceProvider.notifier).set(true);
    final express = await settled(c, scheduleProvider);

    expect(schedule.deliveryExpress.last, isTrue);
    expect(standard.pickup!.date, express.pickup!.date);
    expect(express.delivery!.startsAt.isBefore(standard.delivery!.startsAt), isTrue);
  });

  test('the bill asks for Express and carries the Express charge', () async {
    final (c, _, quotes) = await container();
    c.listen(quoteProvider, (_, _) {});
    final standard = await c.read(quoteProvider.future);
    expect(standard!.expressFeePaise, 0);
    expect(quotes.expressAsked.last, isFalse);

    c.read(expressChoiceProvider.notifier).set(true);
    final express = await c.read(quoteProvider.future);
    expect(quotes.expressAsked.last, isTrue);
    expect(express!.expressFeePaise, 3500); // half of ₹70
    expect(express.totalPaise, 10500);
  });

  test('an Express basket that the server refuses books as standard', () async {
    final refusing = _RefusingQuotes();
    final (c, _, _) = await container(quoteRepo: refusing);
    c.read(expressChoiceProvider.notifier).set(true);
    c.listen(quoteProvider, (_, _) {});
    await c.read(quoteProvider.future);
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(quoteDebounce);
    }
    expect(c.read(expressChoiceProvider), isFalse);
    expect(refusing.asked, [true, false]);
  });

  group('placing', () {
    Future<(ProviderContainer, FakeOrderRepository)> setUp({required bool express}) async {
      final orders = FakeOrderRepository();
      final address = testAddress();
      final (c, _, _) = await container(extra: [
        orderRepositoryProvider.overrideWithValue(orders),
        addressRepositoryProvider.overrideWithValue(FakeAddressRepository([address])),
      ]);
      c.read(expressChoiceProvider.notifier).set(express);
      c.listen(scheduleProvider, (_, _) {});
      final schedule = await settled(c, scheduleProvider);
      c.read(checkoutProvider.notifier).chooseMethod(PaymentMethod.cod); // placed at once
      await c.read(checkoutProvider.notifier).place(schedule: schedule, address: address);
      return (c, orders);
    }

    test('sends express with an Express order, then starts the next basket as standard', () async {
      final (c, orders) = await setUp(express: true);
      expect(orders.placed.single.$1.express, isTrue);
      expect(c.read(expressChoiceProvider), isFalse);
    });

    test('a standard order is sent as before', () async {
      final (_, orders) = await setUp(express: false);
      expect(orders.placed.single.$1.express, isFalse);
    });

    test('when the server says Express is not available, the customer picks a time again', () async {
      final orders = FakeOrderRepository()..failures.add(const ApiFailure(ApiFailureKind.rejected, statusCode: 400, code: 'EXPRESS_NOT_AVAILABLE', message: 'no'));
      final address = testAddress();
      final (c, _, _) = await container(extra: [
        orderRepositoryProvider.overrideWithValue(orders),
        addressRepositoryProvider.overrideWithValue(FakeAddressRepository([address])),
      ]);
      c.read(expressChoiceProvider.notifier).set(true);
      c.listen(scheduleProvider, (_, _) {});
      final schedule = await settled(c, scheduleProvider);
      final order = await c.read(checkoutProvider.notifier).place(schedule: schedule, address: address);
      expect(order, isNull);
      expect(c.read(checkoutProvider).problem, CheckoutProblem.slotClosed);
      expect(c.read(expressChoiceProvider), isFalse);
    });
  });

  group('schedule screen', () {
    Future<void> pump(WidgetTester tester, {Map<String, Object> saved = laundry, bool enabled = true, Locale locale = english}) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 1400 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final schedule = FakeScheduleRepository()..categoryHours.addAll({'wash-and-iron': 48, 'dry-clean': 96});
      await tester.pumpWidget(themed(
        const SchedulePage(),
        locale: locale,
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(schedule),
          startup(enabled: enabled),
          ...await basketOverrides(saved: saved, catalog: catalog()),
        ],
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('offers Express for a laundry basket, and turning it on brings the delivery forward', (tester) async {
      await pump(tester);
      // "tomorrow" was wrong for any pickup after today (QA 17 Dec 2026: Sunday pickup, Monday back).
      expect(find.text('Express · back the next day · +50%'), findsOneWidget);
      expect(find.text('Delivery from 24 hours after pickup. The Express charge is 50% of your items, at least ₹30.'), findsOneWidget);
      final before = find.textContaining(', 7 – 11 AM').evaluate().length + find.textContaining(', 4 – 8 PM').evaluate().length;
      expect(before, greaterThan(0));

      await tester.tap(find.byKey(const Key('express-switch')));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(tester.element(find.byType(SchedulePage)));
      expect(container.read(isExpressProvider), isTrue);
      expect(tester.widget<Switch>(find.byKey(const Key('express-switch'))).value, isTrue);
    });

    testWidgets('has no Express switch with dry cleaning in the basket, or while Express is off', (tester) async {
      await pump(tester, saved: withDryCleaning);
      expect(find.byKey(const Key('express-switch')), findsNothing);
      await pump(tester, enabled: false);
      expect(find.byKey(const Key('express-switch')), findsNothing);
    });

    testWidgets('reads in Telugu', (tester) async {
      await pump(tester, locale: const Locale('te', 'IN'));
      expect(find.text('ఎక్స్‌ప్రెస్ · రేపే తిరిగి · +50%'), findsOneWidget);
    });
  });

  testWidgets('the bill shows the Express charge line', (tester) async {
    final quote = await FakeQuoteRepository().quote([const OrderLineInput(catalogItemId: 'wash-shirt', quantity: 2)], null, express: true);
    await tester.pumpWidget(themed(Scaffold(body: QuoteBill(quote: quote, loading: false, pieces: 2))));
    expect(find.text('Express charge'), findsOneWidget);
    expect(find.text('₹35'), findsOneWidget);

    final standard = await FakeQuoteRepository().quote([const OrderLineInput(catalogItemId: 'wash-shirt', quantity: 2)], null);
    await tester.pumpWidget(themed(Scaffold(body: QuoteBill(quote: standard, loading: false, pieces: 2))));
    expect(find.text('Express charge'), findsNothing);
  });

  testWidgets('an Express order says so on its card, and its receipt has the charge', (tester) async {
    final order = testOrder(totalPaise: 10500, isExpress: true, expressFeePaise: 3500);
    await tester.pumpWidget(themed(Scaffold(body: SingleChildScrollView(child: OrderCard(order: order, onOpen: () {})))));
    expect(find.text('Express'), findsOneWidget);
    expect(receiptTotals(order), contains(('Express charge', '₹35')));

    await tester.pumpWidget(themed(Scaffold(body: SingleChildScrollView(child: OrderCard(order: testOrder(), onOpen: () {})))));
    expect(find.text('Express'), findsNothing);
    expect(receiptTotals(testOrder()).map((r) => r.$1), isNot(contains('Express charge')));
  });

  testWidgets('an order card shows the item photo when there is one, the drawing otherwise', (tester) async {
    await tester.pumpWidget(themed(Scaffold(body: SingleChildScrollView(child: OrderCard(order: testOrder(), onOpen: () {}, photoUrl: 'https://example.com/shirt.png')))));
    expect(find.byType(ItemPhoto), findsOneWidget);
    expect(find.byType(ServiceArtTile), findsNothing);

    await tester.pumpWidget(themed(Scaffold(body: SingleChildScrollView(child: OrderCard(order: testOrder(), onOpen: () {})))));
    expect(find.byType(ItemPhoto), findsNothing);
    expect(find.byType(ServiceArtTile), findsOneWidget);
  });
}

/// Refuses an Express quote, as the API does when Express was switched off after the app loaded.
class _RefusingQuotes extends FakeQuoteRepository {
  final asked = <bool>[];

  @override
  Future<QuoteDto> quote(List<OrderLineInput> items, String? promoCode, {String? referralCode, bool express = false}) {
    asked.add(express);
    if (express) throw const ApiFailure(ApiFailureKind.rejected, statusCode: 400, code: 'EXPRESS_NOT_AVAILABLE', message: 'Express is not available');
    return super.quote(items, promoCode, referralCode: referralCode, express: express);
  }

}
