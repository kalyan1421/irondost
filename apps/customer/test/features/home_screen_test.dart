import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/home/banners.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/auth/welcome_screen.dart';
import 'package:irondost_customer/design/widgets/service_visual.dart';

import 'package:go_router/go_router.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/features/home/home_layout.dart';

import '../helpers.dart';

void main() {
  testWidgets(
    'service categories show distinct bundled 3D artwork without admin images',
    (tester) async {
      await tester.pumpWidget(
        themed(
          Column(
            children: [
              ServiceVisual(category: testCategory('ironing', 'Ironing', [])),
              ServiceVisual(
                category: testCategory('wash-and-iron', 'Wash & iron', []),
              ),
              ServiceVisual(
                category: testCategory('dry-cleaning', 'Dry cleaning', []),
              ),
              ServiceVisual(
                category: testCategory('wash-and-fold', 'Wash & Fold', []),
              ),
              ServiceVisual(
                category: testCategory('home-and-bulky', 'Home & Bulky', []),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final assets = tester
          .widgetList<Image>(find.byType(Image))
          .map(
            (image) => (image.image as ResizeImage).imageProvider as AssetImage,
          )
          .map((image) => image.assetName);
      expect(assets, [
        'assets/services/ironing-3d.png',
        'assets/services/wash-and-iron-3d.png',
        'assets/services/dry-cleaning-3d.png',
        'assets/services/wash-and-fold-3d.png',
        'assets/services/home-and-bulky-3d.png',
      ]);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('a running offer adds no blue code panel at the top of Home', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390 * 2, 1800 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final router = testRouter({
      Routes.home: () => const HomeScreen(),
    }, initial: Routes.home);
    await tester.pumpWidget(
      themedRouter(
        router,
        overrides: [
          ...await basketOverrides(
            promotions: [testPromo('SAVE10', 'Your ₹500+ order is 10% off', value: 10, minOrderPaise: 50000, maxDiscountPaise: 5000)],
          ),
          addressRepositoryProvider.overrideWithValue(
            FakeAddressRepository([testAddress()]),
          ),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Everything for your clothes'), findsOneWidget);
    expect(find.text('USE\nCODE'), findsNothing);
    expect(find.text('just for you'), findsNothing);
    expect(find.text('Your ₹500+ order is 10% off'), findsNothing);
  });

  testWidgets('Home lists the services before the offers carousel', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390 * 2, 1800 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final bytes = File('test/fixtures/admin-offer-banner.webp')
        .readAsBytesSync();
    final router = testRouter({
      Routes.home: () => const HomeScreen(),
    }, initial: Routes.home);
    await tester.pumpWidget(
      themedRouter(
        router,
        overrides: [
          ...await basketOverrides(
            banners: [
              const BannerDto(
                id: 'b1',
                imageUrl: 'https://images.example/b1.webp',
                title: 'Festival offer',
                linkUrl: null,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
          addressRepositoryProvider.overrideWithValue(
            FakeAddressRepository([testAddress()]),
          ),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
          bannerImageProvider.overrideWith((ref, url) => MemoryImage(bytes)),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Everything for your clothes'), findsOneWidget);
    expect(find.text('Offers'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Everything for your clothes')).dy,
      lessThan(tester.getTopLeft(find.text('Offers')).dy),
      reason: 'what we sell comes first; the campaign follows',
    );
  });
  testWidgets(
    'Dry Cleaning and Wash & Iron lead the Home service tiles, then Wash & Fold and Ironing',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 1800 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final catalog = [
        testCategory('wash-and-fold', 'Wash & Fold', [
          testItem(
            'wf-shirt',
            'Shirt / T-shirt / Kurta',
            2500,
            categoryId: 'wash-and-fold',
          ),
          testItem(
            'wf-pillow',
            'Pillow cover',
            1000,
            categoryId: 'wash-and-fold',
            sortOrder: 1,
          ),
        ], turnaroundHours: 48),
        testCategory(
          'dry-cleaning',
          'Dry Cleaning',
          [
            testItem(
              'dc-shirt',
              'Shirt / T-shirt',
              9000,
              categoryId: 'dry-cleaning',
            ),
          ],
          sortOrder: 1,
          turnaroundHours: 96,
        ),
        testCategory(
          'wash-and-iron',
          'Wash & Iron',
          [
            testItem(
              'wi-shirt',
              'Shirt / T-shirt',
              3500,
              categoryId: 'wash-and-iron',
            ),
          ],
          sortOrder: 2,
          turnaroundHours: 48,
        ),
        testCategory(
          'home-and-bulky',
          'Home & Bulky',
          [
            testItem(
              'blanket',
              'Blanket (single)',
              28000,
              categoryId: 'home-and-bulky',
            ),
          ],
          sortOrder: 3,
          turnaroundHours: 96,
        ),
        testCategory(
          'ironing',
          'Ironing',
          [testItem('shirt', 'Shirt / T-shirt', 2000, offerPaise: 1500)],
          sortOrder: 4,
          turnaroundHours: 24,
        ),
      ];
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(catalog: catalog),
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository([testAddress()]),
            ),
            orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      double top(String text) => tester.getTopLeft(find.text(text).first).dy;
      double left(String text) => tester.getTopLeft(find.text(text).first).dx;
      // Reads left to right, top to bottom: Dry Cleaning, Wash & Iron, Wash & Fold, Ironing.
      expect(
        top('Dry Cleaning'),
        moreOrLessEquals(top('Wash & Iron'), epsilon: 1),
      );
      expect(left('Dry Cleaning'), lessThan(left('Wash & Iron')));
      expect(top('Wash & Iron'), lessThan(top('Wash & Fold')));
      expect(top('Wash & Fold'), moreOrLessEquals(top('Ironing'), epsilon: 1));
      expect(left('Wash & Fold'), lessThan(left('Ironing')));
      final dryClean = find.bySemanticsLabel(RegExp('^Dry Cleaning'));
      final assets = tester.widgetList<Image>(find.byType(Image)).map((i) {
        final provider = i.image;
        return ((provider is ResizeImage ? provider.imageProvider : provider)
                as AssetImage)
            .assetName;
      });
      expect(
        assets,
        containsAll([
          'assets/services/saree-3d.png',
          'assets/services/dry-cleaning-3d.png',
        ]),
      );
      expect(dryClean, findsOneWidget);
      expect(
        find.text('From ₹10'),
        findsWidgets,
        reason: 'Wash & Fold shows its cheapest piece',
      );
      // One price format on every tile: "From" the service's cheapest piece.
      for (final price in ['From ₹90', 'From ₹35', 'From ₹15', 'From ₹280']) {
        expect(find.text(price), findsWidgets, reason: price);
      }
      expect(find.textContaining('Shirt ₹'), findsNothing);
      // Every eyebrow says what goes in, never a benefit.
      for (final what in [
        'Sarees, suits, sherwanis',
        'Shirts, trousers, kurtas',
        'Everyday clothes, towels',
        'Shirts, sarees, trousers',
      ]) {
        expect(find.text(what), findsWidgets, reason: what);
      }
      expect(find.textContaining('Back in'), findsNothing);
      expect(find.text('Back tomorrow'), findsNothing);
      expect(find.text('Blankets & curtains'), findsWidgets);
      expect(find.text('Carpets'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Popular prices shows one item per service, labelled with its service, and opens that service',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 2600 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final catalog = [
        testCategory('wash-and-fold', 'Wash & Fold', [
          testItem(
            'wf-shirt',
            'Shirt / T-shirt / Kurta',
            2500,
            categoryId: 'wash-and-fold',
          ),
          testItem(
            'wf-bedsheet',
            'Bedsheet (single)',
            4000,
            categoryId: 'wash-and-fold',
            sortOrder: 1,
          ),
        ]),
        testCategory('dry-cleaning', 'Dry Cleaning', [
          testItem(
            'dc-shirt',
            'Shirt / T-shirt',
            9000,
            categoryId: 'dry-cleaning',
          ),
          testItem(
            'dc-silk',
            'Saree, silk / pattu',
            25000,
            categoryId: 'dry-cleaning',
            sortOrder: 1,
          ),
        ], sortOrder: 1),
        testCategory('wash-and-iron', 'Wash & Iron', [
          testItem(
            'wi-shirt',
            'Shirt / T-shirt',
            3500,
            categoryId: 'wash-and-iron',
          ),
          testItem(
            'wi-bedsheet',
            'Bedsheet (single)',
            5500,
            categoryId: 'wash-and-iron',
            sortOrder: 1,
          ),
        ], sortOrder: 2),
        testCategory('home-and-bulky', 'Home & Bulky', [
          testItem(
            'blanket',
            'Blanket (single)',
            28000,
            categoryId: 'home-and-bulky',
          ),
        ], sortOrder: 3),
        testCategory('ironing', 'Ironing', [
          testItem('shirt', 'Shirt / T-shirt', 1500),
        ], sortOrder: 4),
      ];
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
        Routes.book: () => const Text('BOOK PAGE'),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(catalog: catalog),
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository([testAddress()]),
            ),
            orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final cards = find.bySemanticsLabel(RegExp(r'^.+, ₹[0-9,]+, .+$'));
      final labels = [
        for (final e in cards.evaluate())
          tester.getSemantics(find.byWidget(e.widget)).label,
      ];
      expect(labels, [
        // Dry cleaning leads (17 Dec 2026), then the admin's order.
        'Saree, silk / pattu, ₹250, Dry Cleaning',
        'Shirt / T-shirt / Kurta, ₹25, Wash & Fold',
        'Bedsheet (single), ₹55, Wash & Iron',
        'Blanket (single), ₹280, Home & Bulky',
      ]);
      expect(find.text('Laundry'), findsNothing);
      // The tile shows the short name, so no "T-" / "shirt" break; the full name stays in the label.
      expect(find.text('Shirt / T-shirt / Kurta'), findsNothing);
      expect(find.text('Saree, silk'), findsOneWidget);

      // QA 17 Dec 2026: prices sat on uneven lines (a two-line name pushed its price down) and were the faintest text
      // on the card, the same grey as the service name under them.
      Finder price(String amount) => find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText() == amount,
      );
      final tops = {
        for (final a in ['₹25', '₹250', '₹55', '₹280'])
          a: tester.getTopLeft(price(a)).dy,
      };
      expect(
        tester.getSize(find.text('Bedsheet (single)')).height,
        greaterThan(tester.getSize(find.text('Shirt')).height),
        reason: 'the test needs one name that wraps',
      );
      expect(
        tops.values.toSet(),
        hasLength(1),
        reason: 'every price on one line: $tops',
      );
      TextStyle styleOf(Finder f) =>
          (tester.widget<RichText>(f).text as TextSpan).style!;
      final priceStyle = styleOf(price('₹55'));
      final serviceStyle = styleOf(
        find.descendant(
          of: find.bySemanticsLabel('Bedsheet (single), ₹55, Wash & Iron'),
          matching: find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == 'Wash & Iron',
          ),
        ),
      );
      expect(
        priceStyle.fontWeight!.value,
        greaterThan(serviceStyle.fontWeight!.value),
        reason: 'the price outweighs the service name',
      );
      expect(
        priceStyle.color,
        isNot(serviceStyle.color),
        reason: 'the price is not the muted service grey',
      );

      await tester.ensureVisible(
        find.bySemanticsLabel('Saree, silk / pattu, ₹250, Dry Cleaning'),
      );
      await tester.tap(
        find.bySemanticsLabel('Saree, silk / pattu, ₹250, Dry Cleaning'),
      );
      await tester.pumpAndSettle();
      expect(
        router.state.uri.toString(),
        '${Routes.book}?service=dry-cleaning',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('the promise card opens How it works and starts a booking', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390 * 2, 2400 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final router = testRouter({
      Routes.home: () => const HomeScreen(),
      Routes.book: () => const Text('BOOK PAGE'),
    }, initial: Routes.home);
    await tester.pumpWidget(
      themedRouter(
        router,
        overrides: [
          ...await basketOverrides(),
          addressRepositoryProvider.overrideWithValue(
            FakeAddressRepository([testAddress()]),
          ),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#FreshAtYourDoor'), findsOneWidget);
    await tester.ensureVisible(find.text('How it works'));
    await tester.tap(find.text('How it works'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tapAt(const Offset(195, 20));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Book a pickup'));
    await tester.tap(find.text('Book a pickup'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.book);
    expect(tester.takeException(), isNull);
  });
  group('Book the same again', () {
    Future<(FakeOrderRepository, ProviderContainer)> open(
      WidgetTester tester,
      List<OrderDto> orders, {
      FakeScheduleRepository? schedule,
    }) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 1800 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final repo = FakeOrderRepository()..listed.addAll(orders);
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
        Routes.basket: () => const Text('BASKET PAGE'),
        Routes.checkout: () => const Text('CHECKOUT PAGE'),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(),
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository([testAddress()]),
            ),
            orderRepositoryProvider.overrideWithValue(repo),
            scheduleRepositoryProvider.overrideWithValue(
              schedule ?? FakeScheduleRepository(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return (
        repo,
        ProviderScope.containerOf(tester.element(find.byType(Scaffold).first)),
      );
    }

    testWidgets(
      'offers the last delivered order when nothing is in progress, and rebuilds the basket',
      (tester) async {
        final (repo, container) = await open(tester, [
          testOrder(id: 'x1', status: OrderStatus.cancelled),
          testOrder(id: 'd1', status: OrderStatus.delivered, pieces: 12),
          testOrder(id: 'd0', status: OrderStatus.delivered, pieces: 3),
        ]);

        expect(find.text('Book the same again'), findsOneWidget);
        expect(
          find.text('12 items · Shirt / T-shirt'),
          findsOneWidget,
          reason: 'the newest delivered order, skipping the cancelled one',
        );
        expect(repo.listAsked, contains((Scope.past, 1)));

        await tester.tap(find.widgetWithText(TextButton, 'Book'));
        await tester.pumpAndSettle();

        expect(
          find.text('CHECKOUT PAGE'),
          findsOneWidget,
          reason: 'lands on checkout, ready to place',
        );
        expect(container.read(basketProvider).quantityOf('shirt'), 12);
        expect(
          container.read(scheduleChoiceProvider).pickup,
          (date: testToday, slot: TimeSlot.evening),
          reason: 'the earliest open pickup (morning and noon today are over)',
        );
        expect(
          repo.placed,
          isEmpty,
          reason: 'nothing is placed for the customer',
        );

        // Back goes to the basket, which holds the times, with the window chosen.
        GoRouter.of(tester.element(find.text('CHECKOUT PAGE'))).pop();
        await tester.pumpAndSettle();
        expect(find.text('BASKET PAGE'), findsOneWidget);
      },
    );

    testWidgets(
      'with no pickup window to be had it opens the basket as before',
      (tester) async {
        final (_, container) = await open(
          tester,
          [testOrder(id: 'd1', status: OrderStatus.delivered, pieces: 12)],
          schedule: FakeScheduleRepository()
            ..pickupFailure = const ApiFailure(ApiFailureKind.offline),
        );
        await tester.tap(find.widgetWithText(TextButton, 'Book'));
        await tester.pumpAndSettle();
        expect(find.text('BASKET PAGE'), findsOneWidget);
        expect(container.read(scheduleChoiceProvider).pickup, isNull);
      },
    );

    testWidgets(
      'is not offered while an order is in progress, and past orders are not even loaded',
      (tester) async {
        final (repo, _) = await open(tester, [
          testOrder(id: 'a1'),
          testOrder(id: 'd1', status: OrderStatus.delivered),
        ]);

        expect(find.text('Book the same again'), findsNothing);
        expect(repo.listAsked, [(Scope.active, 1)]);
      },
    );

    testWidgets('clothes left in the basket come first', (tester) async {
      final (_, container) = await open(tester, [
        testOrder(id: 'd1', status: OrderStatus.delivered, pieces: 12),
      ]);
      container.read(basketProvider.notifier).add('shirt');
      await tester.pumpAndSettle();
      expect(find.text('Your basket is waiting'), findsOneWidget);
      expect(find.text('Book the same again'), findsNothing);
    });

    testWidgets('is not offered to someone with no delivered order yet', (
      tester,
    ) async {
      await open(tester, [testOrder(id: 'x1', status: OrderStatus.cancelled)]);
      expect(find.text('Book the same again'), findsNothing);
    });
  });
  testWidgets(
    'Home shows active orders from the existing provider and opens tracking',
    (tester) async {
      final repo = FakeOrderRepository()
        ..listed.addAll([
          testOrder(
            id: 'first',
            status: OrderStatus.processing,
            deliveryDate: '2099-10-06',
          ),
          testOrder(id: 'second'),
        ]);
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
        Routes.orderDetail: () => const Text('TRACKING'),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(),
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository([testAddress()]),
            ),
            orderRepositoryProvider.overrideWithValue(repo),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Being cleaned'), findsOneWidget);
      expect(find.text('View all 2 active orders'), findsOneWidget);
      expect(repo.listAsked, [(Scope.active, 1)]);
      await tester.ensureVisible(find.text('Track'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Track'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.order('first'));
      expect(find.text('TRACKING'), findsOneWidget);
    },
  );
  testWidgets(
    'an order under way is the first card, above search and the service tiles',
    (tester) async {
      final repo = FakeOrderRepository()
        ..listed.add(
          testOrder(
            id: 'first',
            status: OrderStatus.processing,
            deliveryDate: '2099-10-06',
          ),
        );
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(),
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository([testAddress()]),
            ),
            orderRepositoryProvider.overrideWithValue(repo),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.getTopLeft(find.text('Being cleaned')).dy;
      expect(
        card,
        lessThan(
          tester.getTopLeft(find.text('What needs freshening today?')).dy,
        ),
      );
      expect(
        card,
        lessThan(
          tester.getTopLeft(find.text('Everything for your clothes')).dy,
        ),
      );
      expect(
        find.text('Being cleaned'),
        findsOneWidget,
        reason: 'shown once, not again lower down',
      );
    },
  );
  group('spacing and header', () {
    Future<GoRouter> openHome(
      WidgetTester tester, {
      List<OrderDto> orders = const [],
    }) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 844 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
        Routes.orderDetail: () => const Text('ORDER PAGE'),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(),
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository([testAddress()]),
            ),
            orderRepositoryProvider.overrideWithValue(
              FakeOrderRepository()..listed.addAll(orders),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets(
      'with no promo banner there is no doubled gap between the search and the first section',
      (tester) async {
        // An order in progress hides the first-pickup card too, so nothing sits between the two.
        await openHome(
          tester,
          orders: [testOrder(status: OrderStatus.processing)],
        );
        final pill = tester.getBottomLeft(
          find.bySemanticsLabel('Search items and services'),
        );
        final title = tester.getTopLeft(
          find.text('Everything for your clothes'),
        );
        final gap = title.dy - pill.dy;
        expect(
          gap,
          lessThanOrEqualTo(homeSectionGap + IdSpace.s3),
          reason: 'one section gap, not a gap for a banner that is not there',
        );
        expect(gap, greaterThanOrEqualTo(IdSpace.s4));
      },
    );

    testWidgets('the header fills in once content scrolls under it', (
      tester,
    ) async {
      await openHome(tester);
      AppBar bar() => tester.widget<AppBar>(find.byType(AppBar));
      expect(bar().backgroundColor, Colors.transparent);
      await tester.drag(
        find.text('Everything for your clothes'),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(bar().backgroundColor, isNot(Colors.transparent));
      expect(bar().shape, isA<Border>());
    });

    testWidgets(
      'an order whose pickup window has passed shows a missed pickup, not Track',
      (tester) async {
        final router = await openHome(
          tester,
          orders: [
            testOrder(
              id: 'late',
              pickupDate: '2026-10-01',
              pickupLabel: '11:00–16:00',
            ),
          ],
        );
        expect(find.text('Missed pickup'), findsOneWidget);
        expect(find.text('Track'), findsNothing);
        expect(find.text('Pick a new time'), findsOneWidget);
        await tester.ensureVisible(find.text('Pick a new time'));
        await tester.tap(find.text('Pick a new time'));
        await tester.pumpAndSettle();
        expect(router.state.matchedLocation, Routes.order('late'));
      },
    );

    testWidgets('an order still due today keeps Track', (tester) async {
      await openHome(tester, orders: [testOrder(pickupDate: '2099-01-01')]);
      expect(find.text('Missed pickup'), findsNothing);
      expect(find.text('Track'), findsOneWidget);
    });
  });

  testWidgets('Welcome opens each policy independently before sign-in', (
    tester,
  ) async {
    final router = testRouter({
      Routes.welcome: () => const WelcomeScreen(),
      '/legal/terms': () => const Scaffold(body: Text('TERMS')),
      '/legal/privacy': () => const Scaffold(body: Text('PRIVACY')),
    }, initial: Routes.welcome);
    await tester.pumpWidget(themedRouter(router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terms of service'));
    await tester.pumpAndSettle();
    expect(find.text('TERMS'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('PRIVACY'), findsOneWidget);
  });
}
