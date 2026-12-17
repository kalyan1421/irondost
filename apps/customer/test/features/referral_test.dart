import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/links.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/basket/basket_screen.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/checkout/checkout.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/referral/invite_screen.dart';
import 'package:irondost_customer/features/referral/referral.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';

import '../helpers.dart';

/// Ten shirts, four trousers and a saree: ₹260, over the ₹200 a friend's code needs.
const _bigBasket = '{"lines":{"shirt":10,"trousers":4,"saree":1},"promoCode":null}';
const _smallBasket = '{"lines":{"shirt":2},"promoCode":null}';

class _Referrals implements ReferralRepository {
  _Referrals({this.fails = false});
  bool fails;
  int calls = 0;

  @override
  Future<MyReferralDto> mine() async {
    calls++;
    if (fails) throw const ApiFailure(ApiFailureKind.offline);
    return MyReferralDto(
      code: 'PRIYA7K2Q',
      shareUrl: 'https://irondost.in/r/PRIYA7K2Q',
      shareText: 'Get ₹50 off your first IronDost order: https://irondost.in/r/PRIYA7K2Q',
      friendDiscountPaise: 5000,
      friendMinOrderPaise: 20000,
      rewardPaise: 5000,
      joined: 2,
      rewarded: 1,
      rewards: [
        ReferralRewardDto(code: 'THANKS-AB12', discountPaise: 5000, validTo: DateTime.now().add(const Duration(days: 30)), usedAt: null),
      ],
    );
  }
}

class _NoLinks implements LinkSource {
  @override
  Future<Uri?> initial() async => null;

  @override
  Stream<Uri> get stream => const Stream.empty();
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump(quoteDebounce + const Duration(milliseconds: 10));
  await tester.pumpAndSettle();
}

