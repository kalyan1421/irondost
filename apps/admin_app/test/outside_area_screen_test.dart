import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// Widget tests for Outside area (`/more/outside-area`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('OutsideAreaScreen', () {
    testWidgets(
      'renders grouped distance bands and PIN groups, requires confirmation before marking as told, and posts',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final requests = List<Map<String, Object?>>.of(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'req-1',
            'customerId': 'cust-area-1',
            'customerName': 'Nikhil Rao',
            'customerPhone': '+919876540001',
            'pincode': '500084',
            'locality': 'Kondapur',
            'distanceKm': 6.4,
            'band': 'KM_6_8',
            'createdAt': '2026-12-09T11:00:00.000Z',
            'notifiedAt': null,
          },
          <String, Object?>{
            'id': 'req-2',
            'customerId': 'cust-area-2',
            'customerName': 'Swathi Reddy',
            'customerPhone': '+919876540002',
            'pincode': '500084',
            'locality': 'Kondapur',
            'distanceKm': 7.1,
            'band': 'KM_6_8',
            'createdAt': '2026-12-08T10:00:00.000Z',
            'notifiedAt': null,
          },
        ]);

        final recordedStatuses = <String?>[];
        final toldIds = <String>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/area-interest' && options.method == 'GET') {
            final status = options.uri.queryParameters['status'] ?? 'OPEN';
            recordedStatuses.add(status);

            final openItems = requests
                .where((r) => r['notifiedAt'] == null)
                .toList();
            final filtered = switch (status) {
              'TOLD' =>
                requests.where((r) => r['notifiedAt'] != null).toList(),
              'ALL' => List<Map<String, Object?>>.of(requests),
              _ => openItems,
            };

            return FakeHttpClientAdapter.json(<String, Object?>{
              'openTotal': openItems.length,
              'bands': <Map<String, Object?>>[
                if (openItems.isNotEmpty)
                  <String, Object?>{
                    'band': 'KM_6_8',
                    'count': openItems.length,
                  },
              ],
              'areas': <Map<String, Object?>>[
                if (openItems.isNotEmpty)
                  <String, Object?>{
                    'pincode': '500084',
                    'locality': 'Kondapur',
                    'band': 'KM_6_8',
                    'count': openItems.length,
                    'nearestKm': 6.4,
                    'newestAt': '2026-12-09T11:00:00.000Z',
                  },
              ],
              'items': filtered,
              'page': 1,
              'pageSize': 25,
              'total': filtered.length,
            });
          }

          if (path.startsWith('/v1/admin/area-interest/') &&
              path.endsWith('/told') &&
              options.method == 'POST') {
            final segments = path.split('/');
            final id = segments[segments.length - 2];
            toldIds.add(id);
            final idx = requests.indexWhere((r) => r['id'] == id);
            final updated = <String, Object?>{
              ...requests[idx],
              'notifiedAt': '2026-12-10T06:00:00.000Z',
            };
            requests[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }

          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.outsideArea.path,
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

        // 1. Grouped bands, PIN/place summary, and open requests render.
        expect(recordedStatuses.first, 'OPEN');
        expect(find.text('Waiting now: 2 customers'), findsOneWidget);
        expect(find.text('By PIN code and place'), findsOneWidget);
        expect(find.text('Kondapur'), findsWidgets);
        expect(find.textContaining('500084'), findsWidgets);
        expect(find.text('2 waiting'), findsOneWidget);
        expect(find.text('Nikhil Rao'), findsOneWidget);
        expect(find.text('Swathi Reddy'), findsOneWidget);

        // 2. "Mark as told" opens confirm dialog without posting immediately.
        final toldBtn = find.byKey(
          const ValueKey<String>('outside-area-told-req-1'),
        );
        await tester.ensureVisible(toldBtn);
        await tester.pumpAndSettle();
        await tester.tap(toldBtn);
        await tester.pumpAndSettle();

        expect(find.text('Mark as told?'), findsOneWidget);
        expect(toldIds, isEmpty);

        // Cancel does not post.
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(toldIds, isEmpty);

        // Confirm posts /told and refreshes open list.
        await tester.tap(toldBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('outside-area-told-confirm')),
        );
        await tester.pumpAndSettle();

        expect(toldIds, <String>['req-1']);
        expect(find.text('Nikhil Rao'), findsNothing);
        expect(find.text('Waiting now: 1 customer'), findsOneWidget);

        // 3. Switching status chip to TOLD queries status=TOLD and shows Nikhil Rao.
        final toldChip = find.byKey(
          const ValueKey<String>('outside-area-status-TOLD'),
        );
        await tester.ensureVisible(toldChip);
        await tester.pumpAndSettle();
        await tester.tap(toldChip);
        await tester.pumpAndSettle();

        expect(recordedStatuses.last, 'TOLD');
        expect(find.text('Nikhil Rao'), findsOneWidget);
      },
    );
  });
}
