@Tags(<String>['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/features/order_detail/order_detail_screen.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

const String _orderId = 'ord-4218';

ResponseBody _orderDetailHandler(RequestOptions options) {
  final path = options.uri.path;
  if (path == '/v1/admin/orders/$_orderId') {
    return FakeHttpClientAdapter.json(
      testOrderJson(
        id: _orderId,
        orderNumber: 'ID004218',
        status: 'OUT_FOR_DELIVERY',
        pickupDate: '2026-12-08',
        pickupSlot: 'EVENING',
        pickupSlotLabel: '16:00–20:00',
        deliveryDate: '2026-12-10',
        deliverySlot: 'MORNING',
        deliverySlotLabel: '07:00–11:00',
        turnaroundHours: null,
        deliveryCode: null,
        customer: const <String, Object?>{
          'id': 'cust-18',
          'name': 'Kavitha Reddy',
          'phone': '+919849012345',
        },
        pickupAddress: testAddressJson(
          label: 'Home',
          formatted: 'Flat 302, Road No. 12, Banjara Hills, Hyderabad 500034',
          houseNo: 'Flat 302',
          building: 'Palm Residency',
          street: 'Road No. 12',
          area: 'Banjara Hills',
          landmark: null,
          pincode: '500034',
          latitude: 17.4126,
          longitude: 78.4482,
          contactName: 'Kavitha Reddy',
          contactPhone: '+919849012345',
        ),
        items: const <Map<String, Object?>>[
          <String, Object?>{
            'id': 'line-1',
            'catalogItemId': 'cat-shirt-iron',
            'name': 'Cotton Shirt (Steam Iron)',
            'unit': 'PIECE',
            'unitPricePaise': 2000,
            'quantity': 6,
            'lineTotalPaise': 12000,
          },
          <String, Object?>{
            'id': 'line-2',
            'catalogItemId': 'cat-saree-dc',
            'name': 'Silk Saree (Dry Clean)',
            'unit': 'PIECE',
            'unitPricePaise': 14000,
            'quantity': 2,
            'lineTotalPaise': 28000,
          },
        ],
        subtotalPaise: 40000,
        deliveryFeePaise: 0,
        totalPaise: 40000,
        paidPaise: 0,
        amountDuePaise: 40000,
        paymentMethod: 'COD',
        paymentStatus: 'UNPAID',
        dueState: 'PAY_AT_DELIVERY',
        allowedNextStatuses: const <String>['DELIVERED', 'CANCELLED'],
        createdAt: '2026-12-08T10:15:00.000Z',
        updatedAt: '2026-12-10T02:45:00.000Z',
      ),
    );
  }
  if (path == '/v1/admin/orders/$_orderId/payments') {
    return FakeHttpClientAdapter.json(const <Object?>[]);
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
      AdminRoutes.orderDetail(_orderId),
      () => const OrderDetailScreen(orderId: _orderId),
    ),
    overrides: goldenAdminOverrides(handler: _orderDetailHandler),
  );

  goldenTest(
    'Order detail (out for delivery, items, price, Call/Directions, next step)',
    fileName: 'order_detail',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 1,
      children: <GoldenTestScenario>[scenario()],
    ),
  );
}
