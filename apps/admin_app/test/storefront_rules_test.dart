import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/core/storefront_input.dart';
import 'package:irondost_admin/features/campaigns/campaigns_models.dart';
import 'package:irondost_admin/features/promotions/promotions_models.dart';

void main() {
  group('storefront_input money & numbers', () {
    test(
      'parseRupeesToPaise converts rupees cleanly with integer arithmetic',
      () {
        expect(parseRupeesToPaise('0'), 0);
        expect(parseRupeesToPaise('25'), 2500);
        expect(parseRupeesToPaise('25.5'), 2550);
        expect(parseRupeesToPaise('25.50'), 2550);
        expect(parseRupeesToPaise('19.99'), 1999);
        expect(parseRupeesToPaise('0.05'), 5);
        expect(parseRupeesToPaise(' 1,250.75 '), 125075);

        expect(parseRupeesToPaise(''), isNull);
        expect(parseRupeesToPaise('-10'), isNull);
        expect(parseRupeesToPaise('12.345'), isNull);
        expect(parseRupeesToPaise('abc'), isNull);
      },
    );

    test('formatPaiseForInput omits .00 for whole rupees and keeps paise', () {
      expect(formatPaiseForInput(0), '0');
      expect(formatPaiseForInput(1500), '15');
      expect(formatPaiseForInput(2550), '25.50');
      expect(formatPaiseForInput(1999), '19.99');
      expect(formatPaiseForInput(5), '0.05');
    });

    test('parseWholeNumber parses non-negative integers only', () {
      expect(parseWholeNumber('0'), 0);
      expect(parseWholeNumber('42'), 42);
      expect(parseWholeNumber(' 100 '), 100);
      expect(parseWholeNumber(''), isNull);
      expect(parseWholeNumber('-1'), isNull);
      expect(parseWholeNumber('12.5'), isNull);
    });
  });

  group('storefront_input slug, image URL, IST <-> UTC, and UUID', () {
    test('slugifyCategoryName matches web category-dialog rules', () {
      expect(slugifyCategoryName('Wash & Fold'), 'wash-and-fold');
      expect(slugifyCategoryName('  Steam Ironing! '), 'steam-ironing');
      expect(slugifyCategoryName('Men’s Ethnic Wear'), 'men-s-ethnic-wear');
    });

    test(
      'isValidAdminImageUrl accepts https:// and relative /uploads/ paths',
      () {
        expect(
          isValidAdminImageUrl('https://cdn.irondost.in/banner/1.webp'),
          isTrue,
        );
        expect(isValidAdminImageUrl('/uploads/catalog/1.webp'), isTrue);
        expect(
          isValidAdminImageUrl('http://cdn.irondost.in/banner/1.webp'),
          isFalse,
        );
        expect(isValidAdminImageUrl('//evil.example.com/1.webp'), isFalse);
        expect(isValidAdminImageUrl('javascript:alert(1)'), isFalse);
      },
    );

    test('parseIstDateTimeToUtc and formatUtcAsIstInput round-trip IST', () {
      final utc = parseIstDateTimeToUtc('2026-12-12 18:30');
      expect(utc, DateTime.utc(2026, 12, 12, 13, 0));
      expect(utc!.isUtc, isTrue);
      expect(formatUtcAsIstInput(utc), '2026-12-12 18:30');

      expect(
        parseIstDateTimeToUtc('2026-12-10T09:00'),
        DateTime.utc(2026, 12, 10, 3, 30),
      );
      expect(parseIstDateTimeToUtc('2026-02-30 10:00'), isNull);
      expect(parseIstDateTimeToUtc('invalid'), isNull);
    });

    test('generateUuidV4 emits RFC 4122 v4 UUIDs', () {
      final id1 = generateUuidV4();
      final id2 = generateUuidV4();
      final uuidV4 = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(uuidV4.hasMatch(id1), isTrue);
      expect(uuidV4.hasMatch(id2), isTrue);
      expect(id1, isNot(id2));
    });
  });

  group('campaigns_models & promotions_models helpers', () {
    test('parseCampaignPincodes deduplicates 6-digit PINs and rejects invalid ones', () {
      expect(parseCampaignPincodes('500074, 500035 500074'), <String>[
        '500074',
        '500035',
      ]);
      expect(parseCampaignPincodes(''), isNull);
      expect(parseCampaignPincodes('500074, 50003'), isNull);
    });

    test('isValidCampaignLink accepts app routes and https:// URLs only', () {
      expect(isValidCampaignLink('/offers'), isTrue);
      expect(isValidCampaignLink('/orders/ord-123'), isTrue);
      expect(isValidCampaignLink('https://irondost.in/get'), isTrue);
      expect(isValidCampaignLink('//evil.com'), isFalse);
      expect(isValidCampaignLink('http://irondost.in'), isFalse);
    });

    test(
      'validatePromotionCode enforces 3..20 uppercase alphanumeric characters',
      () {
        expect(isValidPromotionCode('FESTIVE25'), isTrue);
        expect(isValidPromotionCode('AB'), isFalse);
        expect(isValidPromotionCode('HAS SPACE'), isFalse);
      },
    );
  });
}