void main() {
  group('checkout', () {
    late FakeOrderRepository orders;
    late FakeQuoteRepository quotes;
    late ProviderContainer container;
    late Schedule schedule;
    final address = testAddress();

    Future<void> setUp({String? referral}) async {
      orders = FakeOrderRepository();
      quotes = FakeQuoteRepository();
      container = ProviderContainer(
        overrides: [
          ...await basketOverrides(saved: {'basket.v1': _bigBasket, 'referral.code.v1': ?referral}, quotes: quotes),
          scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
          orderRepositoryProvider.overrideWithValue(orders),
          addressRepositoryProvider.overrideWithValue(FakeAddressRepository([address])),
        ],
      );
      addTearDown(container.dispose);
      await container.read(catalogProvider.future);
      container.read(basketProvider);
      final sub = container.listen(scheduleProvider, (_, _) {});
      addTearDown(sub.close);
      for (var i = 0; i < 10 && !(container.read(scheduleProvider).value?.isComplete ?? false); i++) {
        await Future<void>.delayed(Duration.zero);
      }
      schedule = container.read(scheduleProvider).requireValue;
    }

    test('the quote carries the friend\'s code', () async {
      await setUp(referral: 'FRIEND1');
      final sub = container.listen(quoteProvider, (_, _) {});
      addTearDown(sub.close);
      final quote = await container.read(quoteProvider.future);
      expect(quotes.referralCodes.last, 'FRIEND1');
      expect(quote!.referralApplied, isTrue);
      expect(quote.discountPaise, 5000);
    });

    test('the order carries the code, and a placed order forgets it', () async {
      await setUp(referral: 'FRIEND1');
      container.read(checkoutProvider.notifier).chooseMethod(PaymentMethod.cod); // placed at once

      final order = await container.read(checkoutProvider.notifier).place(schedule: schedule, address: address);

      expect(order, isNotNull);
      expect(orders.placed.single.$1.referralCode, 'FRIEND1');
      expect(container.read(referralCodeProvider), isNull);
      expect(container.read(sharedPreferencesProvider).getString('referral.code.v1'), isNull);
    });

    test('an order that was not placed keeps the code for the next try', () async {
      await setUp(referral: 'FRIEND1');
      orders.failures.add(const ApiFailure(ApiFailureKind.offline));

      final order = await container.read(checkoutProvider.notifier).place(schedule: schedule, address: address);

      expect(order, isNull);
      expect(container.read(referralCodeProvider), 'FRIEND1');
    });

    test('without a code the order sends none', () async {
      await setUp();
      await container.read(checkoutProvider.notifier).place(schedule: schedule, address: address);
      expect(orders.placed.single.$1.referralCode, isNull);
    });
  });

  group('basket bill', () {
    Future<void> pump(WidgetTester tester, {required String basket, required String referral}) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 1600 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        themed(const BasketScreen(), overrides: await basketOverrides(saved: {'basket.v1': basket, 'referral.code.v1': referral})),
      );
      await settle(tester);
      await tester.scrollUntilVisible(find.text('To pay'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
    }

    testWidgets("shows the friend's code taking ₹50 off", (tester) async {
      await pump(tester, basket: _bigBasket, referral: 'FRIEND1');
      expect(find.text("Friend's code applied"), findsOneWidget);
      expect(find.text('−₹50'), findsOneWidget);
    });

    testWidgets('says why a code did not apply', (tester) async {
      await pump(tester, basket: _bigBasket, referral: 'MINE');
      expect(find.text("Friend's code applied"), findsNothing);
      expect(find.text("That's your own invite code. Share it with friends instead."), findsOneWidget);
    });

    testWidgets('a code that can never apply is said once, then forgotten', (tester) async {
      await pump(tester, basket: _bigBasket, referral: 'LATE');
      expect(find.text("A friend's code works on your first order only."), findsOneWidget);
      final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      expect(c.read(referralCodeProvider), isNull);
      expect(c.read(sharedPreferencesProvider).getString('referral.code.v1'), isNull);

      // After an order (or sign-out) the reason goes too: the next basket says nothing about it.
      c.read(referralCodeProvider.notifier).clear();
      await tester.pumpAndSettle();
      expect(find.text("A friend's code works on your first order only."), findsNothing);
    });

    testWidgets('says nothing about the code when a promo code is typed', (tester) async {
      await pump(tester, basket: _smallBasket.replaceFirst('"promoCode":null', '"promoCode":"NOPE"'), referral: 'FRIEND1');
      expect(find.textContaining("friend's code"), findsNothing);
    });

    testWidgets('says what a code needs while the basket is under ₹200', (tester) async {
      await pump(tester, basket: _smallBasket, referral: 'FRIEND1');
      expect(find.text("Your friend's code takes ₹50 off when your first order is ₹200 or more."), findsOneWidget);
    });
  });

  test('every referral error has words', () {
    for (final e in QuoteDtoReferralError.values) {
      expect(referralErrorText(e), isNotEmpty);
    }
    expect(referralErrorText(null), isNull);
  });

  group('invite screen', () {
    Future<List<String>> pump(WidgetTester tester, _Referrals repo) async {
      final shared = <String>[];
      await tester.pumpWidget(themed(
        const InviteScreen(),
        overrides: [
          ...await basketOverrides(),
          referralRepositoryProvider.overrideWithValue(repo),
          referralSharerProvider.overrideWithValue((text) async => shared.add(text)),
        ],
      ));
      await tester.pumpAndSettle();
      return shared;
    }

    testWidgets('shows the code and the ₹50/₹50 deal, and shares the link', (tester) async {
      final shared = await pump(tester, _Referrals());

      expect(find.text('Give ₹50, get ₹50'), findsOneWidget);
      expect(find.textContaining('first order of ₹200 or more'), findsOneWidget);
      expect(find.text('PRIYA7K2Q'), findsOneWidget);
      expect(find.text('2 friends used your code · 1 reward earned'), findsOneWidget);
      expect(find.text('THANKS-AB12'), findsOneWidget);

      await tester.tap(find.text('Share invite'));
      await tester.pump();
      expect(shared, ['Get ₹50 off your first IronDost order: https://irondost.in/r/PRIYA7K2Q']);
    });

    testWidgets('the headline sets each amount in tabular figures, not the display face', (tester) async {
      await pump(tester, _Referrals());
      final headline = tester.widget<Text>(find.text('Give ₹50, get ₹50'));
      final amounts = <TextSpan>[];
      headline.textSpan!.visitChildren((span) {
        if (span is TextSpan && span.text == '₹50') amounts.add(span);
        return true;
      });
      expect(amounts, hasLength(2));
      for (final a in amounts) {
        expect(a.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
      }
    });

    testWidgets('the code chip is the one way to copy the code', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pump(tester, _Referrals());

      expect(find.text('Copy code'), findsNothing, reason: 'no second copy control under Share');
      await tester.tap(find.text('PRIYA7K2Q'));
      await tester.pump();
      expect(copied, 'PRIYA7K2Q');
      expect(find.text('Code PRIYA7K2Q copied'), findsOneWidget);
    });

    testWidgets('a failed load can be retried', (tester) async {
      final repo = _Referrals(fails: true);
      await pump(tester, repo);
      expect(find.text("Couldn't load your invite"), findsOneWidget);

      repo.fails = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('PRIYA7K2Q'), findsOneWidget);
    });
  });

  test('signing out forgets the friend\'s code', () async {
    final c = ProviderContainer(overrides: [
      ...await basketOverrides(saved: {'referral.code.v1': 'FRIEND1'}),
      linkSourceProvider.overrideWithValue(_NoLinks()),
    ]);
    addTearDown(c.dispose);
    c.listen(deepLinkListenerProvider, (_, _) {});
    await c.read(sessionProvider.future);
    expect(c.read(referralCodeProvider), 'FRIEND1');

    c.read(sessionProvider.notifier).state = const AsyncData(SignedOut());
    await Future<void>.delayed(Duration.zero);
    expect(c.read(referralCodeProvider), isNull);
    expect(c.read(sharedPreferencesProvider).getString('referral.code.v1'), isNull);
  });

  group('links', () {
    test('account pages open from links', () {
      expect(resolveLink('/account/notifications'), const AppLink(Routes.notificationSettings));
      expect(resolveLink('https://irondost.in/invite'), const AppLink(Routes.invite));
      expect(resolveLink('/account/invite'), const AppLink(Routes.invite));
      expect(resolveLink('/account'), const AppLink(Routes.account));
    });

    test('report-problem prefill goes in the query', () {
      expect(Routes.report('o-1'), '/order/o-1/report');
      final uri = Uri.parse(Routes.report('o-1', category: 'QUALITY', text: 'Rated 2★: still creased & damp'));
      expect(uri.path, '/order/o-1/report');
      expect(uri.queryParameters, {'category': 'QUALITY', 'text': 'Rated 2★: still creased & damp'});
    });
  });
}
