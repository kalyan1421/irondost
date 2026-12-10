import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api/export.dart';
import 'package:irondost_admin/features/app_versions/app_versions_models.dart';
import 'package:irondost_admin/features/audit/audit_models.dart';
import 'package:irondost_admin/features/insights/insights_models.dart';
import 'package:irondost_admin/features/settings/settings_models.dart';
import 'package:irondost_admin/features/staff/staff_repository.dart';
import 'package:irondost_admin/l10n/l10n.dart';

import 'test_helpers.dart';

BusinessSettingsDto _sampleSettings({
  num? freeDeliveryAbovePaise = 49900,
  num? issueFirstResponseHours = 4,
  num? serviceRadiusKm = 6.0,
}) {
  return BusinessSettingsDto(
    adjustmentExpiryHours: 12,
    issueFirstResponseHours: issueFirstResponseHours,
    minOrderPaise: 20000,
    deliveryFeePaise: 4000,
    freeDeliveryAbovePaise: freeDeliveryAbovePaise,
    minTurnaroundHours: 48,
    bookingCutoffMinutes: 30,
    maxAdvanceDays: 7,
    dispatchLeadMinutes: 30,
    dispatchBatchSize: 3,
    offerTimeoutSeconds: 45,
    dispatchRetryMinutes: 5,
    driverMaxActiveLegs: 4,
    driverLocationMaxAgeMinutes: 15,
    supportPhone: '+919876543210',
    supportEmail: 'help@irondost.in',
    serviceCenterLatitude: serviceRadiusKm == null ? null : 17.4126,
    serviceCenterLongitude: serviceRadiusKm == null ? null : 78.4482,
    serviceRadiusKm: serviceRadiusKm,
    servicePincodes: const <String>['500033', '500034'],
    pickupCapacityPerSlot: 12,
    expressEnabled: true,
    expressTurnaroundHours: 24,
    expressSurchargePercent: 50,
    expressMinFeePaise: 3000,
    cashSoftCapPaise: 500000,
    dispatchMode: DispatchMode.manual,
    singlePartnerId: null,
    orderEmailEnabled: true,
    orderEmailRecipients: const <String>['orders@irondost.in'],
    orderEmailSubject: 'New order {orderNumber}',
    orderEmailConfigured: true,
    updatedAt: DateTime.utc(2026, 12, 9, 12),
  );
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('Insights date range rules', () {
    test('computes inclusive preset windows and enforces 180-day ceiling', () {
      final range30 = presetInsightsRange('2026-12-10', 30);
      expect(range30.from, '2026-11-11');
      expect(range30.to, '2026-12-10');
      expect(spanIsoCalendarDays(range30.from, range30.to), 30);
      expect(validateInsightsDateRange(range30.from, range30.to, en), isNull);

      final range180 = presetInsightsRange('2026-12-10', 180);
      expect(spanIsoCalendarDays(range180.from, range180.to), 180);
      expect(validateInsightsDateRange(range180.from, range180.to, en), isNull);

      final range181From = addIsoCalendarDays('2026-12-10', -180);
      expect(spanIsoCalendarDays(range181From, '2026-12-10'), 181);
      expect(
        validateInsightsDateRange(range181From, '2026-12-10', en),
        en.insightsRangeTooLongError,
      );

      expect(
        validateInsightsDateRange('2026-12-10', '2026-12-01', en),
        en.insightsRangeOrderError,
      );
    });
  });

  group('Settings validation, diffing, and check-address rules', () {
    test('parses PIN codes, order email recipients, and coordinate pairs', () {
      expect(
        parseServicePincodes('500034, 500033  500034'),
        <String>['500033', '500034'],
      );
      expect(parseServicePincodes('   '), isEmpty);
      expect(parseServicePincodes('050034'), isNull);
      expect(parseServicePincodes('50003'), isNull);

      expect(
        parseOrderEmailRecipients(
          ' Orders@IronDost.in\nowner@irondost.in, orders@irondost.in ',
        ),
        <String>['orders@irondost.in', 'owner@irondost.in'],
      );

      expect(
        trySplitCoordinatePair(' 17.4126, 78.4482 '),
        (latitude: '17.4126', longitude: '78.4482'),
      );
      expect(trySplitCoordinatePair('17.4126'), isNull);
    });

    test('enforces all-or-none hub coordinates and radius rule', () {
      final saved = _sampleSettings();
      final base = SettingsDraft.fromDto(saved);
      expect(validateSettingsDraft(base, en), isEmpty);

      final partial = SettingsDraft(
        adjustmentExpiryHours: base.adjustmentExpiryHours,
        issueFirstResponseHours: base.issueFirstResponseHours,
        minOrderPaise: base.minOrderPaise,
        deliveryFeePaise: base.deliveryFeePaise,
        freeDeliveryAbovePaise: base.freeDeliveryAbovePaise,
        bookingCutoffMinutes: base.bookingCutoffMinutes,
        maxAdvanceDays: base.maxAdvanceDays,
        minTurnaroundHours: base.minTurnaroundHours,
        pickupCapacityPerSlot: base.pickupCapacityPerSlot,
        expressEnabled: base.expressEnabled,
        expressTurnaroundHours: base.expressTurnaroundHours,
        expressSurchargePercent: base.expressSurchargePercent,
        expressMinFeePaise: base.expressMinFeePaise,
        serviceCenterLatitude: '17.4126',
        serviceCenterLongitude: '',
        serviceRadiusKm: '6',
        servicePincodes: base.servicePincodes,
        supportPhone: base.supportPhone,
        supportEmail: base.supportEmail,
        orderEmailEnabled: base.orderEmailEnabled,
        orderEmailRecipients: base.orderEmailRecipients,
        orderEmailSubject: base.orderEmailSubject,
      );
      final errors = validateSettingsDraft(partial, en);
      expect(errors['serviceCenterLongitude'], en.settingsErrorRadiusGroup);
    });

    test(
      'builds diff-only PATCH with explicit nulls and zero forbidden dispatch keys',
      () {
        final saved = _sampleSettings();
        final base = SettingsDraft.fromDto(saved);

        final unchanged = buildSettingsDiff(
          draft: base,
          saved: saved,
          l10n: en,
        );
        expect(unchanged.patch, isEmpty);
        expect(unchanged.changes, isEmpty);

        final edited = SettingsDraft(
          adjustmentExpiryHours: base.adjustmentExpiryHours,
          issueFirstResponseHours: '',
          minOrderPaise: '25.50',
          deliveryFeePaise: base.deliveryFeePaise,
          freeDeliveryAbovePaise: '',
          bookingCutoffMinutes: base.bookingCutoffMinutes,
          maxAdvanceDays: base.maxAdvanceDays,
          minTurnaroundHours: base.minTurnaroundHours,
          pickupCapacityPerSlot: base.pickupCapacityPerSlot,
          expressEnabled: base.expressEnabled,
          expressTurnaroundHours: base.expressTurnaroundHours,
          expressSurchargePercent: base.expressSurchargePercent,
          expressMinFeePaise: base.expressMinFeePaise,
          serviceCenterLatitude: base.serviceCenterLatitude,
          serviceCenterLongitude: base.serviceCenterLongitude,
          serviceRadiusKm: base.serviceRadiusKm,
          servicePincodes: base.servicePincodes,
          supportPhone: base.supportPhone,
          supportEmail: base.supportEmail,
          orderEmailEnabled: base.orderEmailEnabled,
          orderEmailRecipients: base.orderEmailRecipients,
          orderEmailSubject: base.orderEmailSubject,
        );

        final diff = buildSettingsDiff(draft: edited, saved: saved, l10n: en);
        expect(diff.patch, <String, Object?>{
          'issueFirstResponseHours': null,
          'minOrderPaise': 2550,
          'freeDeliveryAbovePaise': null,
        });
        for (final key in forbiddenSettingsPatchKeys) {
          expect(diff.patch.containsKey(key), isFalse);
        }
      },
    );

    test('describes check-address verdicts across served and outside cases', () {
      final settings = _sampleSettings();

      final servedCoord = describeAddressCheckResult(
        result: const CheckAddressResultDto(
          served: true,
          reason: null,
          distanceKm: 2.4,
          verified: true,
        ),
        asked: const CheckAddressDto(
          latitude: 17.42,
          longitude: 78.45,
          pincode: '500034',
        ),
        settings: settings,
        l10n: en,
      );
      expect(servedCoord.tone, AddressCheckVerdictTone.ok);
      expect(servedCoord.title, 'Served');
      expect(servedCoord.detail, contains('2.4 km from the centre'));

      final outsideRadius = describeAddressCheckResult(
        result: const CheckAddressResultDto(
          served: false,
          reason: NotServiceableReason.outsideRadius,
          distanceKm: 8.5,
          verified: true,
        ),
        asked: const CheckAddressDto(latitude: 17.50, longitude: 78.55),
        settings: settings,
        l10n: en,
      );
      expect(outsideRadius.tone, AddressCheckVerdictTone.bad);
      expect(outsideRadius.title, en.settingsCheckVerdictOutsideRadiusTitle);
      expect(outsideRadius.detail, contains('8.5 km from the centre'));
    });
  });

  group('Staff, App versions, and Audit rules', () {
    test('staff self-edit patch excludes role and isActive changes', () {
      final selfUser = testAdminUser(
        id: 'self-1',
        name: 'Kiran Owner',
        role: Role.superAdmin,
      );

      final selfPatch = buildStaffUpdatePatch(
        member: selfUser,
        name: 'Kiran Verma',
        role: CreateStaffDtoRole.admin,
        isActive: false,
        isSelf: true,
      );
      expect(selfPatch, <String, Object?>{'name': 'Kiran Verma'});

      final otherPatch = buildStaffUpdatePatch(
        member: selfUser,
        name: 'Kiran Owner',
        role: CreateStaffDtoRole.admin,
        isActive: false,
        isSelf: false,
      );
      expect(otherPatch, <String, Object?>{
        'role': 'ADMIN',
        'isActive': false,
      });
    });

    test('app version validation checks semver, ordering, and https URL', () {
      final badSemver = validateAppVersionInput(
        app: ClientApp.customer,
        platform: DevicePlatform.ios,
        minVersion: '2.1',
        latestVersion: '2.2.0',
        storeUrl: '',
        message: '',
        l10n: en,
      );
      expect(badSemver.dto, isNull);
      expect(badSemver.error, en.appVersionsErrorSemver);

      final minAboveLatest = validateAppVersionInput(
        app: ClientApp.customer,
        platform: DevicePlatform.ios,
        minVersion: '2.3.0',
        latestVersion: '2.2.0',
        storeUrl: '',
        message: '',
        l10n: en,
      );
      expect(minAboveLatest.dto, isNull);
      expect(minAboveLatest.error, en.appVersionsErrorMinAboveLatest);

      final insecureUrl = validateAppVersionInput(
        app: ClientApp.customer,
        platform: DevicePlatform.android,
        minVersion: '2.0.0',
        latestVersion: '2.1.0',
        storeUrl: 'http://play.google.com/store/apps/details?id=in.irondost',
        message: '',
        l10n: en,
      );
      expect(insecureUrl.dto, isNull);
      expect(insecureUrl.error, en.appVersionsErrorStoreUrl);

      final valid = validateAppVersionInput(
        app: ClientApp.admin,
        platform: DevicePlatform.android,
        minVersion: '1.0.9',
        latestVersion: '1.0.10',
        storeUrl: 'https://play.google.com/store/apps/details?id=in.irondost',
        message: 'Bug fixes',
        l10n: en,
      );
      expect(valid.error, isNull);
      expect(valid.dto?.minVersion, '1.0.9');
      expect(valid.dto?.latestVersion, '1.0.10');
    });

    test('audit helpers format action labels and indented JSON payloads', () {
      expect(
        describeAuditAction('order.status_changed'),
        'Order status changed',
      );
      expect(describeAuditEntity('business_settings'), 'Business settings');
      expect(
        formatAuditPayload(<String, Object?>{'toStatus': 'PICKED_UP'}),
        '{\n  "toStatus": "PICKED_UP"\n}',
      );
      expect(formatAuditPayload(null), isNull);
      expect(
        const AuditLogFilter(entity: 'order', action: 'order.created'),
        equals(const AuditLogFilter(entity: 'order', action: 'order.created')),
      );
    });
  });
}
