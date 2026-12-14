import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// Widget tests for Audit log (`/more/audit-log`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('AuditScreen', () {
    testWidgets(
      'sends filter and paging queries and opens full audit entry detail sheet on tap',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn(
          user: testAdminUser(role: Role.superAdmin),
        );
        addTearDown(auth.dispose);

        final auditQueries = <Map<String, String>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/audit' && options.method == 'GET') {
            final qp = Map<String, String>.of(options.uri.queryParameters);
            auditQueries.add(qp);

            if (qp['page'] == '2') {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'aud-page-2',
                    'action': 'settings.updated',
                    'entity': 'business_settings',
                    'entityId': '1',
                    'actorId': 'staff-1',
                    'actorName': 'Kiran Owner',
                    'data': <String, Object?>{'minOrderPaise': 2550},
                    'createdAt': '2026-12-08T09:00:00.000Z',
                  },
                ],
                'page': 2,
                'pageSize': 30,
                'total': 31,
              });
            }

            if (qp['entity'] == 'order') {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'aud-1',
                    'action': 'order.status_changed',
                    'entity': 'order',
                    'entityId': 'ord-777',
                    'actorId': 'staff-2',
                    'actorName': 'Asha Rao',
                    'data': <String, Object?>{
                      'fromStatus': 'PENDING',
                      'toStatus': 'PICKED_UP',
                    },
                    'createdAt': '2026-12-09T11:30:00.000Z',
                  },
                ],
                'page': 1,
                'pageSize': 30,
                'total': 1,
              });
            }

            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'aud-1',
                  'action': 'order.status_changed',
                  'entity': 'order',
                  'entityId': 'ord-777',
                  'actorId': 'staff-2',
                  'actorName': 'Asha Rao',
                  'data': <String, Object?>{
                    'fromStatus': 'PENDING',
                    'toStatus': 'PICKED_UP',
                  },
                  'createdAt': '2026-12-09T11:30:00.000Z',
                },
              ],
              'page': 1,
              'pageSize': 30,
              'total': 31,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.auditLog.path,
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

        // 1. Initial load fetches page 1.
        expect(auditQueries, isNotEmpty);
        expect(auditQueries.first['page'], '1');
        expect(auditQueries.first['pageSize'], '30');
        expect(find.text('Order status changed'), findsOneWidget);

        // 2. Load more fetches page 2.
        final loadMoreBtn = find.byKey(
          const ValueKey<String>('audit-load-more'),
        );
        await tester.ensureVisible(loadMoreBtn);
        await tester.tap(loadMoreBtn);
        await tester.pumpAndSettle();
        expect(auditQueries.last['page'], '2');
        expect(find.text('Settings updated'), findsOneWidget);

        // 3. Filter sheet sends entity + action filters.
        await tester.tap(
          find.byKey(const ValueKey<String>('audit-open-filters')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('audit-filter-entity')),
          'order',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('audit-filter-action')),
          'order.status_changed',
        );
        await tester.pump();

        final applyBtn = find.byKey(
          const ValueKey<String>('audit-sheet-apply'),
        );
        await tester.ensureVisible(applyBtn);
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();

        expect(auditQueries.last['entity'], 'order');
        expect(auditQueries.last['action'], 'order.status_changed');
        expect(auditQueries.last['page'], '1');

        // 4. Tapping an entry opens detail sheet with IDs and JSON payload.
        await tester.tap(
          find.byKey(const ValueKey<String>('audit-row-aud-1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Audit entry'), findsOneWidget);
        final sheet = find.byType(BottomSheet);
        expect(
          find.descendant(of: sheet, matching: find.text('ord-777')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: sheet, matching: find.text('staff-2')),
          findsOneWidget,
        );
        expect(find.textContaining('"toStatus": "PICKED_UP"'), findsOneWidget);
      },
    );
  });
}
