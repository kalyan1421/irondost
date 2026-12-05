import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/core/text_wrap.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/widgets/item_photo.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/basket/basket_screen.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/orders/dues.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';

import '../helpers.dart';

/// Lets the quote's debounce timer fire (it schedules no frame, so pumpAndSettle alone would not), then settles.
Future<void> settle(WidgetTester tester) async {
  await tester.pump(quoteDebounce + const Duration(milliseconds: 10));
  await tester.pumpAndSettle();
}

void main() {
  const tenShirtsAndASaree = '{"lines":{"shirt":10,"trousers":4,"saree":1},"promoCode":null}';

  Future<(ProviderContainer, FakeQuoteRepository)> pump(
    WidgetTester tester, {
    Map<String, Object> saved = const {},
    FakeQuoteRepository? quotes,
    List<PromotionDto> promotions = const [],
    List<AddressDto>? addresses,
  }) async {
    // Tall enough that the whole basket is built; the screen scrolls on a real phone.
    tester.view
      ..physicalSize = const Size(390 * 2, 1600 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final fake = quotes ?? FakeQuoteRepository();
    await tester.pumpWidget(themed(const BasketScreen(), overrides: [
      ...await basketOverrides(saved: saved, quotes: fake, promotions: promotions),
      scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
      addressRepositoryProvider.overrideWithValue(FakeAddressRepository(addresses ?? [testAddress()])),
    ]));
    await settle(tester);
    return (ProviderScope.containerOf(tester.element(find.byType(Scaffold).first)), fake);
  }

  testWidgets('an empty basket says so and offers the catalogue', (tester) async {
    await pump(tester);
    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.text('Choose items'), findsOneWidget);
    expect(find.text('Continue to checkout'), findsNothing);
  });

  testWidgets('lists the saved items by service and shows the server bill', (tester) async {
    final (_, quotes) = await pump(tester, saved: {'basket.v1': tenShirtsAndASaree});

    expect(find.text('Ironing'), findsOneWidget);
    expect(find.text('15 items'), findsOneWidget);
    expect(find.text('Shirt / T-shirt'), findsOneWidget);
    expect(find.text('₹15 per piece'), findsNWidgets(2));
    expect(find.text('₹150'), findsOneWidget, reason: 'ten shirts');
    await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Items (15)'), findsOneWidget);
    expect(find.text('₹260'), findsNWidgets(3), reason: 'items, to pay, and the total in the footer');
    expect(find.text('Total'), findsOneWidget, reason: 'the footer keeps the amount in view even when the bill is scrolled away');
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('To pay'), findsOneWidget);
    expect(quotes.calls, hasLength(1));
    expect(quotes.calls.single.$2, isNull);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout')).onPressed, isNotNull);
  });

  group('booking step 1: address and times', () {
    Future<GoRouter> open(WidgetTester tester, {List<AddressDto>? addresses, FakeScheduleRepository? schedule, double textScale = 1, FakeDuesRepository? dues, FakeQuoteRepository? quotes, Locale locale = english}) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 3200 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final router = testRouter({
        Routes.basket: () => const BasketScreen(),
        Routes.checkout: () => const Text('CHECKOUT PAGE'),
        Routes.addresses: () => const Text('ADDRESSES PAGE'),
      }, initial: Routes.basket);
      await tester.pumpWidget(themedRouter(
        router,
        textScale: textScale,
        locale: locale,
        overrides: [
          ...await basketOverrides(saved: {'basket.v1': tenShirtsAndASaree}, quotes: quotes),
          duesRepositoryProvider.overrideWithValue(dues ?? FakeDuesRepository()),
          scheduleRepositoryProvider.overrideWithValue(schedule ?? FakeScheduleRepository()),
          addressRepositoryProvider.overrideWithValue(FakeAddressRepository(addresses ?? [testAddress()])),
        ],
      ));
      await settle(tester);
      return router;
    }

    FilledButton continueButton(WidgetTester tester) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout'));

    testWidgets('shows the address, the times and the bill on one screen, under "Step 1 of 2"', (tester) async {
      await open(tester);
      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(find.text('Pickup address'), findsOneWidget);
      expect(find.text('Pickup and delivery'), findsOneWidget);
      expect(find.text('When should we collect?'), findsOneWidget);
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('To pay'), findsOneWidget);
      expect(find.text('Change'), findsNWidgets(2), reason: 'the address and the delivery time');
    });

    testWidgets('Continue waits for a pickup time, then opens checkout', (tester) async {
      // Every window today is over: nothing is chosen until the customer takes one.
      final today = {for (final s in [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening]) (date: testToday, slot: s)};
      final router = await open(tester, schedule: FakeScheduleRepository(closed: today));
      await tester.tap(find.text('Today'));
      await settle(tester);
      expect(continueButton(tester).onPressed, isNull);
      expect(find.text('Choose a pickup time to continue'), findsOneWidget);

      await tester.tap(find.text('Pick Sun, 7 – 11 AM'));
      await settle(tester);
      expect(continueButton(tester).onPressed, isNotNull);
      expect(find.text('Choose a pickup time to continue'), findsNothing);

      await tester.tap(find.text('Continue to checkout'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.checkout);
    });

    testWidgets('unpaid dues disable Continue and say what to pay first, with Pay now', (tester) async {
      final router = await open(tester, dues: FakeDuesRepository([testDue(number: 'ID001042', duePaise: 24800)]));
      expect(continueButton(tester).onPressed, isNull);
      expect(find.text('Please pay ₹248 for order ID001042 before booking a new pickup'), findsOneWidget);
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/order/o-1/pay?due=1');
    });

    testWidgets('a failing dues call never blocks booking', (tester) async {
      await open(tester, dues: FakeDuesRepository()..failure = const ApiFailure(ApiFailureKind.server, statusCode: 500));
      expect(continueButton(tester).onPressed, isNotNull);
      expect(find.byKey(const Key('basket-dues-block')), findsNothing);
    });

    testWidgets('a quote refused with DUES_OUTSTANDING explains it in a dialog; Cancel keeps the basket, Pay now opens the payment', (tester) async {
      final quotes = FakeQuoteRepository()
        ..failure = const ApiFailure(ApiFailureKind.rejected,
            statusCode: 409, code: 'DUES_OUTSTANDING', details: {'orderId': 'o-9', 'orderNumber': 'ID001042', 'duePaise': 24800});
      final router = await open(tester, quotes: quotes);
      expect(find.text('Payment due'), findsOneWidget);
      expect(find.text('Please pay ₹248 for order ID001042 before booking a new pickup'), findsNWidgets(2), reason: 'dialog and basket');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Payment due'), findsNothing);
      expect(continueButton(tester).onPressed, isNull);

      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/order/o-9/pay?due=1');
    });

    testWidgets('Telugu at 200% text: the dues message fits', (tester) async {
      await open(tester, dues: FakeDuesRepository([testDue(number: 'ID001042', duePaise: 24800)]), textScale: 2, locale: telugu);
      expect(find.byKey(const Key('basket-dues-block')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap on the waiting button brings the times into view', (tester) async {
      final today = {for (final s in [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening]) (date: testToday, slot: s)};
      final router = await open(tester, schedule: FakeScheduleRepository(closed: today));
      await tester.tap(find.text('Today'));
      await settle(tester);
      // Now a short phone: the times are far below the items.
      tester.view
        ..physicalSize = const Size(390 * 2, 600 * 2)
        ..devicePixelRatio = 2;
      await tester.pumpAndSettle();
      await tester.drag(find.byKey(const Key('basket-list')), const Offset(0, 5000));
      await tester.pumpAndSettle();
      expect(find.text('Pickup and delivery'), findsNothing, reason: 'below the fold');

      await tester.tap(find.text('Continue to checkout'));
      await tester.pumpAndSettle();
      expect(find.text('Pickup and delivery'), findsOneWidget);
      expect(router.state.matchedLocation, Routes.basket, reason: 'nothing opened');
    });

    testWidgets('an address we do not serve says so and blocks Continue', (tester) async {
      await open(tester, addresses: [testAddress(serviceable: false, area: 'Gachibowli')]);
      expect(find.textContaining('Gachibowli'), findsWidgets);
      expect(continueButton(tester).onPressed, isNull);
    });

    testWidgets('without an address it offers to add one', (tester) async {
      final router = await open(tester, addresses: const []);
      expect(find.text('Add an address'), findsOneWidget);
      expect(continueButton(tester).onPressed, isNull);
      await tester.tap(find.text('Add an address'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.addresses);
    });

    testWidgets('reads at 200% text without overflowing', (tester) async {
      await open(tester, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });

  group('travel charge', () {
    FakeQuoteRepository rule() => FakeQuoteRepository()
      ..deliveryFeePaise = 3000
      ..freeTravelFromPaise = 20000;
    const fourShirts = {'basket.v1': '{"lines":{"shirt":4},"promoCode":null}'};

    testWidgets('a small basket shows the charge as its own line and one calm line on how to make it free', (tester) async {
      await pump(tester, saved: fourShirts, quotes: rule());
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('Travel charge'), findsOneWidget);
      expect(find.text('Pickup & delivery'), findsNothing);
      expect(find.text('₹30'), findsOneWidget);
      expect(find.text('Free'), findsNothing);
      expect(find.text('₹90'), findsNWidgets(2), reason: 'to pay, and the total in the footer: ₹60 of clothes and the ₹30 charge');
      expect(find.text(keepLastWordsTogether('Add ₹140 more of clothes and travel is free.')), findsOneWidget);
    });

    testWidgets('reaching the free amount drops the charge and the line, and falling under brings both back', (tester) async {
      await pump(tester, saved: {'basket.v1': '{"lines":{"shirt":13},"promoCode":null}'}, quotes: rule());
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text(keepLastWordsTogether('Add ₹5 more of clothes and travel is free.')), findsOneWidget);

      await tester.ensureVisible(find.bySemanticsLabel('Add one Shirt / T-shirt'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Add one Shirt / T-shirt'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('Free'), findsOneWidget);
      expect(find.textContaining('and travel is free'), findsNothing);
      expect(find.bySemanticsLabel('Total ₹210'), findsOneWidget, reason: 'the footer total is the clothes alone: nothing added for travel');

      await tester.ensureVisible(find.bySemanticsLabel('Remove one Shirt / T-shirt'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Remove one Shirt / T-shirt'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text(keepLastWordsTogether('Add ₹5 more of clothes and travel is free.')), findsOneWidget);
    });

    testWidgets('with no free-from amount the charge always shows and there is nothing to add', (tester) async {
      await pump(tester, saved: fourShirts, quotes: FakeQuoteRepository()..deliveryFeePaise = 3000);
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('₹30'), findsOneWidget);
      expect(find.textContaining('and travel is free'), findsNothing);
    });
  });

  testWidgets('each line is one row: name, rate and total on the left, the stepper beside them', (tester) async {
    await pump(tester, saved: {'basket.v1': tenShirtsAndASaree});

    // Ten shirts at ₹15: the line total sits under the rate, lined up with the name.
    final name = tester.getRect(find.text('Shirt / T-shirt'));
    final price = tester.getRect(find.text('₹150'));
    expect(price.left, closeTo(name.left, 1));
    expect(price.top, greaterThan(name.bottom));

    // The stepper shares the row (to the right, level with the text), not a line of its own underneath.
    final add = tester.getRect(find.bySemanticsLabel('Add one Shirt / T-shirt'));
    expect(add.left, greaterThan(price.right));
    expect(add.top, lessThan(price.bottom));
    expect(add.bottom, greaterThan(name.top));
  });

  testWidgets('a burst of taps is priced once, after the pause', (tester) async {
    final (container, quotes) = await pump(tester, saved: {'basket.v1': tenShirtsAndASaree});
    quotes.calls.clear();

    await tester.ensureVisible(find.bySemanticsLabel('Add one Saree'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Add one Saree'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.bySemanticsLabel('Add one Saree'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Add one Saree'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.bySemanticsLabel('Add one Saree'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Add one Saree'));
    expect(quotes.calls, isEmpty, reason: 'still inside the debounce');
    await settle(tester);

    expect(quotes.calls, hasLength(1));
    expect(container.read(basketProvider).quantityOf('saree'), 4);
    await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('₹410'), findsNWidgets(3), reason: 'items, to pay, and the footer total');
  });

  testWidgets('the Continue to checkout button waits for the new price', (tester) async {
    await pump(tester, saved: {'basket.v1': tenShirtsAndASaree});
    await tester.ensureVisible(find.bySemanticsLabel('Add one Saree'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Add one Saree'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout')).onPressed, isNull);
    await settle(tester);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout')).onPressed, isNotNull);
  });

  testWidgets('taking out the last piece removes the row, and Undo puts it back', (tester) async {
    final (container, _) = await pump(tester, saved: {'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}'});

    await tester.tap(find.bySemanticsLabel('Remove one Saree'));
    await settle(tester);
    expect(find.text('Saree'), findsNothing);
    expect(find.text('Removed Saree'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(container.read(basketProvider).quantityOf('saree'), 1);
    expect(find.text('Saree'), findsOneWidget);
  });

  testWidgets('removing everything shows the empty basket', (tester) async {
    await pump(tester, saved: {'basket.v1': '{"lines":{"saree":1},"promoCode":null}'});
    await tester.tap(find.bySemanticsLabel('Remove one Saree'));
    await settle(tester);
    expect(find.text('Your basket is empty'), findsOneWidget);
  });

  testWidgets('below the minimum order it asks for the difference instead of offering pickup', (tester) async {
    final quotes = FakeQuoteRepository()..minOrderPaise = 19900;
    await pump(tester, saved: {'basket.v1': '{"lines":{"shirt":6,"saree":1},"promoCode":null}'}, quotes: quotes);

    expect(find.textContaining('more to book. The minimum order is ₹199.'), findsOneWidget);
    expect(find.text('Add ₹59 more'), findsOneWidget);
    expect(find.text('Continue to checkout'), findsNothing);
  });

  testWidgets('when the total cannot be worked out it says so and Try again recovers', (tester) async {
    final quotes = FakeQuoteRepository()..failure = const ApiFailure(ApiFailureKind.offline);
    await pump(tester, saved: {'basket.v1': tenShirtsAndASaree}, quotes: quotes);

    await tester.scrollUntilVisible(find.text('Try again'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't work out the total"), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout')).onPressed, isNull);

    quotes.failure = null;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('To pay'), findsOneWidget);
    expect(find.textContaining("Couldn't work out"), findsNothing);
  });

  group('promo codes', () {
    testWidgets('a valid code is checked, applied, and shown in the bill', (tester) async {
      final (container, quotes) = await pump(tester, saved: {'basket.v1': tenShirtsAndASaree});

      await tester.scrollUntilVisible(find.text('Apply a promo code'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply a promo code'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'welcome20');
      await tester.tap(find.text('Apply').first);
      await settle(tester);

      expect(find.text('Apply a code'), findsNothing, reason: 'sheet closed');
      expect(container.read(basketProvider).promoCode, 'WELCOME20');
      expect(quotes.calls.last.$2, 'WELCOME20');
      expect(find.textContaining('applied. You save ₹52.'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('−₹52'), findsOneWidget);
      expect(find.text('₹208'), findsNWidgets(2), reason: 'to pay, and the footer total');
    });

    testWidgets('an unknown, expired or used code is explained under the field and not applied', (tester) async {
      final (container, _) = await pump(tester, saved: {'basket.v1': tenShirtsAndASaree});
      await tester.scrollUntilVisible(find.text('Apply a promo code'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply a promo code'));
      await settle(tester);

      for (final (code, message) in [
        ('NOPE', "We couldn't find that code. Check the spelling."),
        ('EXPIRED', 'This code has expired.'),
        ('USEDUP', "You've already used this code."),
        ('BIG', 'Add ₹240 more to use this code.'),
      ]) {
        await tester.enterText(find.byType(TextField), code);
        await tester.tap(find.text('Apply').first);
        await settle(tester);
        expect(find.text(message), findsOneWidget, reason: code);
      }
      expect(container.read(basketProvider).promoCode, isNull);
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text('Apply').first);
      await settle(tester);
      expect(find.text('Enter a code.'), findsOneWidget);
    });

    testWidgets('offers running now are listed; one below its minimum is disabled and says how much more', (tester) async {
      await pump(
        tester,
        saved: {'basket.v1': tenShirtsAndASaree},
        promotions: [testPromo('WELCOME20', '20% off your first order', minOrderPaise: 10000, maxDiscountPaise: 10000), testPromo('BIG', '10% off orders above ₹500', minOrderPaise: 50000)],
      );
      await tester.scrollUntilVisible(find.text('Apply a promo code'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply a promo code'));
      await settle(tester);

      expect(find.text('Available for you'), findsOneWidget);
      expect(find.text('Up to ₹100 · Min. order ₹100'), findsOneWidget);
      expect(find.text('Add ₹240 more to use this'), findsOneWidget);
      final applyButtons = find.widgetWithText(FilledButton, 'Apply');
      expect(tester.widget<FilledButton>(applyButtons.at(0)).onPressed, isNotNull);
      expect(tester.widget<FilledButton>(applyButtons.at(1)).onPressed, isNull);
    });

    testWidgets('a saved code that has since expired shows why, blocks pickup, and can be removed', (tester) async {
      final (container, _) = await pump(tester, saved: {'basket.v1': '{"lines":{"shirt":6,"saree":1},"promoCode":"EXPIRED"}'});

      expect(find.text('EXPIRED'), findsOneWidget);
      expect(find.text('This code has expired.'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout')).onPressed, isNull);

      await tester.tap(find.text('Change').first);
      await settle(tester);
      await tester.tap(find.text('Remove EXPIRED'));
      await settle(tester);
      expect(container.read(basketProvider).promoCode, isNull);
      expect(find.text('Apply a promo code'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue to checkout')).onPressed, isNotNull);
    });
  });

  testWidgets('a line shows the item photo from the price list, and the drawing when there is none', (tester) async {
    final shirt = testItem('shirt', 'Shirt / T-shirt', 1500);
    final photographed = CatalogItemDto(
      id: shirt.id,
      categoryId: shirt.categoryId,
      name: shirt.name,
      description: null,
      unit: shirt.unit,
      pricePaise: shirt.pricePaise,
      offerPricePaise: null,
      effectivePricePaise: shirt.effectivePricePaise,
      imageUrl: 'https://example.test/shirt.webp',
      sortOrder: 0,
      isActive: true,
    );
    final catalog = [
      testCategory('ironing', 'Ironing', [photographed, testItem('saree', 'Saree', 5000, sortOrder: 1)]),
    ];
    await tester.pumpWidget(
      themed(
        const BasketScreen(),
        overrides: await basketOverrides(
          saved: {'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}'},
          catalog: catalog,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final photos = tester.widgetList<ItemPhoto>(find.byType(ItemPhoto)).toList();
    expect(photos.map((p) => p.name), ['Shirt / T-shirt', 'Saree']);
    expect(photos.first.url, 'https://example.test/shirt.webp');
    expect(photos.last.url, isNull);
    // Let the photo's failed network load (tests have no network) finish before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
