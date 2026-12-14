import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/orders/orders_filter.dart';
import 'package:irondost_admin/features/orders/orders_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

void main() {
  group('OrdersFilter.fromQueryParameters', () {
    test('defaults to Active tab with no extra filters', () {
      final filter = OrdersFilter.fromQueryParameters(const <String, String>{});
      expect(filter.tab, OrdersTab.active);
      expect(filter.isFiltered, isFalse);
      expect(filter.effectiveStatuses, <OrderStatus>[
        OrderStatus.pending,
        OrderStatus.pickupAssigned,
        OrderStatus.pickedUp,
        OrderStatus.processing,
        OrderStatus.readyForDelivery,
        OrderStatus.deliveryAssigned,
        OrderStatus.outForDelivery,
      ]);
    });

    test('maps every Today Needs attention query link to the right filter', () {
      final refund = OrdersFilter.fromQueryParameters(const <String, String>{
        'refundDue': '1',
      });
      expect(refund.refundDue, isTrue);
      expect(refund.tab, isNull);
      expect(refund.effectiveStatuses, isEmpty);
      expect(refund.isFiltered, isTrue);

      final approval = OrdersFilter.fromQueryParameters(const <String, String>{
        'approvalPending': '1',
      });
      expect(approval.approvalPending, isTrue);
      expect(approval.tab, OrdersTab.all);
      expect(approval.effectiveStatuses, isEmpty);
      expect(approval.isFiltered, isTrue);

      final issues = OrdersFilter.fromQueryParameters(const <String, String>{
        'openIssues': '1',
      });
      expect(issues.openIssues, isTrue);
      expect(issues.tab, OrdersTab.all);
      expect(issues.isFiltered, isTrue);

      final alerts = OrdersFilter.fromQueryParameters(const <String, String>{
        'undeliveredAlerts': '1',
      });
      expect(alerts.undeliveredAlerts, isTrue);
      expect(alerts.tab, OrdersTab.all);
      expect(alerts.isFiltered, isTrue);
    });

    test('maps web single status, date ranges, overdue, express, and unpaid', () {
      final single = OrdersFilter.fromQueryParameters(const <String, String>{
        'status': 'PROCESSING',
      });
      expect(single.singleStatus, OrderStatus.processing);
      expect(single.tab, isNull);
      expect(single.effectiveStatuses, <OrderStatus>[OrderStatus.processing]);

      final pickupDates = OrdersFilter.fromQueryParameters(
        const <String, String>{
          'tab': 'all',
          'from': '2026-12-10',
          'to': '2026-12-12',
          'excludeCancelled': '1',
          'express': '1',
          'unpaid': '1',
          'overdue': 'delivery',
          'q': 'ID00105',
        },
      );
      expect(pickupDates.tab, OrdersTab.all);
      expect(pickupDates.dateType, OrdersDateType.pickup);
      expect(pickupDates.dateFrom, '2026-12-10');
      expect(pickupDates.dateTo, '2026-12-12');
      expect(pickupDates.excludeCancelled, isTrue);
      expect(pickupDates.express, isTrue);
      expect(pickupDates.unpaid, isTrue);
      expect(pickupDates.overdue, Overdue.delivery);
      expect(pickupDates.search, 'ID00105');
    });
  });

  group('OrdersRepository.fetchPage', () {
    test('builds exact query parameters for every tab', () async {
      final captured = <RequestOptions>[];
      final adapter = FakeHttpClientAdapter((options) {
        captured.add(options);
        return FakeHttpClientAdapter.json(
          testOrderPageJson(const <Map<String, Object?>>[]),
        );
      });

      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);
      final container = ProviderContainer(
        retry: noAutomaticRetry,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          httpClientAdapterProvider.overrideWithValue(adapter),
        ],
      );
      addTearDown(container.dispose);

      final repo = container.read(ordersRepositoryProvider);

      const cases = <(OrdersTab, List<String>)>[
        (
          OrdersTab.active,
          <String>[
            'PENDING',
            'PICKUP_ASSIGNED',
            'PICKED_UP',
            'PROCESSING',
            'READY_FOR_DELIVERY',
            'DELIVERY_ASSIGNED',
            'OUT_FOR_DELIVERY',
          ],
        ),
        (OrdersTab.pickup, <String>['PENDING', 'PICKUP_ASSIGNED']),
        (OrdersTab.workshop, <String>['PICKED_UP', 'PROCESSING']),
        (
          OrdersTab.delivery,
          <String>[
            'READY_FOR_DELIVERY',
            'DELIVERY_ASSIGNED',
            'OUT_FOR_DELIVERY',
          ],
        ),
        (OrdersTab.done, <String>['DELIVERED']),
        (OrdersTab.cancelled, <String>['CANCELLED']),
        (OrdersTab.all, <String>[]),
      ];

      for (final (tab, expectedStatuses) in cases) {
        captured.clear();
        await repo.fetchPage(
          filter: OrdersFilter(tab: tab),
          page: 1,
        );
        expect(captured, hasLength(1));
        final req = captured.single;
        expect(req.uri.path, '/v1/admin/orders');
        expect(req.uri.queryParameters['page'], '1');
        expect(req.uri.queryParameters['pageSize'], '25');
        final actualStatuses =
            req.uri.queryParametersAll['status'] ?? const <String>[];
        expect(actualStatuses, expectedStatuses, reason: 'tab=${tab.name}');
      }
    });

    test('sends search, refundDue, approvalPending, overdue, express, unpaid, and date filters', () async {
      final captured = <RequestOptions>[];
      final adapter = FakeHttpClientAdapter((options) {
        captured.add(options);
        return FakeHttpClientAdapter.json(
          testOrderPageJson(const <Map<String, Object?>>[]),
        );
      });

      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);
      final container = ProviderContainer(
        retry: noAutomaticRetry,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          httpClientAdapterProvider.overrideWithValue(adapter),
        ],
      );
      addTearDown(container.dispose);

      final repo = container.read(ordersRepositoryProvider);

      await repo.fetchPage(
        filter: const OrdersFilter(
          tab: null,
          search: 'Priya',
          refundDue: true,
          approvalPending: true,
          express: true,
          unpaid: true,
          excludeCancelled: true,
          overdue: Overdue.pickup,
          dateType: OrdersDateType.delivery,
          dateFrom: '2026-12-10',
          dateTo: '2026-12-15',
        ),
        page: 2,
      );

      final qp = captured.single.uri.queryParameters;
      expect(qp['page'], '2');
      expect(qp['pageSize'], '25');
      expect(qp['search'], 'Priya');
      expect(qp['refundDue'], 'true');
      expect(qp['approvalPending'], 'true');
      expect(qp['express'], 'true');
      expect(qp['unpaid'], 'true');
      expect(qp['excludeCancelled'], 'true');
      expect(qp['overdue'], 'pickup');
      expect(qp['deliveryFrom'], '2026-12-10');
      expect(qp['deliveryTo'], '2026-12-15');
      expect(qp['pickupFrom'], isNull);
      expect(captured.single.uri.queryParametersAll['status'], isNull);
    });

    test('resolves openIssues=1 and undeliveredAlerts=1 Today links to matching orders', () async {
      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/issues') {
          expect(options.uri.queryParameters['status'], 'OPEN');
          return FakeHttpClientAdapter.json(<String, Object?>{
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'iss-1',
                'orderId': 'ord-issue-1',
                'orderNumber': 'ID00701',
                'category': 'DAMAGED_GARMENT',
                'status': 'OPEN',
                'description': 'Missing button',
                'photoUrls': <String>[],
                'firstResponseDueAt': null,
                'acknowledgedAt': null,
                'resolvedAt': null,
                'resolutionNote': null,
                'compensationPaise': null,
                'createdAt': '2026-12-09T05:00:00.000Z',
                'updatedAt': '2026-12-09T05:00:00.000Z',
                'messages': <Object?>[],
              },
            ],
            'page': 1,
            'pageSize': 100,
            'total': 1,
          });
        }
        if (options.uri.path == '/v1/admin/notification-deliveries') {
          expect(options.uri.queryParameters['followUp'], 'OPEN');
          return FakeHttpClientAdapter.json(<String, Object?>{
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'del-1',
                'status': 'FAILED',
                'app': 'CUSTOMER',
                'type': 'order_status',
                'title': 'Out for delivery',
                'deviceCount': 1,
                'failedCount': 1,
                'errorCode': 'UNREGISTERED',
                'reason': 'App uninstalled',
                'recipient': <String, Object?>{
                  'id': 'cust-1',
                  'name': 'Priya Nair',
                  'phone': '+919876501234',
                  'role': 'CUSTOMER',
                },
                'orderId': 'ord-alert-1',
                'orderNumber': 'ID00702',
                'createdAt': '2026-12-09T06:00:00.000Z',
                'handledAt': null,
                'handledByName': null,
                'canRetry': false,
                'retryBlockedReason': 'No active device',
              },
            ],
            'page': 1,
            'pageSize': 100,
            'total': 1,
          });
        }
        if (options.uri.path == '/v1/admin/orders/ord-issue-1') {
          return FakeHttpClientAdapter.json(
            testOrderJson(id: 'ord-issue-1', orderNumber: 'ID00701'),
          );
        }
        if (options.uri.path == '/v1/admin/orders/ord-alert-1') {
          return FakeHttpClientAdapter.json(
            testOrderJson(id: 'ord-alert-1', orderNumber: 'ID00702'),
          );
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);
      final container = ProviderContainer(
        retry: noAutomaticRetry,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          httpClientAdapterProvider.overrideWithValue(adapter),
        ],
      );
      addTearDown(container.dispose);

      final repo = container.read(ordersRepositoryProvider);

      final issuesOrders = await repo.fetchPage(
        filter: OrdersFilter.fromQueryParameters(const <String, String>{
          'openIssues': '1',
        }),
        page: 1,
      );
      expect(issuesOrders.items.map((o) => o.orderNumber), <String>['ID00701']);

      final alertOrders = await repo.fetchPage(
        filter: OrdersFilter.fromQueryParameters(const <String, String>{
          'undeliveredAlerts': '1',
        }),
        page: 1,
      );
      expect(alertOrders.items.map((o) => o.orderNumber), <String>['ID00702']);
    });
  });
}
