@Tags(<String>['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/features/settings/settings_screen.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

ResponseBody _settingsHandler(RequestOptions options) {
  if (options.uri.path == '/v1/admin/settings' && options.method == 'GET') {
    return FakeHttpClientAdapter.json(<String, Object?>{
      'adjustmentExpiryHours': 12,
      'issueFirstResponseHours': 4,
      'minOrderPaise': 20000,
      'deliveryFeePaise': 4000,
      'freeDeliveryAbovePaise': 49900,
      'minTurnaroundHours': 48,
      'bookingCutoffMinutes': 30,
      'maxAdvanceDays': 7,
      'dispatchLeadMinutes': 30,
      'dispatchBatchSize': 3,
      'offerTimeoutSeconds': 45,
      'dispatchRetryMinutes': 5,
      'driverMaxActiveLegs': 4,
      'driverLocationMaxAgeMinutes': 15,
      'supportPhone': '+917993434932',
      'supportEmail': 'help@irondost.in',
      'serviceCenterLatitude': 17.4126,
      'serviceCenterLongitude': 78.4482,
      'serviceRadiusKm': 8.0,
      'servicePincodes': <String>['500033', '500034', '500081', '500084'],
      'pickupCapacityPerSlot': 12,
      'expressEnabled': true,
      'expressTurnaroundHours': 24,
      'expressSurchargePercent': 50,
      'expressMinFeePaise': 3000,
      'cashSoftCapPaise': 500000,
      'dispatchMode': 'MANUAL',
      'singlePartnerId': null,
      'orderEmailEnabled': true,
      'orderEmailRecipients': <String>['orders@irondost.in'],
      'orderEmailSubject': 'New order {orderNumber}',
      'orderEmailConfigured': true,
      'updatedAt': '2026-12-09T12:30:00.000Z',
    });
  }
  return FakeHttpClientAdapter.json(
    <String, Object?>{'message': 'Unhandled ${options.uri}'},
    statusCode: 404,
  );
}

void main() {
  GoldenTestScenario scenario() => goldenRouterScenario(
    name: 'light',
    router: pushedGoldenRouter(
      '${AdminRoutes.more}/settings',
      () => const SettingsScreen(),
    ),
    overrides: goldenAdminOverrides(handler: _settingsHandler),
  );

  goldenTest(
    'Settings screen (SUPER_ADMIN, top of form)',
    fileName: 'settings',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 1,
      children: <GoldenTestScenario>[scenario()],
    ),
  );
}
