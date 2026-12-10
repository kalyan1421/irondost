@Tags(<String>['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/features/today/today_screen.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

bool _hasStatuses(RequestOptions options, List<String> expected) {
  final actual = options.uri.queryParametersAll['status'] ?? const <String>[];
  if (actual.length != expected.length) return false;
  for (var i = 0; i < expected.length; i++) {
    if (actual[i] != expected[i]) return false;
  }
  return true;
}

ResponseBody _todayHandler(RequestOptions options) {
  final path = options.uri.path;
  if (path == '/v1/admin/dashboard') {
    return FakeHttpClientAdapter.json(
      testDashboardJson(
        openIssues: 2,
        pendingAdjustments: 1,
        refundsDue: 1,
        undeliveredAlerts: 1,
        pickupsToday: 2,
        deliveriesToday: 1,
        ordersToday: 5,
        needsAttention: 5,
      ),
    );
  }

  if (path == '/v1/admin/orders') {
    if (_hasStatuses(options, const <String>['PENDING', 'PICKUP_ASSIGNED'])) {
      return FakeHttpClientAdapter.json(
        testOrderPageJson(<Map<String, Object?>>[
          testOrderJson(
            id: 'ord-4224',
            orderNumber: 'ID004224',
            status: 'PENDING',
            pickupDate: '2026-12-10',
            pickupSlot: 'NOON',
            pickupSlotLabel: '11:00–16:00',
            deliveryDate: '2026-12-12',
            deliverySlot: 'EVENING',
            deliverySlotLabel: '16:00–20:00',
            customer: const <String, Object?>{
              'id': 'cust-24',
              'name': 'Srinivas Rao',
              'phone': '+919849023456',
            },
            pickupAddress: testAddressJson(
              formatted:
                  'Plot 48, Road No. 36, Jubilee Hills, Hyderabad 500033',
              houseNo: 'Plot 48',
              building: null,
              street: 'Road No. 36',
              area: 'Jubilee Hills',
              pincode: '500033',
              contactName: 'Srinivas Rao',
              contactPhone: '+919849023456',
            ),
            subtotalPaise: 27500,
            totalPaise: 27500,
            amountDuePaise: 27500,
          ),
          testOrderJson(
            id: 'ord-4225',
            orderNumber: 'ID004225',
            status: 'PICKUP_ASSIGNED',
            isExpress: true,
            pickupDate: '2026-12-10',
            pickupSlot: 'EVENING',
            pickupSlotLabel: '16:00–20:00',
            deliveryDate: '2026-12-11',
            deliverySlot: 'EVENING',
            deliverySlotLabel: '16:00–20:00',
            customer: const <String, Object?>{
              'id': 'cust-25',
              'name': 'Farhan Siddiqui',
              'phone': '+919849034567',
            },
            pickupAddress: testAddressJson(
              formatted:
                  'Flat 404, Cyber Residency, Madhapur, Hyderabad 500081',
              houseNo: 'Flat 404',
              building: 'Cyber Residency',
              street: 'HITEC City Main Road',
              area: 'Madhapur',
              pincode: '500081',
              contactName: 'Farhan Siddiqui',
              contactPhone: '+919849034567',
            ),
            subtotalPaise: 32000,
            expressFeePaise: 14000,
            totalPaise: 46000,
            amountDuePaise: 46000,
          ),
        ]),
      );
    }

    if (_hasStatuses(options, const <String>[
      'PICKED_UP',
      'PROCESSING',
      'READY_FOR_DELIVERY',
    ])) {
      return FakeHttpClientAdapter.json(
        testOrderPageJson(<Map<String, Object?>>[
          testOrderJson(
            id: 'ord-4219',
            orderNumber: 'ID004219',
            status: 'PICKED_UP',
            pickupDate: '2026-12-09',
            deliveryDate: '2026-12-11',
            deliverySlot: 'MORNING',
            deliverySlotLabel: '07:00–11:00',
            customer: const <String, Object?>{
              'id': 'cust-19',
              'name': 'Ananya Sharma',
              'phone': '+919849045678',
            },
            pickupAddress: testAddressJson(
              formatted:
                  'Villa 14, Botanical Garden Road, Kondapur, Hyderabad 500084',
              houseNo: 'Villa 14',
              building: 'Palm Meadows',
              street: 'Botanical Garden Road',
              area: 'Kondapur',
              pincode: '500084',
              contactName: 'Ananya Sharma',
              contactPhone: '+919849045678',
            ),
            subtotalPaise: 32000,
            totalPaise: 32000,
            amountDuePaise: 32000,
          ),
          testOrderJson(
            id: 'ord-4220',
            orderNumber: 'ID004220',
            status: 'PROCESSING',
            pickupDate: '2026-12-09',
            deliveryDate: '2026-12-11',
            deliverySlot: 'EVENING',
            deliverySlotLabel: '16:00–20:00',
            customer: const <String, Object?>{
              'id': 'cust-20',
              'name': 'Prashanth Varma',
              'phone': '+919849056789',
            },
            pickupAddress: testAddressJson(
              formatted:
                  'Flat 902, My Home Avatar, Gachibowli, Hyderabad 500032',
              houseNo: 'Flat 902',
              building: 'My Home Avatar',
              street: 'Narsingi Road',
              area: 'Gachibowli',
              pincode: '500032',
              contactName: 'Prashanth Varma',
              contactPhone: '+919849056789',
            ),
            subtotalPaise: 54000,
            totalPaise: 54000,
            paidPaise: 54000,
            amountDuePaise: 0,
            paymentMethod: 'ONLINE',
            paymentStatus: 'PAID',
          ),
        ]),
      );
    }

    if (_hasStatuses(options, const <String>[
      'READY_FOR_DELIVERY',
      'DELIVERY_ASSIGNED',
      'OUT_FOR_DELIVERY',
    ])) {
      return FakeHttpClientAdapter.json(
        testOrderPageJson(<Map<String, Object?>>[
          testOrderJson(
            id: 'ord-4218',
            orderNumber: 'ID004218',
            status: 'OUT_FOR_DELIVERY',
            pickupDate: '2026-12-08',
            pickupSlot: 'EVENING',
            pickupSlotLabel: '16:00–20:00',
            deliveryDate: '2026-12-10',
            deliverySlot: 'MORNING',
            deliverySlotLabel: '07:00–11:00',
            customer: const <String, Object?>{
              'id': 'cust-18',
              'name': 'Kavitha Reddy',
              'phone': '+919849012345',
            },
            pickupAddress: testAddressJson(
              formatted:
                  'Flat 302, Road No. 12, Banjara Hills, Hyderabad 500034',
              houseNo: 'Flat 302',
              building: 'Palm Residency',
              street: 'Road No. 12',
              area: 'Banjara Hills',
              pincode: '500034',
              contactName: 'Kavitha Reddy',
              contactPhone: '+919849012345',
            ),
            subtotalPaise: 40000,
            totalPaise: 40000,
            amountDuePaise: 40000,
          ),
        ]),
      );
    }
  }

  return FakeHttpClientAdapter.json(
    <String, Object?>{'message': 'Unhandled ${options.uri}'},
    statusCode: 404,
  );
}

void main() {
  GoldenTestScenario scenario() => goldenRouterScenario(
    name: 'light',
    router: singleRouteGoldenRouter(
      AdminRoutes.today,
      () => const TodayScreen(),
    ),
    overrides: goldenAdminOverrides(handler: _todayHandler),
  );

  goldenTest(
    'Today board (Next up Delivery, 2 pickups, 2 workshop, attention counts)',
    fileName: 'today',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 1,
      children: <GoldenTestScenario>[scenario()],
    ),
  );
}
