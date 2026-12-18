import 'dart:async';

import 'package:dio/dio.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api/export.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/push/device_registrar.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/push/live_activities.dart';
import 'package:irondost_customer/features/push/live_progress.dart';
import 'package:irondost_customer/features/push/push_handler.dart';
import 'package:irondost_customer/features/push/push_source.dart';

import '../helpers.dart';

const _orderId = '6f1c2a40-0000-4000-8000-000000000001';

class _FakeDisplay implements OrderProgressDisplay {
  final shown = <OrderProgress>[];
  final kept = <Set<String>>[];
  final _taps = StreamController<String>.broadcast();
  String? launch;

  @override
  Future<void> show(OrderProgress p) async => shown.add(p);

  @override
  Future<void> clearExcept(Set<String> activeOrderIds) async => kept.add(activeOrderIds);

  @override
  Stream<String> get tapped => _taps.stream;

  @override
  Future<String?> launchedBy() async => launch;

  void tap(String orderId) => _taps.add(orderId);
}

class _FakeActivities implements LiveActivities {
  final synced = <List<OrderProgress>>[];

  @override
  Future<void> sync(List<OrderProgress> orders) async => synced.add(orders);

  final _tokens = StreamController<(String, String)>.broadcast();

  @override
  Stream<(String, String)> get tokens => _tokens.stream;

  void giveToken(String orderId, String token) => _tokens.add((orderId, token));
}

class _Registrar implements DeviceRegistrar {
  final _registered = StreamController<String>.broadcast();

  @override
  String? token;

  @override
  Stream<String> get registered => _registered.stream;

  void accept(String fcmToken) {
    token = fcmToken;
    _registered.add(fcmToken);
  }

