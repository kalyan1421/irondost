import 'dart:convert';
import '../../test/features/issues_test.dart' show Reports;
import '../../test/features/price_approval_test.dart' show Decisions;
import 'package:irondost_customer/features/issues/issues.dart';
import 'package:irondost_customer/features/issues/issue_screens.dart';
import 'package:irondost_customer/features/orders/price_approval.dart';
import 'package:irondost_customer/features/orders/pay_due.dart';
import 'package:irondost_customer/features/orders/cancel_order.dart';
import 'package:irondost_customer/features/basket/promo_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:irondost_customer/app/provider_retry.dart';

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/account/account_screen.dart';
import 'package:irondost_customer/features/account/edit_profile_screen.dart';
import 'package:irondost_customer/features/account/help_screen.dart';
import 'package:irondost_customer/features/account/legal_content.dart';
import 'package:irondost_customer/features/account/legal_screen.dart';
import 'package:irondost_customer/features/account/account_repository.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/addresses/addresses_screen.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/name_screen.dart';
import 'package:irondost_customer/features/auth/phone_screen.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/auth/welcome_screen.dart';
import 'package:irondost_customer/features/basket/basket_screen.dart';
import 'package:irondost_customer/features/catalogue/catalogue_screen.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/home/banners.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/notifications/notifications_screen.dart';
import 'package:irondost_customer/features/offers/offers_screen.dart';
import 'package:irondost_customer/features/offers/promotions.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/orders/orders_screen.dart';
import 'package:irondost_customer/features/orders/reschedule_order.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/schedule/schedule_screen.dart';
import 'package:irondost_customer/features/shell/offline_banner.dart';
import 'package:irondost_customer/features/startup/startup.dart';
import 'package:irondost_customer/data/reachability.dart';

import '../../test/helpers.dart';

