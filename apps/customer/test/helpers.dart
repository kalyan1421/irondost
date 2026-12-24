import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/l10n/l10n.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/account/account_repository.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/analytics/analytics.dart';
import 'package:irondost_customer/features/addresses/location_service.dart';
import 'package:irondost_customer/features/addresses/place.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/offers/promotions.dart';
import 'package:irondost_customer/features/home/banners.dart';
import 'package:irondost_customer/features/notifications/notifications.dart';
import 'package:irondost_customer/features/orders/dues.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/payment/payment.dart';
import 'package:irondost_customer/features/payment/payment_repository.dart';
import 'package:irondost_customer/features/payment/razorpay_checkout.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/schedule/schedule_screen.dart' show ScheduleSection;
import 'package:shared_preferences/shared_preferences.dart';

/// Wraps [child] in the IronDost theme (no font downloads) and a ProviderScope.
/// [locale] is the app's language: English unless a test asks for Telugu (`Locale('te', 'IN')`).
Widget themed(Widget child, {List<Override> overrides = const [], Brightness brightness = Brightness.light, double textScale = 1, Locale locale = english}) => ProviderScope(
      retry: noAutomaticRetry,
      overrides: overrides,
      child: MaterialApp(
        theme: buildTheme(brightness, font: plainFont),
        builder: _scaled(textScale),
        home: child,
        locale: locale,
        supportedLocales: supportedAppLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    );

const english = Locale('en', 'IN');
const telugu = Locale('te', 'IN');

/// Makes the app's text [scale] times larger, as the phone's accessibility setting does, and keeps [appStrings] in
/// the test's language.
TransitionBuilder _scaled(double scale) => (context, child) => LocaleSync(
      child: MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    );

/// Like [themed] but with a real router, for screens that navigate. Each of [pages] is a path shown as plain text
/// (its path), so a test can see where it ended up. [home] is the route the test starts on.
GoRouter testRouter(Map<String, Widget Function()> screens, {required String initial, Object? initialExtra}) => GoRouter(
      initialLocation: initial,
      initialExtra: initialExtra,
      routes: [for (final e in screens.entries) GoRoute(path: e.key, builder: (_, _) => e.value())],
    );

Widget themedRouter(GoRouter router, {List<Override> overrides = const [], Brightness brightness = Brightness.light, double textScale = 1, Locale locale = english}) => ProviderScope(
      retry: noAutomaticRetry,
      overrides: overrides,
      child: routedApp(router, brightness: brightness, textScale: textScale, locale: locale),
    );

/// The app around [router] without a ProviderScope, for a test whose router comes from a provider.
Widget routedApp(GoRouter router, {Brightness brightness = Brightness.light, double textScale = 1, Locale locale = english}) => MaterialApp.router(
      theme: buildTheme(brightness, font: plainFont),
      builder: _scaled(textScale),
      routerConfig: router,
      locale: locale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );

/// An [AuthRepository] whose answers the test controls.
class FakeAuth implements AuthRepository {
  bool signedIn = false;
  AuthFailure? sendFailure;
  AuthFailure? confirmFailure;
  AuthFailure? googleFailure;
  AuthFailure? appleFailure;
  AuthFailure? revokeAppleFailure;
  Completer<void>? googleHold;
  Completer<void>? appleHold;
  void Function()? onRevokeApple;
  final sentTo = <String>[];
  int googleSignIns = 0;
  int appleSignIns = 0;
  int appleRevokes = 0;

  @override
  Future<bool> hasCredentials() async => signedIn;

  @override
  Future<String?> token({bool forceRefresh = false}) async => signedIn ? 'test-token' : null;

  @override
  Future<PhoneChallenge> sendCode(String phone, {PhoneChallenge? resendOf, void Function()? onAutoVerified}) async {
    sentTo.add(phone);
    if (sendFailure != null) throw sendFailure!;
    return PhoneChallenge(phone: phone, verificationId: 'v-${sentTo.length}');
  }

  @override
  Future<void> confirmCode(PhoneChallenge challenge, String code) async {
    if (confirmFailure != null) throw confirmFailure!;
    signedIn = true;
  }

  @override
  Future<void> signInWithGoogle() async {
    googleSignIns++;
    if (googleHold != null) await googleHold!.future;
    if (googleFailure != null) throw googleFailure!;
    signedIn = true;
  }

  @override
  Future<void> signInWithApple() async {
    appleSignIns++;
    if (appleHold != null) await appleHold!.future;
    if (appleFailure != null) throw appleFailure!;
    signedIn = true;
  }

  @override
  Future<void> revokeAppleIfNeeded() async {
    appleRevokes++;
    onRevokeApple?.call();
    if (revokeAppleFailure != null) throw revokeAppleFailure!;
  }

  @override
  Future<void> signOut() async => signedIn = false;
}

// ── Addresses ──────────────────────────────────────────────────────────────

AddressDto testAddress({
  String id = 'a1',
  String label = 'Home',
  bool isPrimary = true,
  bool serviceable = true,
  String street = 'Road No. 12',
  String area = 'Banjara Hills',
}) =>
    AddressDto(
      id: id,
      label: label,
      houseNo: '302',
      building: 'Sai Residency',
      street: street,
      area: area,
      landmark: null,
      city: 'Hyderabad',
      state: 'Telangana',
      pincode: '500034',
      latitude: 17.4126,
      longitude: 78.4482,
      isPrimary: isPrimary,
      formatted: '302, Sai Residency, $street, $area, Hyderabad 500034',
      serviceable: serviceable,
      notServiceableReason: serviceable ? null : NotServiceableReason.outsideRadius,
    );

/// An [AddressRepository] that keeps addresses in memory and answers the area check as told.
class FakeAddressRepository implements AddressRepository {
  FakeAddressRepository([List<AddressDto>? initial]) : addresses = [...?initial];

  final List<AddressDto> addresses;
  final created = <CreateAddressDto>[];
  final updated = <String, UpdateAddressDto>{};
  final removed = <String>[];
  bool areaServiceable = true;
  bool areaFails = false;

  /// Keeps [checkArea] waiting while set.
  Completer<void>? holdArea;
  final checked = <Place>[];

  /// Thrown by [list] while set.
  ApiFailure? listFailure;

  @override
  Future<List<AddressDto>> list() async {
    if (listFailure != null) throw listFailure!;
    return [...addresses];
  }

  @override
  Future<AddressDto> create(CreateAddressDto dto) async {
    created.add(dto);
    final saved = testAddress(id: 'new-${created.length}', label: dto.label, isPrimary: dto.isPrimary, street: dto.street, area: dto.area ?? '');
    addresses.add(saved);
    return saved;
  }

  @override
  Future<AddressDto> update(String id, UpdateAddressDto dto) async {
    updated[id] = dto;
    return addresses.firstWhere((a) => a.id == id);
  }

  @override
  Future<void> remove(String id) async {
    removed.add(id);
    addresses.removeWhere((a) => a.id == id);
  }

  @override
  Future<ServiceAreaCheckDto> checkArea(Place place) async {
    checked.add(place);
    if (holdArea != null) await holdArea!.future;
    if (areaFails) throw const ApiFailure(ApiFailureKind.offline);
    return ServiceAreaCheckDto(
      serviceable: areaServiceable,
      reason: areaServiceable ? null : NotServiceableReason.outsideRadius,
      distanceKm: areaServiceable ? 4.8 : 15.9,
    );
  }
}

/// A [LocationService] whose answers the test controls.
class FakeLocation implements LocationService {
  LocationAccess access = LocationAccess.granted;
  Place? here = const Place(latitude: 17.4126, longitude: 78.4482, street: 'Road No. 12', area: 'Banjara Hills', city: 'Hyderabad', state: 'Telangana', pincode: '500034');
  final reversed = <(double, double)>[];
  List<Place> searchResults = const [];
  Completer<Place?>? holdReverse;
  Completer<LocationAccess>? holdAccess;

  /// Whether each [currentPlace] call was quiet (no pop-up of the phone's own).
  final quietly = <bool>[];
  Completer<Place?>? holdHere;

  /// Thrown by every call while set, as when the phone's location service is broken.
  Exception? failure;

  @override
  Future<LocationAccess> requestAccess() async {
    if (failure != null) throw failure!;
    return holdAccess != null ? holdAccess!.future : access;
  }

  @override
  Future<Place?> currentPlace({bool quiet = false}) async {
    quietly.add(quiet);
    return holdHere != null ? holdHere!.future : here;
  }

  @override
  Future<Place?> reverse(double latitude, double longitude) async {
    reversed.add((latitude, longitude));
    if (failure != null) throw failure!;
    if (holdReverse != null) return holdReverse!.future;
    return Place(latitude: latitude, longitude: longitude, street: 'Street at $latitude', city: 'Hyderabad', state: 'Telangana', pincode: '500034');
  }

  @override
  Future<List<Place>> search(String query) async => searchResults;

  @override
  Future<void> openSettings(LocationAccess access) async {}
}

/// A signed-in session, so providers that need one (addresses) work without the API.
class SignedInSession extends SessionController {
  @override
  Future<Session> build() async => const SignedIn(Profile(id: 'u1', phone: '+919876543210', phoneVerified: true, name: 'Priya Sharma', isComplete: true));
}

// ── Catalogue and basket ───────────────────────────────────────────────────

CatalogItemDto testItem(String id, String name, int paise, {String categoryId = 'ironing', num sortOrder = 0, bool isActive = true, int? offerPaise, ItemUnit unit = ItemUnit.piece}) =>
    CatalogItemDto(
      id: id,
      categoryId: categoryId,
      name: name,
      description: null,
      unit: unit,
      pricePaise: paise,
      offerPricePaise: offerPaise,
      effectivePricePaise: offerPaise ?? paise,
      imageUrl: null,
      sortOrder: sortOrder,
      isActive: isActive,
    );

CatalogCategoryDto testCategory(
  String id,
  String name,
  List<CatalogItemDto> items, {
  num sortOrder = 0,
  bool isActive = true,
  num turnaroundHours = 20,
  bool expressAllowed = false,
}) =>
    CatalogCategoryDto(
      id: id,
      name: name,
      slug: id,
      imageUrl: null,
      sortOrder: sortOrder,
      isActive: isActive,
      turnaroundHours: turnaroundHours,
      customTurnaroundHours: null,
      expressAllowed: expressAllowed,
      items: items,
    );

/// Ironing (shirt, trousers, saree) and Wash & iron (shirt), priced like the seed data.
List<CatalogCategoryDto> testCatalog() => [
      testCategory('ironing', 'Ironing', [
        testItem('shirt', 'Shirt / T-shirt', 1500),
        testItem('trousers', 'Trousers / Jeans', 1500, sortOrder: 1),
        testItem('saree', 'Saree', 5000, sortOrder: 2),
      ]),
      testCategory('wash-and-iron', 'Wash & iron', [
        testItem('wash-shirt', 'Shirt / T-shirt', 3500, categoryId: 'wash-and-iron'),
      ], sortOrder: 1),
    ];

/// Overrides for anything that touches the basket: saved basket in preferences, a price list, a signed-in customer.
/// [load], when given, replaces the price list fetch (to fail it, say). [quotes] answers basket quotes.
Future<List<Override>> basketOverrides({
  Map<String, Object> saved = const {},
  List<CatalogCategoryDto>? catalog,
  Future<List<CatalogCategoryDto>> Function()? load,
  QuoteRepository? quotes,
  List<PromotionDto> promotions = const [],
  List<BannerDto> banners = const [],
  SessionController Function()? session,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    catalogProvider.overrideWith((ref) => load != null ? load() : Future.value(catalog ?? testCatalog())),
    sessionProvider.overrideWith(session ?? SignedInSession.new),
    quoteRepositoryProvider.overrideWithValue(quotes ?? FakeQuoteRepository()),
    promotionsProvider.overrideWith((ref) async => promotions),
    bannersProvider.overrideWith((ref) async => banners),
  ];
}

/// Prices baskets from [testCatalog] the way the API does: promo codes, a minimum order and a delivery fee.
///
/// Codes: `WELCOME20` 20% off (min ₹100), `EXPIRED`, `USEDUP`, `BIG` (min ₹500). Anything else is not found.
/// Friend's codes: `FRIEND1` ₹50 off from ₹200 (unless a promo code applies), `MINE` is the customer's own, `LATE`
/// comes after a first order. Anything else is not found.
class FakeQuoteRepository implements QuoteRepository {
  final calls = <(List<OrderLineInput>, String?)>[];
  final referralCodes = <String?>[];

  /// Whether each quote asked for Express. Express is 50% of the items, at least ₹30.
  final expressAsked = <bool>[];
  int minOrderPaise = 0;

  /// The flat travel charge, and the items total (before any coupon) from which it is free; null = always charged.
  int deliveryFeePaise = 0;
  int? freeTravelFromPaise;
  ApiFailure? failure;

  @override
  Future<QuoteDto> quote(List<OrderLineInput> items, String? promoCode, {String? referralCode, bool express = false}) async {
    calls.add((items, promoCode));
    referralCodes.add(referralCode);
    expressAsked.add(express);
    if (failure != null) throw failure!;
    final prices = {for (final c in testCatalog()) for (final i in c.items) i.id: i};
    final lines = [
      for (final line in items)
        QuoteLineDto(
          catalogItemId: line.catalogItemId,
          name: prices[line.catalogItemId]!.name,
          unit: ItemUnit.piece,
          unitPricePaise: prices[line.catalogItemId]!.effectivePricePaise,
          quantity: line.quantity,
          lineTotalPaise: prices[line.catalogItemId]!.effectivePricePaise * line.quantity,
        ),
    ];
    final subtotal = lines.fold<int>(0, (a, l) => a + l.lineTotalPaise.toInt());

    QuoteDtoPromoError? error;
    num? promoShortfall;
    var discount = 0;
    String? applied;
    if (promoCode != null) {
      final min = switch (promoCode) {
        'WELCOME20' => 10000,
        'BIG' => 50000,
        _ => 0,
      };
      if (promoCode == 'EXPIRED') {
        error = QuoteDtoPromoError.promoExpired;
      } else if (promoCode == 'USEDUP') {
        error = QuoteDtoPromoError.promoLimitReached;
      } else if (promoCode != 'WELCOME20' && promoCode != 'BIG') {
        error = QuoteDtoPromoError.promoNotFound;
      } else if (subtotal < min) {
        error = QuoteDtoPromoError.promoMinOrder;
        promoShortfall = min - subtotal;
      } else {
        applied = promoCode;
        discount = promoCode == 'WELCOME20' ? subtotal ~/ 5 : subtotal ~/ 10;
      }
    }
    var referralApplied = false;
    QuoteDtoReferralError? referralError;
    if (referralCode != null) {
      referralError = switch (referralCode) {
        'FRIEND1' => null,
        'MINE' => QuoteDtoReferralError.referralSelf,
        'LATE' => QuoteDtoReferralError.referralNotFirstOrder,
        _ => QuoteDtoReferralError.referralNotFound,
      };
      if (referralError == null && applied == null && subtotal >= 20000) {
        referralApplied = true;
        discount = 5000;
      }
    }
    final shortfall = subtotal < minOrderPaise ? minOrderPaise - subtotal : null;
    final free = freeTravelFromPaise != null && subtotal >= freeTravelFromPaise!;
    final travel = free ? 0 : deliveryFeePaise;
    final expressFee = express ? (subtotal * 50 / 100).round().clamp(3000, 1 << 31) : 0;
    return QuoteDto(
      lines: lines,
      subtotalPaise: subtotal,
      discountPaise: discount,
      deliveryFeePaise: travel,
      freeTravelShortfallPaise: freeTravelFromPaise != null && travel > 0 ? freeTravelFromPaise! - subtotal : null,
      expressFeePaise: expressFee,
      expressAvailable: true,
      totalPaise: subtotal - discount + travel + expressFee,
      promoCode: applied,
      promoError: error,
      promoShortfallPaise: promoShortfall,
      minOrderShortfallPaise: shortfall,
      canPlaceOrder: shortfall == null && (promoCode == null || error == null),
      referralApplied: referralApplied,
      referralError: referralError,
    );
  }
}

PromotionDto testPromo(
  String code,
  String title, {
  int minOrderPaise = 0,
  int? maxDiscountPaise,
  DiscountType type = DiscountType.percent,
  num value = 20,
  int? limit,
  String? description,
  DateTime? validTo,
}) =>
    PromotionDto(
      id: 'p-$code',
      code: code,
      title: title,
      description: description,
      discountType: type,
      discountValue: value,
      minOrderPaise: minOrderPaise,
      maxDiscountPaise: maxDiscountPaise,
      perCustomerLimit: limit,
      maxRedemptions: null,
      redemptions: 0,
      remainingRedemptions: null,
      validFrom: DateTime(2026, 1, 1),
      validTo: validTo ?? DateTime(DateTime.now().year, 12, 31), // this year's, so the year is never shown
      imageUrl: null,
      isActive: true,
      kind: PromotionKind.public,
      isPersonal: false,
    );

// ── Schedule ───────────────────────────────────────────────────────────────

/// One window, with its IST hours turned into the UTC instants the API sends.
SlotOptionDto testSlot(String date, TimeSlot slot, {bool available = true, SlotUnavailableReason? reason}) {
  final (startHour, endHour, label) = switch (slot) {
    TimeSlot.morning => (7, 11, '07:00–11:00'),
    TimeSlot.noon => (11, 16, '11:00–16:00'),
    _ => (16, 20, '16:00–20:00'),
  };
  DateTime at(int hour) {
    final d = DateTime.parse(date);
    return DateTime.utc(d.year, d.month, d.day, hour).subtract(const Duration(hours: 5, minutes: 30));
  }

  return SlotOptionDto(date: date, slot: slot, label: label, startsAt: at(startHour), endsAt: at(endHour), available: available, reason: reason);
}

/// Saturday 3 Oct 2026, 6:30 pm in India: this morning's and noon's windows are over.
const testToday = '2026-10-03';
const testDays = ['2026-10-03', '2026-10-04', '2026-10-05', '2026-10-06', '2026-10-07'];

/// Pickup windows for [testDays]; the API's rules for delivery (20 hours after the pickup ends).
class FakeScheduleRepository implements ScheduleRepository {
  /// [days] replaces [testDays] (a test that must not depend on the date it runs on gives days from the real today).
  FakeScheduleRepository({Set<SlotKey>? closed, Set<SlotKey>? full, bool todayOver = true, List<String>? days})
      : days = days ?? testDays,
        full = full ?? {},
        closed = closed ??
            {
              if (todayOver) (date: testToday, slot: TimeSlot.morning),
              if (todayOver) (date: testToday, slot: TimeSlot.noon),
            };

  final List<String> days;

  /// Pickup windows that are not open.
  final Set<SlotKey> closed;

  /// Open windows with no place left: the API says `available: false` with the reason `FULL`.
  final Set<SlotKey> full;
  ApiFailure? pickupFailure;
  ApiFailure? deliveryFailure;
  final deliveryAsked = <SlotKey>[];
  int pickupAsked = 0;

  static const _order = [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening];

  @override
  Future<List<SlotOptionDto>> pickupSlots() async {
    pickupAsked++;
    if (pickupFailure != null) throw pickupFailure!;
    return [
      for (final d in days)
        for (final s in _order)
          testSlot(
            d,
            s,
            available: !closed.contains((date: d, slot: s)) && !full.contains((date: d, slot: s)),
            reason: full.contains((date: d, slot: s)) && !closed.contains((date: d, slot: s)) ? SlotUnavailableReason.full : null,
          ),
    ];
  }

  /// Turnaround per category id; a basket's is its slowest, 20 hours when none is known.
  final categoryHours = <String, int>{};
  final deliveryCategories = <List<String>>[];

  /// The turnaround [orderDeliverySlots] uses, as an order's snapshot.
  int orderHours = 20;
  final orderDeliveryAsked = <(String, SlotKey)>[];

  /// Whether each delivery request was for Express; Express windows start [expressHours] after pickup.
  final deliveryExpress = <bool>[];
  int expressHours = 24;

  @override
  Future<List<SlotOptionDto>> deliverySlots(String pickupDate, TimeSlot pickupSlot, {List<String> categoryIds = const [], bool express = false}) async {
    deliveryAsked.add((date: pickupDate, slot: pickupSlot));
    deliveryCategories.add(categoryIds);
    deliveryExpress.add(express);
    if (deliveryFailure != null) throw deliveryFailure!;
    final hours = express ? expressHours : [for (final id in categoryIds) ?categoryHours[id]].fold(20, (a, b) => a > b ? a : b);
    return _after(pickupDate, pickupSlot, hours);
  }

  @override
  Future<List<SlotOptionDto>> orderDeliverySlots(String orderId, String pickupDate, TimeSlot pickupSlot) async {
    deliveryAsked.add((date: pickupDate, slot: pickupSlot));
    orderDeliveryAsked.add((orderId, (date: pickupDate, slot: pickupSlot)));
    if (deliveryFailure != null) throw deliveryFailure!;
    return _after(pickupDate, pickupSlot, orderHours);
  }

  List<SlotOptionDto> _after(String pickupDate, TimeSlot pickupSlot, int hours) {
    final earliest = testSlot(pickupDate, pickupSlot).endsAt.add(Duration(hours: hours));
    return [
      for (final d in days.where((d) => d.compareTo(pickupDate) >= 0))
        for (final s in _order) testSlot(d, s, available: !testSlot(d, s).startsAt.isBefore(earliest)),
    ];
  }
}

// ── Orders ─────────────────────────────────────────────────────────────────

OrderDto testOrder({
  OrderStatus status = OrderStatus.pending,
  DateTime? pickedUpAt,
  DateTime? deliveredAt,
  DateTime? cancelledAt,
  int refundedPaise = 0,
  PersonRefDto? pickupDriver,
  PersonRefDto? deliveryDriver,
  DateTime? dispatchFailedAt,
  List<OrderEventDto>? events,
  List<OrderPaymentDto>? payments,
  List<OrderAdjustmentDto>? adjustments,
  List<RefundDto>? refunds,
  String id = 'o-1',
  String number = 'ID001046',
  PaymentMethod method = PaymentMethod.cod,
  PaymentStatus paymentStatus = PaymentStatus.unpaid,
  int totalPaise = 24800,
  int paidPaise = 0,
  String pickupDate = testToday,
  String pickupLabel = '16:00–20:00',
  String deliveryDate = '2026-10-04',
  String deliveryLabel = '16:00–20:00',
  int pieces = 17,
  TimeSlot pickupSlot = TimeSlot.evening,
  TimeSlot deliverySlot = TimeSlot.evening,
  int rescheduleCount = 0,
  int deliveryFeePaise = 0,
  bool travelChargeKept = false,
  String? careNote,
  List<String> carePhotoUrls = const [],

  /// Off unless a test asks: most screens do not care, and the "Change pickup time" row would change their layout.
  bool canReschedule = false,
  OrderRatingDto? rating,
  bool canRate = false,
  OrderIntakeDto? intake,
  OrderDeliveryDto? delivery,
  int? turnaroundHours,
  bool isExpress = false,
  int expressFeePaise = 0,
  String? deliveryCode,
  DueState dueState = DueState.none,
  bool awaitingPayment = false,
}) =>
    OrderDto(
      awaitingPayment: awaitingPayment,
      id: id,
      orderNumber: number,
      revision: 0,
      adjustments: adjustments,
      status: status,
      source: OrderSource.customerApp,
      instructions: null,
      careNote: careNote,
      carePhotoUrls: carePhotoUrls,
      pickupDate: pickupDate,
      pickupSlot: pickupSlot,
      pickupSlotLabel: pickupLabel,
      deliveryDate: deliveryDate,
      deliverySlot: deliverySlot,
      deliverySlotLabel: deliveryLabel,
      pickupAddress: _orderAddress,
      deliveryAddress: _orderAddress,
      items: [
        OrderItemDto(id: 'i1', catalogItemId: 'shirt', name: 'Shirt / T-shirt', unit: ItemUnit.piece, unitPricePaise: 1500, quantity: pieces, lineTotalPaise: 1500 * pieces),
      ],
      subtotalPaise: totalPaise - deliveryFeePaise - expressFeePaise,
      discountPaise: 0,
      deliveryFeePaise: deliveryFeePaise,
      isExpress: isExpress,
      expressFeePaise: expressFeePaise,
      travelChargeKept: travelChargeKept,
      totalPaise: totalPaise,
      paidPaise: paidPaise,
      refundedPaise: refundedPaise,
      payments: payments ?? [if (paidPaise > 0) OrderPaymentDto(
        id: 'payment-1', provider: method == PaymentMethod.cod && status == OrderStatus.delivered ? PaymentProvider.cash : PaymentProvider.razorpay,
        amountPaise: paidPaise, reference: 'pay_test', capturedAt: DateTime.utc(2026, 10, 3, 12),
      )],
      refunds: refunds ?? [if (refundedPaise > 0) RefundDto(id: 'refund-1', amountPaise: refundedPaise,
        method: RefundMethod.razorpay, status: RefundStatus.processed, note: 'Order cancelled',
        createdAt: DateTime.utc(2026, 10, 3, 12), processedAt: DateTime.utc(2026, 10, 4, 12), failureReason: null)],
      amountDuePaise: totalPaise - paidPaise,
      promoCode: null,
      paymentMethod: method,
      paymentStatus: paymentStatus,
      customer: null,
      pickupDriver: pickupDriver,
      deliveryDriver: deliveryDriver,
      allowedNextStatuses: const [],
      dispatchFailedAt: dispatchFailedAt,
      cancelReason: null,
      pickedUpAt: pickedUpAt,
      deliveredAt: deliveredAt,
      cancelledAt: cancelledAt,
      rescheduleCount: rescheduleCount,
      reschedulesRemaining: (2 - rescheduleCount).clamp(0, 2),
      canReschedule: canReschedule,
      referralCode: null,
      turnaroundHours: turnaroundHours,
      rating: rating,
      canRate: canRate,
      intake: intake,
      delivery: delivery,
      deliveryCode: deliveryCode,
      dueState: dueState,
      events: events,
      createdAt: DateTime.utc(2026, 10, 3, 12),
      updatedAt: DateTime.utc(2026, 10, 3, 12),
    );

const _orderAddress = OrderAddressDto(
  label: 'Home',
  formatted: '302, Sai Residency, Road No. 12, Banjara Hills, Hyderabad 500034',
  houseNo: '302',
  building: 'Sai Residency',
  street: 'Road No. 12',
  area: 'Banjara Hills',
  landmark: null,
  city: 'Hyderabad',
  state: 'Telangana',
  pincode: '500034',
  latitude: 17.4126,
  longitude: 78.4482,
  contactName: 'Priya Sharma',
  contactPhone: '+919876543210',
);

/// An [OrderRepository] that "places" orders from the request, remembering what it was sent.
/// Failures queued in [failures] are thrown one per call.
class FakeOrderRepository implements OrderRepository {
  final placed = <(PlaceOrderDto, String)>[];
  final failures = <Object>[];
  final orders = <String, OrderDto>{};
  Completer<void>? hold;

  @override
  Future<OrderDto> place(PlaceOrderDto dto, {required String idempotencyKey}) async {
    placed.add((dto, idempotencyKey));
    if (hold != null) await hold!.future;
    if (failures.isNotEmpty) throw failures.removeAt(0);
    // Same key, same order: what the API's idempotency does.
    final prior = placed.indexWhere((p) => p.$2 == idempotencyKey);
    final order = testOrder(
      id: 'o-${prior + 1}',
      method: dto.paymentMethod,
      pickupDate: dto.pickupDate,
      deliveryDate: dto.deliveryDate,
      pieces: dto.items.fold(0, (a, i) => a + i.quantity.toInt()),
      careNote: dto.careNote,
      carePhotoUrls: dto.carePhotoUrls ?? const [],
      isExpress: dto.express,
      // As the API: an online order the app asks to hold is not placed until it is paid.
      awaitingPayment: dto.holdUntilPaid == true && dto.paymentMethod == PaymentMethod.online,
    );
    orders[order.id] = order;
    return order;
  }

  /// Runs on every [get], before it answers: a way for a test to change the world between tries.
  void Function()? getHook;

  int getCount = 0;

  /// While set, [get] waits for it: a server that never answers.
  Completer<void>? getHold;

  @override
  Future<OrderDto> get(String id) async {
    getCount++;
    getHook?.call();
    if (getHold != null) await getHold!.future;
    if (getFailure != null) throw getFailure!;
    return orders[id] ?? testOrder(id: id);
  }

  /// Thrown by [get] while set.
  Object? getFailure;

  /// The customer's orders, newest first, as [list] serves them.
  final listed = <OrderDto>[];
  final listAsked = <(Scope, int)>[];
  ApiFailure? listFailure;

  @override
  Future<OrderPageDto> list(Scope scope, {int page = 1, int pageSize = 20}) async {
    listAsked.add((scope, page));
    if (listFailure != null) throw listFailure!;
    bool finished(OrderDto o) => o.status == OrderStatus.delivered || o.status == OrderStatus.cancelled;
    final pool = [for (final o in listed) if (scope == Scope.past ? finished(o) : !finished(o)) o];
    return OrderPageDto(items: pool.skip((page - 1) * pageSize).take(pageSize).toList(), page: page, pageSize: pageSize, total: pool.length);
  }
  final cancelled = <(String, String?)>[];
  ApiFailure? cancelFailure;

  /// While set, [cancel] waits for it: a way to close the sheet while the request is still running.
  Completer<void>? cancelHold;

  @override
  Future<OrderDto> cancel(String id, {String? reason}) async {
    if (cancelHold != null) await cancelHold!.future;
    if (cancelFailure != null) throw cancelFailure!;
    cancelled.add((id, reason));
    final before = orders[id] ?? testOrder(id: id);
    final order = testOrder(
      id: id,
      status: OrderStatus.cancelled,
      method: before.paymentMethod,
      paymentStatus: before.paymentStatus,
      paidPaise: before.paidPaise.toInt(),
      cancelledAt: DateTime.utc(2026, 10, 3, 9),
    );
    orders[id] = order;
    return order;
  }

  /// Every time change asked for: the order, what was sent and the Idempotency-Key.
  final rescheduled = <(String, RescheduleOrderDto, String)>[];

  /// Thrown one per call, before anything changes.
  final rescheduleFailures = <ApiFailure>[];
  Completer<void>? holdReschedule;

  @override
  Future<OrderDto> reschedule(String id, RescheduleOrderDto dto, {required String idempotencyKey}) async {
    rescheduled.add((id, dto, idempotencyKey));
    if (holdReschedule != null) await holdReschedule!.future;
    if (rescheduleFailures.isNotEmpty) throw rescheduleFailures.removeAt(0);
    final before = orders[id] ?? testOrder(id: id);
    // A partner who had accepted is released when the pickup moves, as the API does.
    final pickupMoved = dto.pickupDate != before.pickupDate || dto.pickupSlot != before.pickupSlot;
    final released = pickupMoved && before.status == OrderStatus.pickupAssigned;
    final count = before.rescheduleCount.toInt() + 1;
    const labels = {TimeSlot.morning: '07:00–11:00', TimeSlot.noon: '11:00–16:00', TimeSlot.evening: '16:00–20:00'};
    final order = testOrder(
      id: id,
      number: before.orderNumber,
      status: released ? OrderStatus.pending : before.status,
      pickupDriver: released ? null : before.pickupDriver,
      method: before.paymentMethod,
      paymentStatus: before.paymentStatus,
      totalPaise: before.totalPaise.toInt(),
      paidPaise: before.paidPaise.toInt(),
      pieces: before.items.fold(0, (a, i) => a + i.quantity.toInt()),
      pickupDate: dto.pickupDate,
      pickupSlot: dto.pickupSlot,
      pickupLabel: labels[dto.pickupSlot]!,
      deliveryDate: dto.deliveryDate,
      deliverySlot: dto.deliverySlot,
      deliveryLabel: labels[dto.deliverySlot]!,
      rescheduleCount: count,
      canReschedule: count < 2,
    );
    orders[id] = order;
    return order;
  }

  final switchedToCash = <String>[];
  Object? payOnDeliveryFailure;

  @override
  Future<OrderDto> payOnDelivery(String id) async {
    if (payOnDeliveryFailure != null) throw payOnDeliveryFailure!;
    switchedToCash.add(id);
    final order = testOrder(id: id, method: PaymentMethod.cod);
    orders[id] = order;
    return order;
  }

  final abandoned = <String>[];
  Object? abandonFailure;

  @override
  Future<void> abandonPayment(String id) async {
    if (abandonFailure != null) throw abandonFailure!;
    abandoned.add(id);
  }
}

// ── Payments ───────────────────────────────────────────────────────────────

/// The API's Razorpay endpoints. A verified payment marks the order paid in [orders], as the server would.
class FakePaymentRepository implements PaymentRepository {
  FakePaymentRepository(this.orders);

  final FakeOrderRepository orders;
  final started = <String>[];
  final verified = <({String orderId, String paymentId, String signature})>[];
  final startFailures = <Object>[];
  Object? verifyFailure;

  /// While set, [verify] waits for it: a server that never answers.
  Completer<void>? verifyHold;

  @override
  Future<CheckoutParamsDto> start(String orderId) async {
    started.add(orderId);
    if (startFailures.isNotEmpty) throw startFailures.removeAt(0);
    final order = orders.orders[orderId] ?? testOrder(id: orderId, method: PaymentMethod.online);
    return CheckoutParamsDto(
      keyId: 'rzp_test_key',
      razorpayOrderId: 'order_$orderId',
      amountPaise: order.amountDuePaise,
      currency: CheckoutParamsDtoCurrency.inr,
      orderNumber: order.orderNumber,
      prefill: const CheckoutPrefillDto(name: 'Priya Sharma', contact: '+919876543210', email: null),
    );
  }

  @override
  Future<PaymentStatusDto> verify({required String razorpayOrderId, required String razorpayPaymentId, required String razorpaySignature}) async {
    verified.add((orderId: razorpayOrderId, paymentId: razorpayPaymentId, signature: razorpaySignature));
    if (verifyHold != null) await verifyHold!.future;
    if (verifyFailure != null) throw verifyFailure!;
    markPaid(razorpayOrderId.replaceFirst('order_', ''));
    return const PaymentStatusDto(paymentStatus: 'PAID');
  }

  /// What the server (or its webhook) does once a payment is captured.
  void markPaid(String orderId) {
    final order = orders.orders[orderId] ?? testOrder(id: orderId, method: PaymentMethod.online);
    orders.orders[orderId] = testOrder(
      id: orderId,
      method: order.paymentMethod,
      paymentStatus: PaymentStatus.paid,
      paidPaise: order.totalPaise.toInt(),
      totalPaise: order.totalPaise.toInt(),
    );
  }
}

/// Razorpay Checkout, answering from a script: one result per opening.
class FakeRazorpayCheckout implements RazorpayCheckout {
  FakeRazorpayCheckout([List<CheckoutResult>? results]) : results = [...?results];

  final List<CheckoutResult> results;
  final opened = <CheckoutParamsDto>[];
  Completer<void>? hold;

  /// Thrown by [open] while set: the SDK failing to open its window (a PlatformException, say).
  Object? openError;

  @override
  Future<CheckoutResult> open(CheckoutParamsDto params) async {
    opened.add(params);
    if (hold != null) await hold!.future;
    if (openError != null) throw openError!;
    return results.isEmpty ? const CheckoutCancelled() : results.removeAt(0);
  }
}

/// Polls instantly, so "wait for the webhook" tests run without waiting.
const instantPolling = PaymentPolling(attempts: 3, every: Duration.zero);

// ── Notifications ──────────────────────────────────────────────────────────

NotificationDto testNotification(String id, {String type = 'order_status', String title = 'Partner on the way', String body = 'Ravi is coming to collect order ID001046.', Object? data = const {'orderId': 'o-1', 'status': 'PICKUP_ASSIGNED'}, DateTime? readAt, DateTime? createdAt}) =>
    NotificationDto(id: id, type: type, title: title, body: body, data: data, readAt: readAt, createdAt: createdAt ?? DateTime.now().toUtc());

/// The inbox, newest first. [unread] is computed from what is in [inbox].
class FakeNotificationRepository implements NotificationRepository {
  final inbox = <NotificationDto>[];
  final listAsked = <int>[];
  final markedRead = <String>[];
  int markedAll = 0;
  ApiFailure? listFailure;
  ApiFailure? markFailure;

  @override
  Future<NotificationPageDto> list({int page = 1, int pageSize = 20}) async {
    listAsked.add(page);
    if (listFailure != null) throw listFailure!;
    return NotificationPageDto(
      items: inbox.skip((page - 1) * pageSize).take(pageSize).toList(),
      unread: inbox.where((n) => n.readAt == null).length,
      page: page,
      pageSize: pageSize,
      total: inbox.length,
    );
  }

  @override
  Future<void> markRead(String id) async {
    if (markFailure != null) throw markFailure!;
    markedRead.add(id);
  }

  @override
  Future<void> markAllRead() async {
    if (markFailure != null) throw markFailure!;
    markedAll++;
  }
}

// ── Account ────────────────────────────────────────────────────────────────

/// Deleting the account: succeeds, or fails as told.
class FakeAccountRepository implements AccountRepository {
  ApiFailure? failure;
  void Function()? onDelete;
  int deleted = 0;

  @override
  Future<void> deleteAccount() async {
    onDelete?.call();
    if (failure != null) throw failure!;
    deleted++;
  }
}

// ── Analytics ──────────────────────────────────────────────────────────────

/// Keeps every event and user property instead of sending them to Firebase.
class RecordingAnalytics implements AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  final properties = <String, String?>{};

  List<String> get names => [for (final e in events) e.$1];

  @override
  Future<void> log(String name, [Map<String, Object> params = const {}]) async => events.add((name, params));

  @override
  Future<void> setUserProperty(String name, String? value) async => properties[name] = value;
}


/// The pickup and delivery pickers on their own page, for tests of the picker (the basket embeds them in its list).
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.basketScreenWhen)),
        body: ListView(padding: const EdgeInsets.all(20), children: const [ScheduleSection()]),
      );
}

// ── Dues (pay after delivery) ──────────────────────────────────────────────

/// A [DuesRepository] with the dues the test sets. [failure] makes the call fail (the server is down).
class FakeDuesRepository implements DuesRepository {
  FakeDuesRepository([List<CustomerDueDto> items = const []]) : items = [...items];

  List<CustomerDueDto> items;
  ApiFailure? failure;
  int calls = 0;

  @override
  Future<CustomerDuesDto> mine() async {
    calls++;
    if (failure != null) throw failure!;
    return CustomerDuesDto(items: [...items], totalDuePaise: items.fold<num>(0, (a, d) => a + d.duePaise));
  }
}

CustomerDueDto testDue({String orderId = 'o-1', String number = 'ID001046', int duePaise = 24800}) =>
    CustomerDueDto(orderId: orderId, orderNumber: number, duePaise: duePaise, deliveredAt: DateTime.utc(2026, 10, 2, 12), waived: false);