  @override
  Future<void> unregister() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _QuietPush implements PushSource {
  final _foreground = StreamController<PushMessage>.broadcast();

  @override
  Stream<PushMessage> get foreground => _foreground.stream;

  @override
  Stream<PushMessage> get opened => const Stream.empty();

  @override
  Future<PushMessage?> launchedBy() async => null;

  @override
  Future<PushPermission> permission() async => PushPermission.granted;

  @override
  Future<PushPermission> request() async => PushPermission.granted;

  void arrive(PushMessage m) => _foreground.add(m);
}

void main() {
  const drawn = {
    'type': 'order_status',
    'orderId': _orderId,
    'orderNumber': 'ID001046',
    'status': 'PROCESSING',
    'title': 'Being cleaned',
    'body': 'Order ID001046 is at our workshop.',
    'step': '3',
    'steps': '5',
  };

  test('reads the progress a status push carries for the app to draw', () {
    final p = OrderProgress.fromPushData(drawn)!;
    expect((p.orderId, p.orderNumber, p.title, p.step, p.steps, p.isFinal), (_orderId, 'ID001046', 'Being cleaned', 3, 5, false));
    expect(OrderProgress.fromPushData({...drawn, 'status': 'DELIVERED'})!.isFinal, isTrue);
    // An ordinary notification (no words in the data), another kind of push, or an odd id: nothing to draw.
    expect(OrderProgress.fromPushData({...drawn}..remove('title')), isNull);
    expect(OrderProgress.fromPushData({...drawn, 'type': 'price_approval'}), isNull);
    expect(OrderProgress.fromPushData({...drawn, 'orderId': '../account'}), isNull);
  });

  test('an order keeps the same notification id in every run', () {
    expect(notificationIdFor(_orderId), notificationIdFor(_orderId));
    expect(notificationIdFor(_orderId), isNot(notificationIdFor('6f1c2a40-0000-4000-8000-000000000002')));
    expect(notificationIdFor(_orderId), greaterThanOrEqualTo(0));
  });

  group('with the app open', () {
    late _FakeDisplay display;
    late _FakeActivities activities;
    late _QuietPush push;
    late FakeOrderRepository orders;
    late _Registrar registrar;
    late List<String> sent;

    Future<ProviderContainer> open() async {
      display = _FakeDisplay();
      activities = _FakeActivities();
      push = _QuietPush();
      orders = FakeOrderRepository();
      registrar = _Registrar();
      sent = [];
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example'));
      dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        sent.add('${o.method} ${o.path} ${o.data}');
        h.resolve(Response(requestOptions: o, statusCode: 204));
      }));
      final c = ProviderContainer(
        overrides: [
          ...await basketOverrides(),
          pushSourceProvider.overrideWithValue(push),
          orderRepositoryProvider.overrideWithValue(orders),
          orderProgressDisplayProvider.overrideWithValue(display),
          liveActivitiesProvider.overrideWithValue(activities),
          deviceRegistrarProvider.overrideWithValue(registrar),
          dioProvider.overrideWithValue(dio),
          authRepositoryProvider.overrideWithValue(FakeAuth()),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('a status push the app draws updates the shade as well as the banner', () async {
      final c = await open();
      c.listen(pushHandlerProvider, (_, _) {});
      push.arrive(const PushMessage(title: 'Being cleaned', data: drawn));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(display.shown.single.title, 'Being cleaned');
      expect(c.read(inAppPushProvider)?.title, 'Being cleaned');

      // An ordinary notification is the system's to show.
      push.arrive(const PushMessage(title: 'Your total needs your OK', data: {'type': 'price_approval', 'orderId': _orderId}));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(display.shown, hasLength(1));
    });

    test('tapping an order\'s progress opens that order', () async {
      final c = await open();
      c.listen(pushHandlerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      display.tap(_orderId);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(pushTapProvider), Routes.order(_orderId));
    });

    test('tapping the delivered notification opens the rating card the push linked to', () async {
      final c = await open();
      c.listen(pushHandlerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(OrderProgress.fromPushData({...drawn, 'status': 'DELIVERED', 'link': '/orders/$_orderId?rate=1'})!.link, '/orders/$_orderId?rate=1');
      expect(OrderProgress.fromPushData({...drawn, 'link': 'https://elsewhere.example'})!.link, isNull);
      display.tap('/orders/$_orderId?rate=1');
      await Future<void>.delayed(Duration.zero);
      expect(c.read(pushTapProvider), startsWith(Routes.order(_orderId)));
      expect(c.read(pushTapProvider), contains('rate=1'));
    });

    test('signing out takes the orders off the lock screen and out of the shade', () async {
      final c = await open();
      await c.read(sessionProvider.future);
      await c.read(sessionProvider.notifier).signOut();
      expect(activities.synced.last, isEmpty);
      expect(display.kept.last, isEmpty);
    });

    test('the app started from an order\'s progress opens that order', () async {
      final c = await open();
      display.launch = _orderId;
      c.listen(pushHandlerProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.read(pushTapProvider), Routes.order(_orderId));
    });

    test('a Live Activity token that comes before the phone is registered is sent once it is', () async {
      final c = await open();
      orders.listed.add(testOrder(id: _orderId, status: OrderStatus.processing));
      c.listen(liveOrderSyncProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      activities.giveToken(_orderId, 'act-token-1');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(sent, isEmpty, reason: 'no device on the server yet');
      registrar.accept('fcm-token-1');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(sent.single, startsWith('PUT /v1/orders/$_orderId/live-activity'));
      expect(sent.single, contains('act-token-1'));
    });

    test('keeps one Live Activity per placed active order and clears the ended ones', () async {
      final c = await open();
      orders.listed.addAll([
        testOrder(id: _orderId, status: OrderStatus.outForDelivery),
        // Waiting for its online payment: not placed yet, so nothing on the lock screen.
        testOrder(id: 'o-unpaid', awaitingPayment: true),
      ]);
      c.listen(liveOrderSyncProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final synced = activities.synced.last;
      expect(synced.map((p) => (p.orderId, p.step, p.title)), [(_orderId, 4, 'Out for delivery')]);
      expect(synced.single.body, startsWith('Delivery · '));
      expect(display.kept.last, {_orderId});
    });
  });
}