/// Every screen a customer reaches, drawn in light and dark, at normal and at 200% text size.
///
/// At 200% nothing may overflow (Flutter reports an overflow as an error, which fails the test). At normal
/// size every tap target must be big enough and labelled, and all text must contrast with what is behind it.
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/features/addresses/address_args.dart';
import 'package:irondost_customer/features/addresses/address_form_screen.dart';
import 'package:irondost_customer/features/addresses/map_pin_screen.dart';
import 'package:irondost_customer/features/addresses/place_search_screen.dart';
import 'package:irondost_customer/features/addresses/location_service.dart';
import 'package:irondost_customer/features/auth/otp_screen.dart';
import 'package:irondost_customer/features/auth/login_controller.dart';
import 'package:irondost_customer/features/catalogue/search_screen.dart';
import 'package:irondost_customer/features/checkout/checkout_screen.dart';
import 'package:irondost_customer/features/orders/order_bill_screen.dart';
import 'package:irondost_customer/features/orders/order_confirmed_screen.dart';
import 'package:irondost_customer/features/payment/payment_receipt_screen.dart';
import 'package:irondost_customer/features/payment/payment_screen.dart';
import 'package:irondost_customer/features/payment/payment.dart';
import 'package:irondost_customer/features/payment/payment_repository.dart';
import 'package:irondost_customer/features/payment/razorpay_checkout.dart';
import 'package:irondost_customer/features/push/notification_permission_screen.dart';
import 'package:irondost_customer/features/system/system_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final family in ['Outfit', 'Figtree', 'Geist Mono']) {
      final loader = FontLoader(family)
        ..addFont(
          Future.value(
            ByteData.sublistView(
              File('/tmp/irondost-audit-fonts/$family.ttf').readAsBytesSync(),
            ),
          ),
        );
      await loader.load();
    }
    final junction = FontLoader('Junction');
    for (final weight in ['regular', 'bold']) {
      junction.addFont(rootBundle.load('assets/fonts/Junction-$weight.otf'));
    }
    await junction.load();
    const direction = String.fromEnvironment('AUDIT_TYPE');
    if (direction.isNotEmpty) {
      final serif = direction == 'a';
      final loader = FontLoader(serif ? 'Charis' : 'Junction');
      for (final file
          in serif
              ? ['charis/Charis-Regular.ttf', 'charis/Charis-Bold.ttf']
              : [
                  'junction/Junction-regular.otf',
                  'junction/Junction-bold.otf',
                ]) {
        loader.addFont(
          Future.value(
            ByteData.sublistView(
              File('../../docs/design/round-1/fonts/$file').readAsBytesSync(),
            ),
          ),
        );
      }
      await loader.load();
    }
    final icon = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      );
    await icon.load();
    final roboto = FontLoader('Roboto')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('/tmp/irondost-audit-fonts/Roboto.ttf').readAsBytesSync(),
          ),
        ),
      );
    await roboto.load();
    final material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await material.load();
  });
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
  final startup = startupProvider.overrideWith(
    (ref) async => const Startup(config: config, installedVersion: '2.0.0'),
  );
  final now = DateTime.now();
  final today = DateTime.now()
      .toUtc()
      .add(const Duration(hours: 5, minutes: 30))
      .toIso8601String()
      .substring(0, 10);

  /// An order that can still be moved: booked for Sunday 4 Oct morning (the schedule fake's days), delivery on the 6th.
  /// [driver]: a partner has already accepted the pickup.
  OrderDto reschedulable({bool used = false, bool driver = false}) => testOrder(
    id: 'r1',
    status: driver ? OrderStatus.pickupAssigned : OrderStatus.pending,
    pickupDriver: driver ? const PersonRefDto(id: 'd1', name: 'Ravi K.', phone: '+919876500001') : null,
    pickupDate: '2026-10-04',
    pickupSlot: TimeSlot.morning,
    pickupLabel: '07:00–11:00',
    deliveryDate: '2026-10-06',
    deliverySlot: TimeSlot.morning,
    deliveryLabel: '07:00–11:00',
    rescheduleCount: used ? 2 : 0,
    canReschedule: !used,
  );

  /// Puts [screen] at [path] in a router, with a page behind it to go back to.
  GoRouter at(String path, Widget screen) => GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox()),
      GoRoute(path: path, builder: (_, _) => screen),
    ],
  )..push(path);

  final scenarios = <String, Future<Widget> Function(Brightness b, double scale)>{
    'Home': (b, s) async => auditThemed(
      const HomeScreen(),
      overrides: [
        ...await basketOverrides(
          banners: const [
            BannerDto(
              id: 'campaign',
              imageUrl: 'https://fixtures.example/dasara.png',
              title: 'Dasara: 15% off · Min. order ₹100 · Up to ₹100',
              linkUrl: 'irondost://offers',
              sortOrder: 0,
              isActive: true,
            ),
            BannerDto(
              id: 'campaign-2',
              imageUrl: 'https://fixtures.example/diwali.png',
              title: 'Diwali: 10% off · Min. order ₹100 · Up to ₹100',
              linkUrl: 'irondost://offers',
              sortOrder: 1,
              isActive: true,
            ),
          ],
          promotions: [
            testPromo(
              'WELCOME20',
              '20% off your first order',
              minOrderPaise: 29900,
              maxDiscountPaise: 10000,
              limit: 1,
            ),
          ],
        ),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([testAddress()]),
        ),
        orderRepositoryProvider.overrideWithValue(
          FakeOrderRepository()
            ..listed.add(
              testOrder(
                status: OrderStatus.processing,
                pieces: 12,
                totalPaise: 18000,
                deliveryDate: '2026-10-06',
              ),
            ),
        ),
        notificationRepositoryProvider.overrideWithValue(
          FakeNotificationRepository()..inbox.add(testNotification('n1')),
        ),
        bannerImageProvider.overrideWith(
          (ref, url) => MemoryImage(
            File(
              '../../docs/ui-ux-audit/campaigns/${url.contains('dasara') ? 'dasara' : 'diwali'}-2026.png',
            ).readAsBytesSync(),
          ),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Offline banner': (b, s) async => auditThemed(
      const Scaffold(
        body: Align(alignment: Alignment.bottomCenter, child: OfflineBanner()),
      ),
      overrides: [reachabilityProvider.overrideWith(_Offline.new)],
      brightness: b,
      textScale: s,
    ),
    'Name': (b, s) async => auditThemed(
      const NameScreen(),
      overrides: [sessionProvider.overrideWith(SignedInSession.new)],
      brightness: b,
      textScale: s,
    ),
    'Catalogue': (b, s) async => auditThemed(
      const CatalogueScreen(),
      overrides: await basketOverrides(
        saved: {
          'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}',
        },
      ),
      brightness: b,
      textScale: s,
    ),
    'Addresses': (b, s) async => auditRouter(
      at(Routes.addresses, const AddressesScreen()),
      overrides: [
        sessionProvider.overrideWith(SignedInSession.new),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([
            testAddress(),
            testAddress(id: 'a2', label: 'Work', isPrimary: false),
            testAddress(
              id: 'a3',
              label: 'Parents',
              isPrimary: false,
              serviceable: false,
            ),
          ]),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Welcome': (b, s) async => auditRouter(
      testRouter({
        Routes.welcome: () => const WelcomeScreen(),
      }, initial: Routes.welcome),
      brightness: b,
      textScale: s,
    ),
    'Phone': (b, s) async => auditThemed(
      const PhoneScreen(),
      overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())],
      brightness: b,
      textScale: s,
    ),
    'Basket': (b, s) async => auditThemed(
      const BasketScreen(),
      overrides: await basketOverrides(
        saved: {
          'basket.v1':
              '{"lines":{"shirt":10,"trousers":4,"saree":1},"promoCode":null}',
        },
      ),
      brightness: b,
      textScale: s,
    ),
    // A small basket: the ₹30 travel charge as its own line, and the one calm line on how to make it free.
    'Basket travel charge': (b, s) async => auditThemed(
      const BasketScreen(),
      overrides: await basketOverrides(
        saved: {'basket.v1': '{"lines":{"shirt":6,"trousers":2},"promoCode":null}'},
        quotes: FakeQuoteRepository()
          ..deliveryFeePaise = 3000
          ..freeTravelFromPaise = 20000,
      ),
      brightness: b,
      textScale: s,
    ),
    // Cancelled after the partner had already travelled: the ₹30 charge kept, the rest refunded.
    'Order bill travel kept': (b, s) async => auditThemed(
      OrderBillScreen(
        orderId: 'o-1',
        initial: testOrder(
          status: OrderStatus.cancelled,
          method: PaymentMethod.online,
          paymentStatus: PaymentStatus.paid,
          totalPaise: 15000,
          paidPaise: 15000,
          refundedPaise: 12000,
          deliveryFeePaise: 3000,
          pieces: 8,
          travelChargeKept: true,
          cancelledAt: now,
        ),
      ),
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          FakeOrderRepository()
            ..orders['o-1'] = testOrder(
              status: OrderStatus.cancelled,
              method: PaymentMethod.online,
              paymentStatus: PaymentStatus.paid,
              totalPaise: 15000,
              paidPaise: 15000,
              refundedPaise: 12000,
              deliveryFeePaise: 3000,
              pieces: 8,
              travelChargeKept: true,
              cancelledAt: now,
            ),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Orders': (b, s) async => auditRouter(
      testRouter({
        Routes.orders: () => const OrdersScreen(),
      }, initial: Routes.orders),
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          FakeOrderRepository()
            ..listed.addAll([
              testOrder(
                id: 'a1',
                number: 'ID001046',
                method: PaymentMethod.online,
                paymentStatus: PaymentStatus.paid,
                paidPaise: 24800,
                pickupDate: today,
              ),
              testOrder(
                id: 'a2',
                number: 'ID001042',
                status: OrderStatus.processing,
                totalPaise: 18000,
                pickedUpAt: DateTime.utc(2026, 10, 1, 12, 10),
                pieces: 12,
              ),
            ]),
        ),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Order detail': (b, s) async {
      final order = testOrder(
        id: 'a2',
        number: 'ID001042',
        status: OrderStatus.processing,
        totalPaise: 18000,
        pickedUpAt: DateTime.utc(2026, 10, 1, 12, 10),
        pieces: 12,
      );
      return auditRouter(
        at(
          Routes.order('a2'),
          OrderDetailScreen(orderId: 'a2', initial: order),
        ),
        overrides: [
          orderRepositoryProvider.overrideWithValue(
            FakeOrderRepository()..orders['a2'] = order,
          ),
          ...await basketOverrides(),
        ],
        brightness: b,
        textScale: s,
      );
    },
    // A pickup whose window passed with nobody coming (the real ID001001 case): missed, not "running late".
    'Order detail missed': (b, s) async {
      final order = testOrder(
        id: 'm1',
        number: 'ID001001',
        pickupDate: '2026-11-04',
        pickupLabel: '11:00–16:00',
        deliveryDate: '2026-11-05',
        method: PaymentMethod.online,
        paymentStatus: PaymentStatus.paid,
        totalPaise: 13000,
        paidPaise: 13000,
        dispatchFailedAt: DateTime.utc(2026, 11, 2, 19, 35),
        canReschedule: true,
      );
      return auditRouter(
        at(Routes.order('m1'), OrderDetailScreen(orderId: 'm1', initial: order)),
        overrides: [
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['m1'] = order),
          ...await basketOverrides(),
        ],
        brightness: b,
        textScale: s,
      );
    },
    // Still inside the window, no partner yet: the late notice, and the stage with only its action.
    'Order detail late': (b, s) async {
      final order = testOrder(
        id: 'l1',
        pickupDate: today,
        pickupLabel: '22:00–23:59',
        deliveryDate: today,
        deliveryLabel: '22:00–23:59',
        dispatchFailedAt: now.toUtc().subtract(const Duration(hours: 1)),
        canReschedule: true,
      );
      return auditRouter(
        at(Routes.order('l1'), OrderDetailScreen(orderId: 'l1', initial: order)),
        overrides: [
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['l1'] = order),
          ...await basketOverrides(),
        ],
        brightness: b,
        textScale: s,
      );
    },
    'Orders missed': (b, s) async => auditRouter(
      testRouter({Routes.orders: () => const OrdersScreen()}, initial: Routes.orders),
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          FakeOrderRepository()
            ..listed.addAll([
              testOrder(
                id: 'm1',
                number: 'ID001001',
                pickupDate: '2026-11-04',
                pickupLabel: '11:00–16:00',
                deliveryDate: '2026-11-05',
                method: PaymentMethod.online,
                paymentStatus: PaymentStatus.paid,
                totalPaise: 13000,
                paidPaise: 13000,
                canReschedule: true,
              ),
              testOrder(
                id: 'a1',
                number: 'ID001046',
                method: PaymentMethod.online,
                paymentStatus: PaymentStatus.paid,
                paidPaise: 24800,
                pickupDate: today,
                pickupLabel: '22:00–23:59',
              ),
            ]),
        ),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Order bill missed': (b, s) async {
      final order = testOrder(
        id: 'm1',
        number: 'ID001001',
        pickupDate: '2026-11-04',
        pickupLabel: '11:00–16:00',
        method: PaymentMethod.online,
        paymentStatus: PaymentStatus.paid,
        totalPaise: 24800,
        paidPaise: 24800,
      );
      return auditRouter(
        at('/bill', OrderBillScreen(orderId: 'm1', initial: order)),
        overrides: [orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['m1'] = order)],
        brightness: b,
        textScale: s,
      );
    },
    // Changing an order's time: the booked order, the picker, the confirmation and the two ways it can fail to open.
    'Order detail (change pickup)': (b, s) async => auditRouter(
      at(Routes.order('r1'), OrderDetailScreen(orderId: 'r1', initial: reschedulable())),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['r1'] = reschedulable()),
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    'Change pickup time': (b, s) async => auditRouter(
      at(Routes.reschedule('r1'), RescheduleScreen(orderId: 'r1', initial: reschedulable())),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['r1'] = reschedulable()),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    'Change pickup time confirm': (b, s) async => auditRouter(
      at(Routes.reschedule('r1'), RescheduleScreen(orderId: 'r1', initial: reschedulable(driver: true))),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['r1'] = reschedulable(driver: true)),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    'Change pickup time offline': (b, s) async => auditRouter(
      at(Routes.reschedule('r1'), RescheduleScreen(orderId: 'r1', initial: reschedulable())),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['r1'] = reschedulable()),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()..pickupFailure = const ApiFailure(ApiFailureKind.offline)),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    'Change pickup time used up': (b, s) async => auditRouter(
      at(Routes.reschedule('r1'), RescheduleScreen(orderId: 'r1', initial: reschedulable(used: true))),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['r1'] = reschedulable(used: true)),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    'Offers': (b, s) async => auditThemed(
      const OffersScreen(),
      overrides: [
        promotionsProvider.overrideWith(
          (ref) async => [
            testPromo(
              'WELCOME20',
              '20% off your first order',
              minOrderPaise: 29900,
              maxDiscountPaise: 10000,
              limit: 1,
            ),
            testPromo(
              'FRESH15',
              '15% off orders above ₹500',
              value: 15,
              minOrderPaise: 50000,
              maxDiscountPaise: 15000,
              description: 'On any service.',
            ),
            testPromo(
              'FLAT50',
              '₹50 off orders above ₹400',
              type: DiscountType.flat,
              value: 5000,
              minOrderPaise: 40000,
              limit: 2,
            ),
          ],
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Offers (empty)': (b, s) async => auditThemed(
      const OffersScreen(),
      overrides: [promotionsProvider.overrideWith((ref) async => [])],
      brightness: b,
      textScale: s,
    ),
    'Offers (offline)': (b, s) async => auditThemed(
      const OffersScreen(),
      overrides: [
        promotionsProvider.overrideWith(
          (ref) async => throw const ApiFailure(ApiFailureKind.offline),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Notifications': (b, s) async => auditRouter(
      testRouter({
        Routes.notifications: () => const NotificationsScreen(),
      }, initial: Routes.notifications),
      overrides: [
        notificationRepositoryProvider.overrideWithValue(
          FakeNotificationRepository()
            ..inbox.addAll([
              testNotification(
                'n1',
                title: 'Partner on the way',
                createdAt: now,
              ),
              testNotification(
                'n2',
                type: 'payment_received',
                title: 'Payment received',
                body: '₹248 received for order ID001046.',
                createdAt: now,
                readAt: now,
              ),
              testNotification(
                'n3',
                title: 'We have your clothes',
                createdAt: now.subtract(const Duration(days: 3)),
                readAt: now,
              ),
            ]),
        ),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Schedule': (b, s) async => auditThemed(
      const ScheduleScreen(),
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    // Pickup windows with no place left: disabled, with the word Full, beside the ones that are open.
    'Schedule full windows': (b, s) async => auditThemed(
      const ScheduleScreen(),
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(
          FakeScheduleRepository(
            todayOver: false,
            full: {(date: testToday, slot: TimeSlot.morning), (date: testToday, slot: TimeSlot.noon)},
          ),
        ),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    // Nothing left today: the last window is full and the others closed.
    'Schedule nothing left today': (b, s) async => auditThemed(
      const ScheduleScreen(),
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(
          FakeScheduleRepository(full: {(date: testToday, slot: TimeSlot.evening)}),
        ),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    // The order's own window stays selected even when the API counts it as full; another full window shows as Full.
    'Change pickup time full windows': (b, s) async => auditRouter(
      at(Routes.reschedule('r1'), RescheduleScreen(orderId: 'r1', initial: reschedulable())),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['r1'] = reschedulable()),
        scheduleRepositoryProvider.overrideWithValue(
          FakeScheduleRepository(
            full: {(date: '2026-10-04', slot: TimeSlot.morning), (date: '2026-10-04', slot: TimeSlot.noon)},
          ),
        ),
        startup,
        ...await basketOverrides(),
      ],
      brightness: b,
      textScale: s,
    ),
    // The saved address is outside the area: Home says so and offers "Tell me when you're here" with the consent line.
    'Home outside the area': (b, s) async => auditThemed(
      const HomeScreen(),
      overrides: [
        ...await basketOverrides(),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([testAddress(serviceable: false, area: 'Gachibowli')]),
        ),
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
      ],
      brightness: b,
      textScale: s,
    ),
    // After "Tell me when you're here" on the map screen: the details form says what saving will also do.
    'Address form tell me': (b, s) async => auditRouter(
      at(
        '/address',
        const AddressFormScreen(
          args: FormArgs(
            draft: AddressDraft(
              latitude: 17.4401,
              longitude: 78.3489,
              street: 'ISB Road',
              area: 'Gachibowli',
              city: 'Hyderabad',
              state: 'Telangana',
              pincode: '500032',
            ),
            onboarding: true,
            tellMe: true,
          ),
        ),
      ),
      overrides: [
        addressRepositoryProvider.overrideWithValue(FakeAddressRepository()),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Account': (b, s) async => auditRouter(
      testRouter({
        Routes.account: () => const AccountScreen(),
      }, initial: Routes.account),
      overrides: [
        sessionProvider.overrideWith(SignedInSession.new),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([
            testAddress(),
            testAddress(id: 'a2', label: 'Work', isPrimary: false),
          ]),
        ),
        notificationRepositoryProvider.overrideWithValue(
          FakeNotificationRepository()..inbox.add(testNotification('n1')),
        ),
        startup,
      ],
      brightness: b,
      textScale: s,
    ),
    'Edit profile': (b, s) async => auditRouter(
      at(Routes.editProfile, const EditProfileScreen()),
      overrides: [sessionProvider.overrideWith(SignedInSession.new)],
      brightness: b,
      textScale: s,
    ),
    'Help': (b, s) async => auditRouter(
      at(Routes.help, const HelpScreen()),
      overrides: [startup],
      brightness: b,
      textScale: s,
    ),
    for (final doc in LegalDoc.values)
      'Legal: ${doc.slug}': (b, s) async => auditRouter(
        at(Routes.legal(doc.slug), LegalScreen(doc: doc)),
        brightness: b,
        textScale: s,
      ),

    'Launch': (b, s) async =>
        auditThemed(const LaunchScreen(), brightness: b, textScale: s),
    'Unavailable': (b, s) async => auditThemed(
      const UnavailableScreen(),
      overrides: [
        startupProvider.overrideWith(
          (ref) async => throw const ApiFailure(ApiFailureKind.offline),
        ),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Update': (b, s) async => auditThemed(
      const UpdateScreen(),
      overrides: [startup],
      brightness: b,
      textScale: s,
    ),
    'Paused': (b, s) async => auditThemed(
      const PausedScreen(),
      overrides: [startup, sessionProvider.overrideWith(SignedInSession.new)],
      brightness: b,
      textScale: s,
    ),
    'OTP': (b, s) async => auditThemed(
      const OtpScreen(),
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuth()),
        loginProvider.overrideWith(_AuditLogin.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Map pin (fallback)': (b, s) async => auditRouter(
      at('/pin', const MapPinScreen(args: PinArgs(onboarding: true))),
      overrides: [
        locationServiceProvider.overrideWithValue(FakeLocation()),
        addressRepositoryProvider.overrideWithValue(FakeAddressRepository()),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Map outside area': (b, s) async => auditRouter(
      at('/pin', const MapPinScreen(args: PinArgs(onboarding: true))),
      overrides: [
        locationServiceProvider.overrideWithValue(FakeLocation()),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository()..areaServiceable = false,
        ),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Place search': (b, s) async => auditRouter(
      at('/search', const PlaceSearchScreen()),
      overrides: [locationServiceProvider.overrideWithValue(FakeLocation())],
      brightness: b,
      textScale: s,
    ),
    'Address form': (b, s) async => auditRouter(
      at(
        '/address',
        AddressFormScreen(
          args: FormArgs(draft: AddressDraft.fromAddress(testAddress())),
        ),
      ),
      overrides: [
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([testAddress()]),
        ),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Catalogue search': (b, s) async => auditRouter(
      at('/search', const SearchScreen()),
      overrides: await basketOverrides(),
      brightness: b,
      textScale: s,
    ),
    'Basket empty': (b, s) async => auditThemed(
      const BasketScreen(),
      overrides: await basketOverrides(),
      brightness: b,
      textScale: s,
    ),
    'Orders empty': (b, s) async => auditRouter(
      at('/orders', const OrdersScreen()),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        sessionProvider.overrideWith(SignedInSession.new),
      ],
      brightness: b,
      textScale: s,
    ),
    'Checkout': (b, s) async => auditRouter(
      at('/checkout', const CheckoutScreen()),
      overrides: [
        ...await basketOverrides(
          saved: {
            'basket.v1': '{"lines":{"shirt":10,"trousers":4,"saree":1},"promoCode":null}',
          },
        ),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([testAddress()]),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Checkout care note': (b, s) async => auditRouter(
      at('/checkout', const CheckoutScreen()),
      overrides: [
        ...await basketOverrides(
          saved: {
            'basket.v1': '{"lines":{"shirt":10,"wash-shirt":2},"promoCode":null}',
            'care.draft.v1':
                '{"note":"Red silk saree, stain on the pallu. Colours may run.","photos":["https://files.test/care/u1/a.webp","https://files.test/care/u1/b.webp","https://files.test/care/u1/c.webp"],"pending":[]}',
          },
        ),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([testAddress()]),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Order detail care note': (b, s) async {
      // Delivered keeps the page short, so the care note is in the first screen of the capture.
      final order = testOrder(
        id: 'o-1',
        status: OrderStatus.delivered,
        method: PaymentMethod.online,
        paymentStatus: PaymentStatus.paid,
        paidPaise: 24800,
        pickedUpAt: DateTime.utc(2026, 10, 3, 12, 10),
        deliveredAt: DateTime.utc(2026, 10, 4, 12, 10),
        careNote: 'Red silk saree, stain on the pallu. Colours may run.',
        carePhotoUrls: const [
          'https://files.test/care/u1/a.webp',
          'https://files.test/care/u1/b.webp',
        ],
      );
      return auditRouter(
        at('/order', OrderDetailScreen(orderId: 'o-1', initial: order)),
        overrides: [
          orderRepositoryProvider.overrideWithValue(
            FakeOrderRepository()..orders['o-1'] = order,
          ),
          ...await basketOverrides(),
        ],
        brightness: b,
        textScale: s,
      );
    },
    'Confirmed': (b, s) async => auditRouter(
      at(
        '/confirmed',
        OrderConfirmedScreen(orderId: 'o-1', initial: testOrder()),
      ),
      overrides: [
        ...await basketOverrides(),
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
      ],
      brightness: b,
      textScale: s,
    ),
    'Order bill': (b, s) async => auditRouter(
      at('/bill', OrderBillScreen(orderId: 'o-1', initial: testOrder())),
      overrides: [
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
      ],
      brightness: b,
      textScale: s,
    ),
    'Payment receipt': (b, s) async => auditRouter(
      at(
        '/paid',
        const PaymentReceiptScreen(orderId: 'o-1'),
      ),
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          FakeOrderRepository()
            ..orders['o-1'] = testOrder(
              method: PaymentMethod.online,
              paymentStatus: PaymentStatus.paid,
              paidPaise: 24800,
            ),
        ),
      ],
      brightness: b,
      textScale: s,
    ),
    'Payment failed': (b, s) async {
      final orders = FakeOrderRepository()
        ..orders['o-1'] = testOrder(method: PaymentMethod.online);
      return auditRouter(
        at(
          '/pay',
          PaymentScreen(orderId: 'o-1', initial: orders.orders['o-1']),
        ),
        overrides: [
          orderRepositoryProvider.overrideWithValue(orders),
          paymentRepositoryProvider.overrideWithValue(
            FakePaymentRepository(orders),
          ),
          razorpayCheckoutProvider.overrideWithValue(
            FakeRazorpayCheckout([
              const CheckoutFailed(code: 100, message: 'declined'),
            ]),
          ),
          paymentPollingProvider.overrideWithValue(instantPolling),
        ],
        brightness: b,
        textScale: s,
      );
    },
    'Notification permission': (b, s) async => auditRouter(
      at('/permission', const NotificationPermissionScreen()),
      overrides: await basketOverrides(),
      brightness: b,
      textScale: s,
    ),
  };

  if (const bool.fromEnvironment('AUDIT_TRUST')) {
    const line = AdjustmentLineDto(catalogItemId: 'shirt', name: 'Shirt / T-shirt', unit: ItemUnit.piece, unitPricePaise: 1500, quantity: 4, lineTotalPaise: 6000);
    final adjustment = OrderAdjustmentDto(id: 'price-1', status: AdjustmentStatus.pendingCustomer, reason: 'Two extra shirts counted at collection.',
      oldTotalPaise: 6000, newTotalPaise: 9000, subtotalPaise: 9000, discountPaise: 0, deliveryFeePaise: 0, expressFeePaise: 0, itemsBefore: [line],
      itemsAfter: [const AdjustmentLineDto(catalogItemId: 'shirt', name: 'Shirt / T-shirt', unit: ItemUnit.piece, unitPricePaise: 1500, quantity: 6, lineTotalPaise: 9000)],
      expiresAt: now.add(const Duration(hours: 12)), decidedAt: null, createdAt: now);
    final pendingRefund = testOrder(status: OrderStatus.cancelled, paymentStatus: PaymentStatus.refunded, method: PaymentMethod.online, totalPaise: 25500, paidPaise: 25500,
      refundedPaise: 25500, cancelledAt: now, refunds: [RefundDto(id: 'refund-1', amountPaise: 25500, method: RefundMethod.razorpay, status: RefundStatus.pending,
        note: 'Order cancelled before collection.', createdAt: now, processedAt: null, failureReason: null)]);
    // Booked as one shirt-load under ₹200 (₹30 charge); counted at pickup it reaches ₹200, so the charge goes.
    final travelAdjustment = OrderAdjustmentDto(id: 'price-2', status: AdjustmentStatus.pendingCustomer, reason: 'Four more shirts counted at collection.',
      oldTotalPaise: 15000, newTotalPaise: 21000, subtotalPaise: 21000, discountPaise: 0, deliveryFeePaise: 0, expressFeePaise: 0, itemsBefore: [line],
      itemsAfter: [const AdjustmentLineDto(catalogItemId: 'shirt', name: 'Shirt / T-shirt', unit: ItemUnit.piece, unitPricePaise: 1500, quantity: 14, lineTotalPaise: 21000)],
      expiresAt: now.add(const Duration(hours: 12)), decidedAt: null, createdAt: now);
    final keptTravel = testOrder(status: OrderStatus.cancelled, paymentStatus: PaymentStatus.refunded, method: PaymentMethod.online, totalPaise: 15000, paidPaise: 15000,
      refundedPaise: 12000, deliveryFeePaise: 3000, pieces: 8, travelChargeKept: true, cancelledAt: now);
    scenarios.clear();
    scenarios.addAll({
      'Price approval travel charge': (b, s) async => auditThemed(Scaffold(appBar: AppBar(title: const Text('Price change')), body: ListView(padding: const EdgeInsets.all(20), children: [PriceApprovalCard(order: testOrder(totalPaise: 15000, deliveryFeePaise: 3000, adjustments: [travelAdjustment]))])),
        brightness: b, textScale: s, overrides: [adjustmentRepositoryProvider.overrideWithValue(Decisions())]),
      'Cancelled travel kept': (b, s) async => auditRouter(at('/order', const OrderDetailScreen(orderId: 'o-1')), brightness: b, textScale: s,
        overrides: [startup, orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['o-1'] = keptTravel)]),
      'Price approval review': (b, s) async => auditThemed(Scaffold(appBar: AppBar(title: const Text('Price change')), body: ListView(padding: const EdgeInsets.all(20), children: [PriceApprovalCard(order: testOrder(totalPaise: 6000, adjustments: [adjustment]))])),
        brightness: b, textScale: s, overrides: [adjustmentRepositoryProvider.overrideWithValue(Decisions())]),
      'Refund pending tracking': (b, s) async => auditRouter(at('/order', const OrderDetailScreen(orderId: 'o-1')), brightness: b, textScale: s,
        overrides: [startup, orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['o-1'] = pendingRefund)]),
      'Refund pending bill': (b, s) async => auditThemed(const OrderBillScreen(orderId: 'o-1'), brightness: b, textScale: s,
        overrides: [orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders['o-1'] = pendingRefund)]),
      'Receipt offline': (b, s) async => auditThemed(const PaymentReceiptScreen(orderId: 'o-1'), brightness: b, textScale: s,
        overrides: [orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..getFailure = const ApiFailure(ApiFailureKind.offline))]),
      'Report problem': (b, s) async => auditThemed(const ReportProblemScreen(orderId: 'o-1'), brightness: b, textScale: s,
        overrides: [...await basketOverrides(saved: {'issue.draft.o-1': jsonEncode({'category': 'QUALITY', 'description': 'My shirt still has creases around the collar.', 'photos': [], 'pending': []})}),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()), issueRepositoryProvider.overrideWithValue(Reports())]),
      'Your reports': (b, s) async => auditThemed(const IssuesScreen(), brightness: b, textScale: s, overrides: [issueRepositoryProvider.overrideWithValue(Reports())]),
      'Report conversation': (b, s) async => auditThemed(const IssueDetailScreen(id: 'issue-1'), brightness: b, textScale: s, overrides: [issueRepositoryProvider.overrideWithValue(Reports())]),
      'Report resolved': (b, s) async => auditThemed(const IssueDetailScreen(id: 'issue-1'), brightness: b, textScale: s, overrides: [issueRepositoryProvider.overrideWithValue(Reports()..status = IssueStatus.resolved)]),
    });
  }

  if (const bool.fromEnvironment('AUDIT_CHECKOUT') ||
      const bool.fromEnvironment('AUDIT_KEYBOARD')) {
    final checkout = scenarios['Checkout']!;
    final careNote = scenarios['Checkout care note']!;
    if (const bool.fromEnvironment('AUDIT_CHECKOUT')) scenarios.clear();
    scenarios['Checkout note'] = checkout;
    scenarios['Checkout care note'] = careNote;
    scenarios['Checkout without phone'] = (b, s) async => auditRouter(
      at('/checkout', const CheckoutScreen()),
      overrides: [
        ...await basketOverrides(
          saved: {
            'basket.v1': '{"lines":{"shirt":2,"saree":1},"promoCode":null}',
          },
          session: _AuditGoogleSession.new,
        ),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository([testAddress()]),
        ),
      ],
      brightness: b,
      textScale: s,
    );
  }

  // Supplemental lifecycle states are kept separate from the original 47-view comparison.
  if (const bool.fromEnvironment('AUDIT_EXTRA_STATES')) {
    scenarios.clear();
    for (final search in [false, true]) {
      for (final state in ['Loading', 'Offline', 'Empty']) {
        scenarios['${search ? 'Search' : 'Catalogue'} $state'] = (b, s) async =>
            auditRouter(
              at(
                search ? '/search' : '/book',
                search ? const SearchScreen() : const CatalogueScreen(),
              ),
              overrides: await basketOverrides(
                load: state == 'Loading'
                    ? () => Completer<List<CatalogCategoryDto>>().future
                    : state == 'Offline'
                    ? () async => throw const ApiFailure(ApiFailureKind.offline)
                    : () async => [],
              ),
              brightness: b,
              textScale: s,
            );
      }
    }
    for (final state in ['Loading', 'Offline', 'Empty']) {
      scenarios['Notifications $state'] = (b, s) async => auditRouter(
        at('/notifications', const NotificationsScreen()),
        overrides: [
          sessionProvider.overrideWith(SignedInSession.new),
          notificationRepositoryProvider.overrideWithValue(
            state == 'Loading'
                ? _PendingNotifications()
                : (FakeNotificationRepository()
                    ..listFailure = state == 'Offline'
                        ? const ApiFailure(ApiFailureKind.offline)
                        : null),
          ),
        ],
        brightness: b,
        textScale: s,
      );
    }
    for (final state in ['Loading', 'Offline']) {
      scenarios['Orders $state'] = (b, s) async => auditRouter(
        at('/orders', const OrdersScreen()),
        overrides: [
          sessionProvider.overrideWith(SignedInSession.new),
          orderRepositoryProvider.overrideWithValue(
            state == 'Loading'
                ? _PendingOrders()
                : (FakeOrderRepository()
                    ..listFailure = const ApiFailure(ApiFailureKind.offline)),
          ),
        ],
        brightness: b,
        textScale: s,
      );
    }
    scenarios['Offers Loading'] = (b, s) async => auditRouter(
      at('/offers', const OffersScreen()),
      overrides: [
        promotionsProvider.overrideWith(
          (ref) => Completer<List<PromotionDto>>().future,
        ),
      ],
      brightness: b,
      textScale: s,
    );
  }
  if (const bool.fromEnvironment('AUDIT_KEYBOARD')) {
    const forms = {
      'Name',
      'Phone',
      'OTP',
      'Edit profile',
      'Address form',
      'Catalogue search',
      'Place search',
      'Checkout note',
      'Checkout care note',
    };
    scenarios.removeWhere((name, _) => !forms.contains(name));
  }

  if (const bool.fromEnvironment('AUDIT_STRESS')) {
    for (final entry in scenarios.entries) {
      for (final brightness in Brightness.values) {
        testWidgets(
          'stress ${entry.key} ${brightness.name} ${const int.fromEnvironment('AUDIT_WIDTH', defaultValue: 320)}dp scale=${const String.fromEnvironment('AUDIT_SCALE', defaultValue: '2')}',
          (tester) async {
            const width = int.fromEnvironment('AUDIT_WIDTH', defaultValue: 320);
            const height = int.fromEnvironment(
              'AUDIT_HEIGHT',
              defaultValue: 740,
            );
            tester.view
              ..physicalSize = const Size(width * 2.0, height * 2.0)
              ..devicePixelRatio = 2;
            addTearDown(tester.view.reset);
            if (const bool.fromEnvironment('AUDIT_KEYBOARD') &&
                !isCheckoutForm(entry.key)) {
              tester.view.viewInsets = const FakeViewPadding(bottom: 600);
            }
            final errors = <String>[];
            final original = FlutterError.onError;
            FlutterError.onError = (details) => errors.add(details.toString());
            try {
              await tester.pumpWidget(
                await entry.value(
                  brightness,
                  double.parse(
                    const String.fromEnvironment(
                      'AUDIT_SCALE',
                      defaultValue: '2',
                    ),
                  ),
                ),
              );
              await tester.pump(
                quoteDebounce + const Duration(milliseconds: 10),
              );
              await tester.pump(const Duration(milliseconds: 500));
              await tester.pump(const Duration(milliseconds: 500));
              if (entry.key.startsWith('Price approval')) { await tester.tap(find.text('Review price change')); await tester.pumpAndSettle(); }
              await prepareCheckoutNote(tester, entry.key);
              await prepareReschedule(tester, entry.key);
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
            } finally {
              FlutterError.onError = original;
            }
            expect(errors, isEmpty);
          },
        );
      }
    }
    return;
  }
  for (final entry in scenarios.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('capture ${entry.key} ${brightness.name}', (tester) async {
        tester.view
          ..physicalSize = const Size(
            int.fromEnvironment('AUDIT_WIDTH', defaultValue: 390) * 2.0,
            844 * 2,
          )
          ..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        if (const bool.fromEnvironment('AUDIT_KEYBOARD') &&
            !isCheckoutForm(entry.key)) {
          tester.view.viewInsets = const FakeViewPadding(bottom: 600);
        }
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: await entry.value(
              brightness,
              double.parse(
                const String.fromEnvironment('AUDIT_SCALE', defaultValue: '1'),
              ),
            ),
          ),
        );
        await tester.pump(quoteDebounce + const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        if (entry.key.startsWith('Price approval')) { await tester.tap(find.text('Review price change')); await tester.pumpAndSettle(); }
        await prepareCheckoutNote(tester, entry.key);
        await prepareReschedule(tester, entry.key);
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
              .asUint8List();
        });
        final slug = entry.key
            .toLowerCase()
            .replaceAll(RegExp('[^a-z0-9]+'), '-')
            .replaceAll(RegExp(r'-$'), '');
        await tester.runAsync(() async {
          await File(
            '${const String.fromEnvironment('AUDIT_CAPTURE_DIR', defaultValue: '../../docs/ui-ux-audit/screens')}/$slug-${brightness.name}.png',
          ).writeAsBytes(bytes!);
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }
  }

  if (const bool.fromEnvironment('AUDIT_TRUST') || const bool.fromEnvironment('AUDIT_CHECKOUT') ||
      const bool.fromEnvironment('AUDIT_EXTRA_STATES') ||
      const bool.fromEnvironment('AUDIT_KEYBOARD')) {
    return;
  }

  for (final brightness in Brightness.values) {
    for (final name in [
      'Address picker',
      'Promo sheet',
      'Delivery sheet',
      'Pay due sheet',
      'Cancel sheet',
      'Log out sheet',
      'Delete account sheet',
      'Delete blocked sheet',
    ]) {
      testWidgets('capture $name ${brightness.name}', (tester) async {
        tester.view
          ..physicalSize = const Size(
            int.fromEnvironment('AUDIT_WIDTH', defaultValue: 390) * 2.0,
            844 * 2,
          )
          ..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        if (const bool.fromEnvironment('AUDIT_KEYBOARD')) {
          tester.view.viewInsets = const FakeViewPadding(bottom: 600);
        }
        final key = GlobalKey();
        final order = testOrder();
        final accounts = FakeAccountRepository()
          ..failure = const ApiFailure(
            ApiFailureKind.rejected,
            statusCode: 409,
            code: 'ACTIVE_ORDERS',
            details: {'activeOrders': 2},
          );
        final nav = GoRouter(
          initialLocation: '/audit',
          routes: [
            GoRoute(
              path: '/audit',
              builder: (context, state) => Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () {
                        switch (name) {
                          case 'Address picker':
                            showAddressPicker(context);
                            break;
                          case 'Promo sheet':
                            showPromoSheet(context);
                            break;
                          case 'Delivery sheet':
                            showDeliverySheet(context);
                            break;
                          case 'Pay due sheet':
                            showPayDueSheet(context, order);
                            break;
                          case 'Cancel sheet':
                            showCancelSheet(context, order);
                            break;
                          default:
                            context.push('/account');
                        }
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
            GoRoute(path: '/account', builder: (_, _) => const AccountScreen()),
          ],
        );
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: auditRouter(
              nav,
              brightness: brightness,
              overrides: [
                ...await basketOverrides(
                  saved: {
                    'basket.v1':
                        '{"lines":{"shirt":10,"saree":1},"promoCode":null}',
                  },
                  promotions: [
                    testPromo('WELCOME20', '20% off your first order'),
                  ],
                ),
                addressRepositoryProvider.overrideWithValue(
                  FakeAddressRepository([
                    testAddress(),
                    testAddress(id: 'a2', label: 'Work', isPrimary: false),
                  ]),
                ),
                scheduleRepositoryProvider.overrideWithValue(
                  FakeScheduleRepository(),
                ),
                orderRepositoryProvider.overrideWithValue(
                  FakeOrderRepository(),
                ),
                accountRepositoryProvider.overrideWithValue(accounts),
                notificationRepositoryProvider.overrideWithValue(
                  FakeNotificationRepository(),
                ),
                startup,
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final container = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold).first),
        );
        await tester.runAsync(() => container.read(sessionProvider.future));
        if (name == 'Delivery sheet') {
          container
              .read(scheduleChoiceProvider.notifier)
              .pickPickup(testSlot(testToday, TimeSlot.evening));
        }
        await tester.tap(find.text('Open'));
        await tester.pump(const Duration(milliseconds: 500));
        if (name.contains('account') ||
            name.contains('blocked') ||
            name == 'Log out sheet') {
          final row = name == 'Log out sheet' ? 'Log out' : 'Delete account';
          await tester.scrollUntilVisible(
            find.text(row),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(find.text(row));
          await tester.tap(find.text(row));
          await tester.pump(const Duration(milliseconds: 500));
          if (name == 'Delete blocked sheet') {
            final button = find.widgetWithText(FilledButton, 'Delete account');
            await tester.ensureVisible(button);
            await tester.pump(const Duration(milliseconds: 200));
            await tester.tap(button);
            await tester.pump(const Duration(milliseconds: 500));
            expect(find.text('Finish your orders first'), findsOneWidget);
          }
        }
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        await tester.pump(const Duration(milliseconds: 500));
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
              .asUint8List();
        });
        final slug = name.toLowerCase().replaceAll(' ', '-');
        await tester.runAsync(() async {
          await File(
            '${const String.fromEnvironment('AUDIT_CAPTURE_DIR', defaultValue: '../../docs/ui-ux-audit/screens')}/$slug-${brightness.name}.png',
          ).writeAsBytes(bytes!);
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }
  }
}

class _Offline extends Reachability {
  @override
  bool build() => false;
}

/// "Change pickup time confirm": choose Monday and open the confirmation, as a customer would.
Future<void> prepareReschedule(WidgetTester tester, String name) async {
  if (name != 'Change pickup time confirm') return;
  await tester.scrollUntilVisible(find.text('Mon'), 150, scrollable: find.byType(Scrollable).first);
  await tester.tap(find.text('Mon'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Review change'));
  await tester.pumpAndSettle();
}

/// The checkout scenarios that open a text field (the keyboard is reserved by [prepareCheckoutNote], not for the whole screen).
bool isCheckoutForm(String name) => name == 'Checkout note' || name == 'Checkout care note';

Future<void> prepareCheckoutNote(WidgetTester tester, String name) async {
  if (!isCheckoutForm(name)) return;
  // The care note and the pickup note each have a field; this is the one the scenario is about.
  final Finder field;
  if (name == 'Checkout care note') {
    field = find.descendant(
      of: find.byKey(const ValueKey('care-note-input')),
      matching: find.byType(TextField),
    );
  } else {
    final note = find.text('Note for your pickup (optional)');
    await tester.scrollUntilVisible(
      note.hitTestable(),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(note.hitTestable());
    await tester.pumpAndSettle();
    field = find.descendant(
      of: find.byKey(const PageStorageKey('pickup-note-input')),
      matching: find.byType(TextField),
    );
  }
  // Focus the input before reserving the keyboard inset, as on a device.
  // This also keeps the editing field alive when the list viewport shrinks.
  await tester.scrollUntilVisible(
    field,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.showKeyboard(field);
  await tester.pumpAndSettle();
  if (const bool.fromEnvironment('AUDIT_KEYBOARD')) {
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
}

class _AuditGoogleSession extends SessionController {
  @override
  Future<Session> build() async => const SignedIn(
    Profile(
      id: 'u1',
      name: 'Priya Sharma',
      email: 'priya@example.com',
      isComplete: true,
    ),
  );
}

class _AuditLogin extends LoginController {
  @override
  LoginState build() => const LoginState(
    phone: '9876543210',
    challenge: PhoneChallenge(phone: '9876543210', verificationId: 'audit'),
  );
}

// Compare heading directions on the same real screens, with identical body copy
// and controls. This opt-in override never changes the production theme.
TextStyle auditFont(String family, TextStyle style) {
  const direction = String.fromEnvironment('AUDIT_TYPE');
  if (direction.isNotEmpty && family == IdFont.display) {
    return style.copyWith(
      fontFamily: direction == 'a' ? 'Charis' : 'Junction',
      fontWeight: FontWeight.w700,
      fontFamilyFallback: ['Figtree', 'Roboto'],
    );
  }
  return style.copyWith(
    fontFamily: family,
    fontFamilyFallback: ['Figtree', 'Roboto'],
  );
}

Widget auditThemed(
  Widget child, {
  List<Override> overrides = const [],
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) => ProviderScope(
  retry: noAutomaticRetry,
  overrides: overrides,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(brightness, font: auditFont),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: child,
  ),
);
Widget auditRouter(
  GoRouter router, {
  List<Override> overrides = const [],
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) => ProviderScope(
  retry: noAutomaticRetry,
  overrides: overrides,
  child: MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(brightness, font: auditFont),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    routerConfig: router,
  ),
);

class _PendingNotifications extends FakeNotificationRepository {
  @override
  Future<NotificationPageDto> list({int page = 1, int pageSize = 20}) =>
      Completer<NotificationPageDto>().future;
}

class _PendingOrders extends FakeOrderRepository {
  @override
  Future<OrderPageDto> list(Scope scope, {int page = 1, int pageSize = 20}) =>
      Completer<OrderPageDto>().future;
}
