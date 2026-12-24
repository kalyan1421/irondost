import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/app/router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/addresses/location_service.dart';
import 'package:irondost_customer/features/addresses/map_pin_screen.dart';
import 'package:irondost_customer/features/addresses/place.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/checkout/checkout_screen.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/orders/dues.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/push/push_source.dart';
import 'package:irondost_customer/features/realtime/realtime.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

/// A customer who just signed in with Google: a name, no number.
class _Google extends SessionController {
  @override
  Future<Session> build() async => const SignedIn(Profile(id: 'g1', name: 'Gina', isComplete: true));

  @override
  Future<void> savePhone(String phone) async =>
      state = AsyncData(SignedIn(Profile(id: 'g1', phone: '+91$phone', name: 'Gina', isComplete: true)));
}

class _Push implements PushSource {
  @override
  Stream<PushMessage> get foreground => const Stream.empty();
  @override
  Stream<PushMessage> get opened => const Stream.empty();
  @override
  Future<PushMessage?> launchedBy() async => null;
  @override
  Future<PushPermission> permission() async => PushPermission.notDetermined;
  @override
  Future<PushPermission> request() async => PushPermission.granted;
}

class _NoAnswer implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions options, _, _) => throw DioException.connectionError(requestOptions: options, reason: 'test');
}

const _config = PublicConfigDto(
  appName: 'IronDost',
  supportPhone: '+917993434932',
  supportEmail: null,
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

/// The real router and screens, from sign-in to checkout, for a customer with nothing saved.
void main() {
  late FakeAddressRepository addresses;
  late FakeLocation location;
  late GoRouter router;

  Future<void> open(WidgetTester tester, {SessionController Function()? session, Map<String, Object> saved = const {}, LocationAccess access = LocationAccess.granted}) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1000 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addresses = FakeAddressRepository();
    location = FakeLocation()..access = access;
    final overrides = [
      ...await basketOverrides(session: session, saved: saved),
      startupProvider.overrideWith((_) async => const Startup(config: _config, installedVersion: '2.5.0')),
      dioProvider.overrideWithValue(Dio()..httpClientAdapter = _NoAnswer()),
      addressRepositoryProvider.overrideWithValue(addresses),
      locationServiceProvider.overrideWithValue(location),
      orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
      scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
      notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()),
      duesRepositoryProvider.overrideWithValue(FakeDuesRepository()),
      pushSourceProvider.overrideWithValue(_Push()),
      realtimeSyncProvider.overrideWithValue(null),
    ];
    await tester.pumpWidget(
      ProviderScope(
        retry: noAutomaticRetry,
        overrides: overrides,
        child: Consumer(
          builder: (_, ref, _) {
            router = ref.watch(routerProvider);
            return routedApp(router);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void leaveAndReturn(WidgetTester tester) {
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  Future<void> addAddress(WidgetTester tester) async {
    await tester.tap(find.text('Confirm location'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '4-12');
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new customer lands on Home with no address, and adding one there offers notifications', (tester) async {
    await open(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(MapPinScreen), findsNothing);

    await tester.tap(find.bySemanticsLabel('Add an address'));
    await tester.pumpAndSettle();
    expect(find.byType(MapPinScreen), findsOneWidget, reason: 'straight to the map, no empty list on the way');
    await addAddress(tester);

    expect(addresses.created.single.houseNo, '4-12');
    expect(find.text("Know when we're at your door"), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(MapPinScreen), findsNothing);
  });

  testWidgets('an address added at checkout comes back to checkout, with nothing asked on the way', (tester) async {
    await open(tester, saved: {'basket.v1': '{"lines":{"shirt":2}}'});
    router.go(Routes.basket);
    unawaited(router.push(Routes.checkout));
    await tester.pumpAndSettle();
    expect(find.text('Add your pickup address to continue'), findsOneWidget);

    await tester.tap(find.text('Add an address'));
    await tester.pumpAndSettle();
    await addAddress(tester);

    expect(find.byType(CheckoutScreen), findsOneWidget);
    expect(find.byType(MapPinScreen), findsNothing);
    expect(find.text('Add your pickup address to continue'), findsNothing);
    expect(find.textContaining('Sai Residency'), findsOneWidget, reason: 'the saved address is the pickup address');
    expect(find.text("Know when we're at your door"), findsNothing, reason: 'not in the middle of an order');

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text("Know when we're at your door"), findsOneWidget, reason: 'once the tabs are back');
  });

  testWidgets('a Google customer is asked for a number first, once, and can say Not now', (tester) async {
    await open(tester, session: _Google.new);
    expect(find.text('Add your mobile number'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    router.go(Routes.setupPhone);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget, reason: 'not asked again');
  });

  testWidgets('a Google customer who types the number goes on to Home', (tester) async {
    await open(tester, session: _Google.new);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Save number'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('with location refused, the pin screen says so, and Try again finds the customer once it is allowed', (tester) async {
    await open(tester, access: LocationAccess.denied);
    unawaited(router.push(Routes.addressPin));
    await tester.pumpAndSettle();
    expect(find.text("IronDost can't see where you are."), findsOneWidget);
    expect(find.text('Search address'), findsOneWidget, reason: 'searching works without location');

    location.access = LocationAccess.granted;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("IronDost can't see where you are."), findsNothing);
    expect(find.text('Confirm location'), findsOneWidget);
  });

  testWidgets('back from the phone settings, the pin screen looks for the customer by itself', (tester) async {
    await open(tester, access: LocationAccess.deniedForever);
    unawaited(router.push(Routes.addressPin));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();

    location.access = LocationAccess.granted;
    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(find.text('Turn on'), findsNothing);
    expect(find.text('Confirm location'), findsOneWidget);
  });

  testWidgets("a slow answer to Google's Location Accuracy pop-up still finds them, without showing it again", (tester) async {
    await open(tester);
    location.here = null; // the pop-up was still up when we stopped waiting
    unawaited(router.push(Routes.addressPin));
    await tester.pumpAndSettle();
    expect(find.text("We couldn't find where you are."), findsOneWidget);
    expect(location.quietly, [false]);

    location.here = const Place(latitude: 17.348, longitude: 78.551, street: 'Road No 3', area: 'LB Nagar', city: 'Hyderabad', state: 'Telangana', pincode: '500074');
    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(location.quietly, [false, true]);
    expect(find.text('Confirm location'), findsOneWidget);

    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(location.quietly, hasLength(2), reason: 'a chosen place is never moved by coming back to the app');
  });
}
