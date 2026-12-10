import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _referralJson({
  required String id,
  required String code,
  required String status,
  required Map<String, Object?> referrer,
  required Map<String, Object?> friend,
  Map<String, Object?>? firstOrder,
  String? rewardCode,
  String createdAt = '2026-12-08T05:00:00.000Z',
  String? rewardedAt,
}) {
  return <String, Object?>{
    'id': id,
    'code': code,
    'status': status,
    'referrer': referrer,
    'friend': friend,
    'firstOrder': firstOrder,
    'rewardCode': rewardCode,
    'createdAt': createdAt,
    'rewardedAt': rewardedAt,
  };
}

/// Widget tests for Referrals (`/more/referrals`).
///
/// Uses only pre-G37 imports so it compiles and fails RED on the pre-G37 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('ReferralsScreen', () {
    testWidgets(
      'sends status filter query, supports paging, and requires and sends a reason when voiding a referral',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final referrals = <Map<String, Object?>>[
          _referralJson(
            id: 'ref-1',
            code: 'PRIYA50',
            status: 'PENDING',
            referrer: const <String, Object?>{
              'id': 'cust-1',
              'name': 'Priya Nair',
              'phone': '+919876501234',
            },
            friend: const <String, Object?>{
              'id': 'cust-2',
              'name': 'Rohan Verma',
              'phone': '+919876505678',
            },
            firstOrder: const <String, Object?>{
              'id': 'ord-101',
              'orderNumber': 'ID00101',
              'status': 'PICKED_UP',
              'totalPaise': 28000,
            },
          ),
          _referralJson(
            id: 'ref-2',
            code: 'KARTHIK50',
            status: 'REWARDED',
            referrer: const <String, Object?>{
              'id': 'cust-3',
              'name': 'Karthikeya Reddy',
              'phone': '+919876509012',
            },
            friend: const <String, Object?>{
              'id': 'cust-4',
              'name': 'Sneha Kulkarni',
              'phone': '+919876503456',
            },
            firstOrder: const <String, Object?>{
              'id': 'ord-102',
              'orderNumber': 'ID00102',
              'status': 'DELIVERED',
              'totalPaise': 34000,
            },
            rewardCode: 'RWD-98A1',
            rewardedAt: '2026-12-09T11:00:00.000Z',
          ),
        ];

        final recordedStatuses = <String?>[];
        final recordedPages = <String?>[];
        Map<String, Object?>? postedVoidBody;
        String? voidedReferralId;

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/referrals' && options.method == 'GET') {
            final status = options.uri.queryParameters['status'];
            final page = options.uri.queryParameters['page'];
            recordedStatuses.add(status);
            recordedPages.add(page);

            final filtered = status == null
                ? List<Map<String, Object?>>.of(referrals)
                : referrals.where((r) => r['status'] == status).toList();

            if (page == '2') {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'items': <Map<String, Object?>>[
                  _referralJson(
                    id: 'ref-page-2',
                    code: 'ANANYA50',
                    status: 'PENDING',
                    referrer: const <String, Object?>{
                      'id': 'cust-9',
                      'name': 'Ananya Das',
                      'phone': '+919876507777',
                    },
                    friend: const <String, Object?>{
                      'id': 'cust-10',
                      'name': 'Vikram Joshi',
                      'phone': '+919876508888',
                    },
                  ),
                ],
                'page': 2,
                'pageSize': 25,
                'total': 26,
              });
            }

            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': filtered,
              'page': 1,
              'pageSize': 25,
              'total': status == null ? 26 : filtered.length,
            });
          }
          if (path.startsWith('/v1/admin/referrals/') &&
              path.endsWith('/void') &&
              options.method == 'POST') {
            final parts = path.split('/');
            voidedReferralId = parts[parts.length - 2];
            postedVoidBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final idx = referrals.indexWhere(
              (r) => r['id'] == voidedReferralId,
            );
            final updated = <String, Object?>{
              ...referrals[idx],
              'status': 'VOID',
            };
            referrals[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.referrals.path,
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

        // 1. Initial load fetches all referrals without status query parameter.
        expect(recordedStatuses.first, isNull);
        expect(find.text('Priya Nair'), findsOneWidget);
        expect(find.text('Karthikeya Reddy'), findsOneWidget);

        // 2. Load more fetches page 2.
        final loadMoreBtn = find.byKey(
          const ValueKey<String>('referrals-load-more'),
        );
        expect(loadMoreBtn, findsOneWidget);
        await tester.tap(loadMoreBtn);
        await tester.pumpAndSettle();
        expect(recordedPages, contains('2'));
        expect(find.text('Ananya Das'), findsOneWidget);

        // 3. Status filter queries ?status=REWARDED then ?status=PENDING then all.
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('referrals-status-REWARDED')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('referrals-status-REWARDED')),
        );
        await tester.pumpAndSettle();
        expect(recordedStatuses.last, 'REWARDED');
        expect(find.text('Karthikeya Reddy'), findsOneWidget);
        expect(find.text('Priya Nair'), findsNothing);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('referrals-status-PENDING')),
        );

        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('referrals-status-PENDING')),
        );
        await tester.pumpAndSettle();
        expect(recordedStatuses.last, 'PENDING');
        expect(find.text('Priya Nair'), findsOneWidget);
        expect(find.text('Karthikeya Reddy'), findsNothing);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('referrals-status-ALL')),
        );

        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('referrals-status-ALL')),
        );
        await tester.pumpAndSettle();
        expect(recordedStatuses.last, isNull);

        // 4. Voiding requires a reason (confirm button disabled until >= 3 chars) and sends reason to API.
        await tester.tap(
          find.byKey(const ValueKey<String>('referrals-void-ref-1')),
        );
        await tester.pumpAndSettle();

        final reasonInput = find.byKey(
          const ValueKey<String>('referrals-void-reason-input'),
        );
        final confirmBtnFinder = find.byKey(
          const ValueKey<String>('referrals-void-confirm-button'),
        );
        expect(reasonInput, findsOneWidget);

        // Tapping confirm with empty/short reason must NOT post.
        await tester.tap(confirmBtnFinder);
        await tester.pumpAndSettle();
        expect(voidedReferralId, isNull);

        await tester.enterText(
          reasonInput,
          'Self-referral using second SIM at same flat',
        );
        await tester.pump();

        await tester.tap(confirmBtnFinder);
        await tester.pumpAndSettle();

        expect(voidedReferralId, 'ref-1');
        expect(postedVoidBody, <String, Object?>{
          'reason': 'Self-referral using second SIM at same flat',
        });
        expect(
          find.byKey(const ValueKey<String>('referrals-void-ref-1')),
          findsNothing,
        );
      },
    );
  });
}
