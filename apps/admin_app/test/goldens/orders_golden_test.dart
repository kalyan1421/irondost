@Tags(<String>['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/features/orders/orders_screen.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

ResponseBody _ordersHandler(RequestOptions options) {
  if (options.uri.path == '/v1/admin/orders') {
    return FakeHttpClientAdapter.json(
      testOrderPageJson(<Map<String, Object?>>[
        testOrderJson(
          id: 'ord-4225',
          orderNumber: 'ID004225',
          status: 'OUT_FOR_DELIVERY',
          isExpress: true,
          pickupDate: '2026-12-09',
          deliveryDate: '2026-12-10',
          deliverySlot: 'MORNING',
          deliverySlotLabel: '07:00–11:00',
          customer: const <String, Object?>{
            'id': 'cust-18',
            'name': 'Kavitha Reddy',
            'phone': '+919849012345',
          },
          pickupAddress: testAddressJson(
            formatted: 'Flat 302, Road No. 12, Banjara Hills, Hyderabad 500034',
            area: 'Banjara Hills',
            pincode: '500034',
            contactName: 'Kavitha Reddy',
            contactPhone: '+919849012345',
          ),
          subtotalPaise: 30000,
          expressFeePaise: 10000,
          totalPaise: 40000,
          amountDuePaise: 40000,
        ),
        testOrderJson(
          id: 'ord-4224',
          orderNumber: 'ID004224',
          status: 'READY_FOR_DELIVERY',
          pickupDate: '2026-12-08',
          deliveryDate: '2026-12-10',
          deliverySlot: 'EVENING',
          deliverySlotLabel: '16:00–20:00',
          customer: const <String, Object?>{
            'id': 'cust-24',
            'name': 'Srinivas Rao',
            'phone': '+919849023456',
          },
          pickupAddress: testAddressJson(
            formatted: 'Plot 48, Road No. 36, Jubilee Hills, Hyderabad 500033',
            area: 'Jubilee Hills',
            pincode: '500033',
            contactName: 'Srinivas Rao',
            contactPhone: '+919849023456',
          ),
          subtotalPaise: 27500,
          totalPaise: 27500,
          paidPaise: 27500,
          amountDuePaise: 0,
          paymentMethod: 'ONLINE',
          paymentStatus: 'PAID',
        ),
        testOrderJson(
          id: 'ord-4221',
          orderNumber: 'ID004221',
          status: 'PROCESSING',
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
            area: 'Kondapur',
            pincode: '500084',
            contactName: 'Ananya Sharma',
            contactPhone: '+919849045678',
          ),
          subtotalPaise: 54000,
          totalPaise: 54000,
          amountDuePaise: 54000,
        ),
        testOrderJson(
          id: 'ord-4219',
          orderNumber: 'ID004219',
          status: 'PENDING',
          source: 'ADMIN',
          pickupDate: '2026-12-10',
          pickupSlot: 'EVENING',
          pickupSlotLabel: '16:00–20:00',
          deliveryDate: '2026-12-12',
          deliverySlot: 'EVENING',
          deliverySlotLabel: '16:00–20:00',
          customer: const <String, Object?>{
            'id': 'cust-25',
            'name': 'Farhan Siddiqui',
            'phone': '+919849034567',
          },
          pickupAddress: testAddressJson(
            formatted: 'Flat 404, Cyber Residency, Madhapur, Hyderabad 500081',
            area: 'Madhapur',
            pincode: '500081',
            contactName: 'Farhan Siddiqui',
            contactPhone: '+919849034567',
          ),
          subtotalPaise: 31000,
          totalPaise: 31000,
          amountDuePaise: 31000,
        ),
      ]),
    );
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
      AdminRoutes.orders,
      () => const OrdersScreen(),
    ),
    overrides: goldenAdminOverrides(handler: _ordersHandler),
  );

  goldenTest(
    'Orders list (status filter chips and 4 orders)',
    fileName: 'orders',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 1,
      children: <GoldenTestScenario>[scenario()],
    ),
  );
}
