import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _deliveryJson({
  required String id,
  required String status,
  required String app,
  required String title,
  required String recipientName,
  required String recipientPhone,
  String type = 'order_status',
  int deviceCount = 1,
  int failedCount = 1,
  String reason = 'Phone refused push token',
  String? orderId = 'ord-401',
  String? orderNumber = 'ID00401',
  String? handledAt,
  String? handledByName,
  bool canRetry = true,
  String? retryBlockedReason,
}) {
  return <String, Object?>{
    'id': id,
    'status': status,
    'app': app,
    'type': type,
    'title': title,
    'deviceCount': deviceCount,
    'failedCount': failedCount,
    'errorCode': 'UNREGISTERED',
    'reason': reason,
    'recipient': <String, Object?>{
      'id': 'rec-$id',
      'name': recipientName,
      'phone': recipientPhone,
    },
    'orderId': orderId,
    'orderNumber': orderNumber,
    'createdAt': '2026-12-09T14:00:00.000Z',
    'handledAt': handledAt,
    'handledByName': handledByName,
    'canRetry': canRetry,
    'retryBlockedReason': retryBlockedReason,
  };
}

/// Widget tests for Notification log (`/more/notification-log`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('NotificationLogScreen', () {
    testWidgets(
      'sends filter queries and posts retry and mark-handled only after confirmation',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final deliveries = List<Map<String, Object?>>.of(<Map<String, Object?>>[
          _deliveryJson(
            id: 'deliv-1',
            status: 'FAILED',
            app: 'CUSTOMER',
            title: 'Your clothes are out for delivery',
            recipientName: 'Arjun Verma',
            recipientPhone: '+919876550001',
            orderNumber: 'ID00401',
          ),
          _deliveryJson(
            id: 'deliv-2',
            status: 'NO_DEVICE',
            app: 'CUSTOMER',
            title: 'Price update needs your approval',
            recipientName: 'Bhavna Nair',
            recipientPhone: '+919876550002',
            deviceCount: 0,
            failedCount: 0,
            reason: 'No phone has notifications enabled',
            orderNumber: 'ID00402',
            canRetry: false,
            retryBlockedReason: 'Customer has not registered a phone yet',
          ),
        ]);

        final recordedQueries = <Map<String, String>>[];
        final retriedIds = <String>[];
        final handledIds = <String>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(testDashboardJson());
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          if (path == '/v1/admin/notification-deliveries' &&
              options.method == 'GET') {
            final qp = Map<String, String>.of(options.uri.queryParameters);
            recordedQueries.add(qp);

            final statusFilter = qp['status'];
            final appFilter = qp['app'];
            final followUp = qp['followUp'] ?? 'OPEN';
            final orderSearch = qp['orderNumber'];

            final filtered = deliveries.where((d) {
              if (followUp == 'OPEN' && d['handledAt'] != null) return false;
              if (followUp == 'DONE' && d['handledAt'] == null) return false;
              if (statusFilter != null && d['status'] != statusFilter) {
                return false;
              }
              if (statusFilter == null && d['status'] == 'SENT') return false;
              if (appFilter != null && d['app'] != appFilter) return false;
              if (orderSearch != null &&
                  orderSearch.isNotEmpty &&
                  !(d['orderNumber'] as String? ?? '').contains(orderSearch)) {
                return false;
              }
              return true;
            }).toList();

            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': filtered,
              'page': 1,
              'pageSize': 25,
              'total': filtered.length,
            });
          }

          if (path.startsWith('/v1/admin/notification-deliveries/') &&
              path.endsWith('/retry') &&
              options.method == 'POST') {
            final segments = path.split('/');
            final id = segments[segments.length - 2];
            retriedIds.add(id);
            final idx = deliveries.indexWhere((d) => d['id'] == id);
            final updated = <String, Object?>{
              ...deliveries[idx],
              'status': 'SENT',
              'failedCount': 0,
              'canRetry': false,
            };
            deliveries[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }

          if (path.startsWith('/v1/admin/notification-deliveries/') &&
              path.endsWith('/handled') &&
              options.method == 'POST') {
            final segments = path.split('/');
            final id = segments[segments.length - 2];
            handledIds.add(id);
            final idx = deliveries.indexWhere((d) => d['id'] == id);
            final updated = <String, Object?>{
              ...deliveries[idx],
              'handledAt': '2026-12-10T06:05:00.000Z',
              'handledByName': 'Asha Rao',
            };
            deliveries[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }

          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.notificationLog.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. Default query sends followUp=OPEN and 14-day `from` date.
        expect(recordedQueries, isNotEmpty);
        expect(recordedQueries.first['followUp'], 'OPEN');
        expect(recordedQueries.first['from'], '2026-11-26');
        expect(recordedQueries.first.containsKey('status'), isFalse);
        expect(find.text('Arjun Verma'), findsOneWidget);
        expect(find.text('Bhavna Nair'), findsOneWidget);

        // 2. Outcome filter sends status=FAILED.
        final statusChip = find.byKey(
          const ValueKey<String>('notif-log-filter-status'),
        );
        await tester.ensureVisible(statusChip);
        await tester.tap(statusChip);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('notif-log-status-option-FAILED')),
        );
        await tester.pumpAndSettle();
        expect(recordedQueries.last['status'], 'FAILED');
        expect(find.text('Arjun Verma'), findsOneWidget);
        expect(find.text('Bhavna Nair'), findsNothing);

        // Clear filters resets back to default problems view.
        final clearBtn = find.byKey(
          const ValueKey<String>('notif-log-clear-filters'),
        );
        await tester.ensureVisible(clearBtn);
        await tester.tap(clearBtn);
        await tester.pumpAndSettle();
        expect(recordedQueries.last.containsKey('status'), isFalse);
        expect(find.text('Bhavna Nair'), findsOneWidget);

        // 3. Retry requires confirm before posting.
        final retryBtn = find.byKey(
          const ValueKey<String>('notif-log-retry-deliv-1'),
        );
        await tester.ensureVisible(retryBtn);
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();

        expect(find.text('Send this alert again?'), findsOneWidget);
        expect(retriedIds, isEmpty);

        await tester.tap(
          find.byKey(const ValueKey<String>('notif-log-retry-confirm')),
        );
        await tester.pumpAndSettle();

        expect(retriedIds, <String>['deliv-1']);
        expect(find.text('Arjun Verma'), findsNothing);

        // 4. Mark followed up requires confirm before posting.
        final handledBtn = find.byKey(
          const ValueKey<String>('notif-log-handled-deliv-2'),
        );
        await tester.ensureVisible(handledBtn);
        await tester.tap(handledBtn);
        await tester.pumpAndSettle();

        expect(find.text('Mark as followed up?'), findsOneWidget);
        expect(handledIds, isEmpty);

        await tester.tap(
          find.byKey(const ValueKey<String>('notif-log-handled-confirm')),
        );
        await tester.pumpAndSettle();

        expect(handledIds, <String>['deliv-2']);
        expect(find.text('Bhavna Nair'), findsNothing);
      },
    );
  });
}
