import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/core/api_enums.dart';
import 'package:irondost_customer/core/order_status.dart';
import 'package:irondost_customer/core/order_text.dart';
import 'package:irondost_customer/core/order_timeline.dart';
import 'package:irondost_customer/core/quantities.dart';
import 'package:irondost_customer/core/slots.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/basket/quote_bill.dart';
import 'package:irondost_customer/features/referral/referral.dart';

import '../helpers.dart';

void main() {
  group('known enum lists', () {
    test('knownOrderStatuses lists every known status in order and excludes unknowns', () {
      expect(knownOrderStatuses, hasLength(OrderStatusValue.values.length));
      expect(knownOrderStatuses.first, OrderStatus.pending);
      expect(knownOrderStatuses.last, OrderStatus.cancelled);
      expect(knownOrderStatuses.any((s) => s is OrderStatusUnknown), isFalse);
    });

    test('knownReferralErrors lists every known referral error in order and excludes unknowns', () {
      expect(knownReferralErrors, hasLength(QuoteDtoReferralErrorValue.values.length));
      expect(knownReferralErrors.first, QuoteDtoReferralError.referralNotFound);
      expect(knownReferralErrors.last, QuoteDtoReferralError.referralPhoneUsed);
      expect(knownReferralErrors.any((e) => e is QuoteDtoReferralErrorUnknown), isFalse);
    });
  });

  group('unknown server enum values keep fallback behaviour', () {
    test('unknown OrderStatus uses neutral fallback copy and timeline step 0', () {
      final unknown = OrderStatus.fromJson('FUTURE_STAGE');
      expect(unknown, isA<OrderStatusUnknown>());
      expect(unknown.toJson(), 'FUTURE_STAGE');
      expect(unknown.customerLabel, 'Updating');
      expect(unknown.tone, StatusTone.neutral);
      expect(unknown.timelineStep, 0);
      expect(nowLine(testOrder(status: unknown)), isNotEmpty);
      expect(canPayNow(testOrder(status: unknown)), isTrue);
    });

    test('unknown ItemUnit, TimeSlot, RefundMethod and RefundStatus use fallback labels', () {
      final unit = ItemUnit.fromJson('BUNDLE');
      expect(unitRateLabel(unit), 'per unit');
      expect(quantitySummary([(unit, 2)]), '2 units');
      expect(slotName(TimeSlot.fromJson('NIGHT')), 'Slot');
      expect(refundMethod(RefundMethod.fromJson('WALLET')), isNotEmpty);
      expect(refundState(RefundStatus.fromJson('QUEUED')), isNotEmpty);
    });

    test('empty error sentinels mean none while unknown server codes show fallback copy', () {
      expect(promoErrorText(null), isNull);
      expect(promoErrorText(noPromoError), isNull);
      expect(promoErrorText(QuoteDtoPromoError.fromJson('PROMO_FUTURE')), isNotEmpty);

      expect(referralErrorText(null), isNull);
      expect(referralErrorText(noReferralError), isNull);
      expect(referralErrorText(QuoteDtoReferralError.fromJson('REFERRAL_FUTURE')), isNotEmpty);

      const cleanQuote = QuoteDto(
        lines: [],
        subtotalPaise: 10000,
        discountPaise: 0,
        deliveryFeePaise: 0,
        expressFeePaise: 0,
        expressAvailable: true,
        totalPaise: 10000,
        freeTravelShortfallPaise: null,
        promoCode: null,
        promoError: noPromoError,
        promoShortfallPaise: null,
        minOrderShortfallPaise: null,
        canPlaceOrder: true,
        referralApplied: false,
        referralError: noReferralError,
      );
      expect(referralNote(cleanQuote, 'FRIEND1'), isNotNull);
    });
  });

  group('normalizeApiJson', () {
    test('normalises null app-versions and nullable enum wire fields without mutating clean payloads', () {
      expect(normalizeApiJson('/v1/app-versions', null), <String, Object?>{});
      const versionMap = <String, Object?>{'minVersion': '1.0.0'};
      expect(identical(normalizeApiJson('/v1/app-versions', versionMap), versionMap), isTrue);

      final slots = normalizeApiJson('/v1/schedule/pickup-slots?days=7', const [
        {'slot': 'MORNING', 'reason': null},
        {'slot': 'NOON', 'reason': 'FULL'},
      ])! as List<Object?>;
      expect((slots[0]! as Map<String, Object?>)['reason'], '');
      expect((slots[1]! as Map<String, Object?>)['reason'], 'FULL');

      final area = normalizeApiJson('/v1/service-area/check', const {'serviceable': true, 'reason': null})!
          as Map<String, Object?>;
      expect(area['reason'], '');

      final addresses = normalizeApiJson('/v1/me/addresses', const [
        {'id': 'a1', 'notServiceableReason': null},
      ])! as List<Object?>;
      expect((addresses.single! as Map<String, Object?>)['notServiceableReason'], '');
      final created = normalizeApiJson('/v1/me/addresses/a1', const {'id': 'a1', 'notServiceableReason': null})!
          as Map<String, Object?>;
      expect(created['notServiceableReason'], '');

      final quote = normalizeApiJson('/v1/orders/quote', const {'promoError': null, 'referralError': null})!
          as Map<String, Object?>;
      expect(quote['promoError'], '');
      expect(quote['referralError'], '');

      final page = normalizeApiJson('/v1/orders', const {
        'page': 1,
        'items': [
          {
            'id': 'o-1',
            'events': [
              {'fromStatus': null, 'toStatus': 'PENDING', 'actorRole': null, 'note': null, 'createdAt': '2026-10-03T12:00:00Z'},
            ],
          },
          {'id': 'o-2'},
        ],
      })! as Map<String, Object?>;
      final events = (((page['items']! as List<Object?>).first! as Map<String, Object?>)['events']! as List<Object?>);
      final event = OrderEventDto.fromJson(events.single! as Map<String, Object?>);
      expect(event.fromStatus, noOrderStatus);
      expect(event.actorRole, noActorRole);

      const untouched = <String, Object?>{'appName': 'IronDost'};
      expect(identical(normalizeApiJson('/v1/config', untouched), untouched), isTrue);
      expect(normalizeApiJson('/v1/orders/o-1', 'raw'), 'raw');
      expect(normalizeApiJson('/v1/service-area/check', 'raw'), 'raw');
    });
  });
}
