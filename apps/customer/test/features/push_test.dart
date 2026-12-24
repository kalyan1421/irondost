import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/links.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/push/device_registrar.dart';
import 'package:irondost_customer/features/push/notification_permission_screen.dart';
import 'package:irondost_customer/features/push/push_handler.dart';
import 'package:irondost_customer/features/push/push_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

class _FakePush implements PushSource {
  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();
  PushMessage? launch;
  PushPermission current = PushPermission.notDetermined;
  PushPermission answer = PushPermission.granted;
  int asked = 0;
  int launchedByCalls = 0;

  @override
  Stream<PushMessage> get foreground => _foreground.stream;

  @override
  Stream<PushMessage> get opened => _opened.stream;

  @override
  Future<PushMessage?> launchedBy() async {
    launchedByCalls++;
    return launch;
  }

  @override
  Future<PushPermission> permission() async => current;

  @override
  Future<PushPermission> request() async {
    asked++;
    return current = answer;
  }

  void arrive(PushMessage m) => _foreground.add(m);
  void tap(PushMessage m) => _opened.add(m);
}

class _FakeRegistrar implements DeviceRegistrar {
  int registerCalls = 0;

  @override
  Future<void> register() async => registerCalls++;

  @override
  Future<void> unregister() async {}

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  const onTheWay = PushMessage(title: 'Partner on the way', body: 'Ravi is coming.', data: {'type': 'order_status', 'orderId': '6f1c2a40-0000-4000-8000-000000000001', 'status': 'PICKUP_ASSIGNED'});

  test('a notification opens its order, the offers, or else the inbox', () {
    expect(routeForPush(onTheWay), Routes.order('6f1c2a40-0000-4000-8000-000000000001'));
    expect(routeForPush(const PushMessage(data: {'type': 'promo'})), Routes.offers);
    expect(routeForPush(const PushMessage(data: {'type': 'order_offer_x'})), Routes.offers);
    expect(routeForPush(const PushMessage()), Routes.notifications);
    expect(routeForPush(const PushMessage(data: {'orderId': ''})), Routes.notifications);
    // Ids that do not look like the API's are ignored rather than put into a path.
    expect(routeForPush(const PushMessage(data: {'orderId': '../account'})), Routes.notifications);
    expect(routeForPush(const PushMessage(data: {'issueId': 'x?y=1', 'orderId': 'ID001046'})), Routes.order('ID001046'));
  });

  test('a campaign opens its link: a screen in the app, or a web page', () {
    PushMessage campaign(String link) => PushMessage(data: {'type': 'campaign', 'campaignId': 'c1', 'link': link, 'imageUrl': 'https://cdn.example/diwali.webp'});
    expect(routeForPush(campaign('/offers')), Routes.offers);
    expect(routeForPush(campaign('/orders/6f1c2a40-0000-4000-8000-000000000009')), Routes.order('6f1c2a40-0000-4000-8000-000000000009'));
    expect(routeForPush(campaign('/catalogue')), Routes.book);
    expect(routeForPush(campaign('https://irondost.in/offers')), Routes.offers);
    expect(routeForPush(campaign('https://instagram.com/irondost')), 'https://instagram.com/irondost');
    // A link the app cannot open falls back to the inbox, like any other notification.
    expect(routeForPush(campaign('/somewhere-new')), Routes.notifications);
    expect(campaign('/offers').imageUrl, 'https://cdn.example/diwali.webp');
    expect(const PushMessage(data: {'imageUrl': 'http://insecure.example/a.png'}).imageUrl, isNull);
  });

  group('while the app is open', () {
    late _FakePush push;
    late FakeOrderRepository orders;
    late FakeNotificationRepository inbox;

    Future<ProviderContainer> open() async {
      push = _FakePush();
      orders = FakeOrderRepository();
      inbox = FakeNotificationRepository();
      final c = ProviderContainer(
        overrides: [
          ...await basketOverrides(),
          pushSourceProvider.overrideWithValue(push),
          orderRepositoryProvider.overrideWithValue(orders),
          notificationRepositoryProvider.overrideWithValue(inbox),
        ],
      );
      addTearDown(c.dispose);
      c
        ..listen(pushHandlerProvider, (_, _) {})
        ..listen(notificationsProvider, (_, _) {})
        ..listen(orderProvider('6f1c2a40-0000-4000-8000-000000000001'), (_, _) {});
      await c.read(notificationsProvider.future);
      await Future<void>.delayed(Duration.zero);
      return c;
    }

    test('a push that arrives refreshes the inbox and its order, and is offered as a banner', () async {
      final c = await open();
      final asked = inbox.listAsked.length;
      final gets = orders.getCount;

      push.arrive(onTheWay);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(inbox.listAsked.length, asked + 1);
      expect(orders.getCount, gets + 1);
      expect(c.read(inAppPushProvider)?.title, 'Partner on the way');
    });

    test('a tap while in the background asks to open where it points', () async {
      final c = await open();
      push.tap(onTheWay);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(pushTapProvider), Routes.order('6f1c2a40-0000-4000-8000-000000000001'));
      c.read(pushTapProvider.notifier).done();
      expect(c.read(pushTapProvider), isNull);
    });

    test('a tapped campaign keeps what its link carried, like the inbox does', () async {
      final c = await open();
      push.tap(const PushMessage(data: {'type': 'campaign', 'campaignId': 'c1', 'link': 'https://irondost.in/r/ravi50'}));
      await Future<void>.delayed(Duration.zero);
      expect(c.read(pushTapProvider), Routes.home);
      expect(c.read(referralCodeProvider), 'RAVI50');
    });

    test('a tapped in-app banner keeps what its link carried too', () async {
      final c = await open();
      final route = openedPushRoute(c.read(linkOpenerProvider), const PushMessage(data: {'type': 'campaign', 'link': '/r/meena7'}));
      expect(route, Routes.home);
      expect(c.read(referralCodeProvider), 'MEENA7');
    });

    test('starting the app by tapping a notification opens it too', () async {
      push = _FakePush()..launch = onTheWay;
      final c = ProviderContainer(overrides: [...await basketOverrides(), pushSourceProvider.overrideWithValue(push)]);
      addTearDown(c.dispose);
      c.listen(pushHandlerProvider, (_, _) {});
      expect(await c.read(launchPushProvider.future), onTheWay);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.read(pushTapProvider), Routes.order('6f1c2a40-0000-4000-8000-000000000001'));
      expect(push.launchedByCalls, 1);
    });
  });

  group('offering notifications', () {
    Future<(ProviderContainer, _FakePush, _FakeRegistrar)> open({PushPermission permission = PushPermission.notDetermined, Map<String, Object> saved = const {}}) async {
      SharedPreferences.setMockInitialValues(saved);
      final prefs = await SharedPreferences.getInstance();
      final push = _FakePush()..current = permission;
      final registrar = _FakeRegistrar();
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs), pushSourceProvider.overrideWithValue(push), deviceRegistrarProvider.overrideWithValue(registrar)],
      );
      addTearDown(c.dispose);
      return (c, push, registrar);
    }

    test('offered while the system prompt can still be shown, and only until the customer has answered', () async {
      var (c, _, _) = await open();
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isTrue);

      (c, _, _) = await open(permission: PushPermission.granted);
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isFalse);
      (c, _, _) = await open(permission: PushPermission.denied);
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isFalse);
      (c, _, _) = await open(saved: {'push.asked.v1': true});
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isFalse, reason: 'already said Not now');
    });

    test('turning on asks the system and registers this phone, once', () async {
      final (c, push, registrar) = await open();
      expect(await c.read(pushOfferProvider).turnOn(), PushPermission.granted);
      await Future<void>.delayed(Duration.zero);
      expect(push.asked, 1);
      expect(registrar.registerCalls, 1);
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isFalse);
    });

    test('a refusal registers nothing and is not asked again', () async {
      final (c, push, registrar) = await open();
      push.answer = PushPermission.denied;
      expect(await c.read(pushOfferProvider).turnOn(), PushPermission.denied);
      expect(registrar.registerCalls, 0);
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isFalse);
    });

    test('"Not now" after the address leaves one more chance after the first booking; "Not now" there is final', () async {
      final (c, _, _) = await open();
      final offer = c.read(pushOfferProvider);
      expect(await offer.shouldOffer(PushMoment.address), isTrue);
      await offer.markOffered(PushMoment.address);
      expect(await offer.shouldOffer(PushMoment.address), isFalse);
      expect(await offer.shouldOffer(PushMoment.booking), isTrue);
      await offer.markOffered(PushMoment.booking);
      expect(await offer.shouldOffer(PushMoment.booking), isFalse);
    });

    test('answering after a booking also settles the address moment, so nobody is asked twice in a row', () async {
      final (c, _, _) = await open();
      await c.read(pushOfferProvider).markOffered(PushMoment.booking);
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.address), isFalse);
    });

    test('a phone without push is simply not offered it', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs), pushSourceProvider.overrideWithValue(_Broken())]);
      addTearDown(c.dispose);
      expect(await c.read(pushOfferProvider).shouldOffer(PushMoment.booking), isFalse);
    });
  });

  group('the permission screen', () {
    Future<(GoRouter, _FakePush, _FakeRegistrar, SharedPreferences)> pump(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final push = _FakePush();
      final registrar = _FakeRegistrar();
      final router = testRouter(
        {
          '/after': () => Scaffold(body: Center(child: Builder(builder: (context) => TextButton(onPressed: () => context.push(Routes.notificationPermission), child: const Text('OPEN')))), ),
          Routes.notificationPermission: () => const NotificationPermissionScreen(),
        },
        initial: '/after',
      );
      await tester.pumpWidget(themedRouter(router, overrides: [sharedPreferencesProvider.overrideWithValue(prefs), pushSourceProvider.overrideWithValue(push), deviceRegistrarProvider.overrideWithValue(registrar)]));
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();
      return (router, push, registrar, prefs);
    }

    testWidgets('explains why, and Turn on asks the system then leaves', (tester) async {
      final (router, push, registrar, _) = await pump(tester);
      expect(find.text("Know when we're at your door"), findsOneWidget);
      expect(find.textContaining('Notifications may also include available offers'), findsOneWidget);

      await tester.tap(find.text('Turn on notifications'));
      await tester.pumpAndSettle();
      expect(push.asked, 1);
      expect(registrar.registerCalls, 1);
      expect(router.state.matchedLocation, '/after');
    });

    testWidgets('Not now leaves without asking the system, and is remembered', (tester) async {
      final (router, push, registrar, prefs) = await pump(tester);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(push.asked, 0);
      expect(registrar.registerCalls, 0);
      expect(prefs.getBool('push.asked.v1'), isTrue);
      expect(router.state.matchedLocation, '/after');
    });
  });
}

class _Broken implements PushSource {
  @override
  Stream<PushMessage> get foreground => const Stream.empty();

  @override
  Stream<PushMessage> get opened => const Stream.empty();

  @override
  Future<PushMessage?> launchedBy() async => null;

  @override
  Future<PushPermission> permission() => throw StateError('no push here');

  @override
  Future<PushPermission> request() => throw StateError('no push here');
}
