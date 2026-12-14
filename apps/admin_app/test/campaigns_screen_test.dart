import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _campaignJson({
  required String id,
  required String title,
  required String body,
  String? imageUrl,
  String? link = '/catalogue',
  String audience = 'ALL',
  List<String> pincodes = const <String>[],
  int? inactiveDays,
  String status = 'SENT',
  String scheduledAt = '2026-12-10T05:00:00.000Z',
  String? sentAt = '2026-12-10T05:00:10.000Z',
  int recipientCount = 180,
  int deliveredCount = 142,
  int failedCount = 2,
  int noDeviceCount = 36,
  String? error,
  String? createdByName = 'Asha Rao',
  String createdAt = '2026-12-10T05:00:00.000Z',
}) {
  return <String, Object?>{
    'id': id,
    'title': title,
    'body': body,
    'imageUrl': imageUrl,
    'link': link,
    'audience': audience,
    'pincodes': pincodes,
    'inactiveDays': inactiveDays,
    'status': status,
    'scheduledAt': scheduledAt,
    'sentAt': sentAt,
    'recipientCount': recipientCount,
    'deliveredCount': deliveredCount,
    'failedCount': failedCount,
    'noDeviceCount': noDeviceCount,
    'error': error,
    'createdByName': createdByName,
    'createdAt': createdAt,
  };
}

/// Widget tests for Campaigns (`/more/campaigns`).
///
/// Uses only pre-G37 imports so it compiles and fails RED on the pre-G37 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0); // 2026-12-10 11:30 IST

  group('CampaignsScreen', () {
    testWidgets(
      'fetches audience count, updates live phone preview, posts test send, requires strong confirm with count on send, converts IST schedule to UTC, and cancels scheduled campaign',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final campaigns = <Map<String, Object?>>[
          _campaignJson(
            id: 'camp-sched-1',
            title: 'Evening pickup reminder',
            body: 'Book before 5 PM for tomorrow morning delivery.',
            status: 'SCHEDULED',
            scheduledAt: '2026-12-11T12:30:00.000Z',
            sentAt: null,
            recipientCount: 0,
            deliveredCount: 0,
            failedCount: 0,
            noDeviceCount: 0,
          ),
        ];

        final audienceRequests = <Map<String, Object?>>[];
        final testSendRequests = <Map<String, Object?>>[];
        final createdCampaignRequests = <Map<String, Object?>>[];
        final cancelledCampaignIds = <String>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/campaigns' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              List<Map<String, Object?>>.of(campaigns),
            );
          }
          if (path == '/v1/admin/campaigns/audience-count' &&
              options.method == 'POST') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            audienceRequests.add(body);
            if (body['audience'] == 'AREA') {
              return FakeHttpClientAdapter.json(const <String, Object?>{
                'customers': 64,
                'reachable': 51,
              });
            }
            return FakeHttpClientAdapter.json(const <String, Object?>{
              'customers': 180,
              'reachable': 142,
            });
          }
          if (path == '/v1/admin/campaigns/test' && options.method == 'POST') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            testSendRequests.add(body);
            return FakeHttpClientAdapter.json(const <String, Object?>{
              'delivered': true,
              'devices': 1,
            });
          }
          if (path == '/v1/admin/campaigns' && options.method == 'POST') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            createdCampaignRequests.add(body);
            final isScheduled = body['scheduledAt'] != null;
            final created = _campaignJson(
              id: 'camp-${createdCampaignRequests.length + 1}',
              title: body['title']! as String,
              body: body['body']! as String,
              imageUrl: body['imageUrl'] as String?,
              link: body['link'] as String?,
              audience: body['audience']! as String,
              pincodes:
                  (body['pincodes'] as List<Object?>?)
                      ?.map((e) => e! as String)
                      .toList() ??
                  const <String>[],
              inactiveDays: (body['inactiveDays'] as num?)?.toInt(),
              status: isScheduled ? 'SCHEDULED' : 'SENDING',
              scheduledAt:
                  (body['scheduledAt'] as String?) ??
                  '2026-12-10T06:00:00.000Z',
              sentAt: isScheduled ? null : '2026-12-10T06:00:01.000Z',
            );
            campaigns.insert(0, created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path.startsWith('/v1/admin/campaigns/') &&
              path.endsWith('/cancel') &&
              options.method == 'POST') {
            final parts = path.split('/');
            final id = parts[parts.length - 2];
            cancelledCampaignIds.add(id);
            final idx = campaigns.indexWhere((c) => c['id'] == id);
            final updated = <String, Object?>{
              ...campaigns[idx],
              'status': 'CANCELLED',
            };
            campaigns[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.campaigns.path,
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

        // 1. Initial audience count (ALL) is fetched and rendered.
        expect(audienceRequests, isNotEmpty);
        expect(audienceRequests.first, <String, Object?>{'audience': 'ALL'});
        final countBox = find.byKey(
          const ValueKey<String>('campaign-audience-count'),
        );
        expect(countBox, findsOneWidget);
        expect(
          find.descendant(of: countBox, matching: find.textContaining('142')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: countBox, matching: find.textContaining('180')),
          findsOneWidget,
        );

        // 2. Typing title & body updates the live phone-style preview.
        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-title-input')),
          'Weekend saree spa 20% off',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-body-input')),
          'Use code FESTIVE20 on pickups booked till Sunday night.',
        );
        await tester.pump();

        final preview = find.byKey(
          const ValueKey<String>('campaign-phone-preview'),
        );
        expect(preview, findsOneWidget);
        expect(
          find.descendant(of: preview, matching: find.text('9:41')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: preview,
            matching: find.text('Weekend saree spa 20% off'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: preview,
            matching: find.text(
              'Use code FESTIVE20 on pickups booked till Sunday night.',
            ),
          ),
          findsOneWidget,
        );

        // 3. Switching audience to AREA and entering PIN codes re-fetches audience count.
        await tester.tap(
          find.byKey(const ValueKey<String>('campaign-audience-AREA')),
        );
        await tester.pump();
        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-pincodes-input')),
          '500074, 500035',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(audienceRequests.last, <String, Object?>{
          'audience': 'AREA',
          'pincodes': <String>['500074', '500035'],
        });
        expect(
          find.descendant(of: countBox, matching: find.textContaining('51')),
          findsOneWidget,
        );

        // 4. Test send posts to /v1/admin/campaigns/test ONLY (does not send campaign).
        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-test-phone-input')),
          '+919876543210',
        );
        await tester.pump();
        final testSendBtn = find.byKey(
          const ValueKey<String>('campaign-test-send-button'),
        );
        await tester.ensureVisible(testSendBtn);
        await tester.tap(testSendBtn);
        await tester.pumpAndSettle();

        expect(testSendRequests, hasLength(1));
        expect(testSendRequests.single['phone'], '+919876543210');
        expect(testSendRequests.single['title'], 'Weekend saree spa 20% off');
        expect(createdCampaignRequests, isEmpty);

        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        // 5. Send now opens strong confirm dialog showing the audience count (51).
        final submitBtn = find.byKey(
          const ValueKey<String>('campaign-submit-button'),
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Confirm dialog shows reachable count (51); Cancel does not post.
        expect(find.textContaining('51'), findsWidgets);
        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(createdCampaignRequests, isEmpty);

        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('campaign-confirm-send-button')),
        );
        await tester.pumpAndSettle();

        expect(createdCampaignRequests, hasLength(1));
        expect(
          createdCampaignRequests.first['title'],
          'Weekend saree spa 20% off',
        );
        expect(createdCampaignRequests.first['audience'], 'AREA');
        expect(createdCampaignRequests.first['pincodes'], <String>[
          '500074',
          '500035',
        ]);
        expect(createdCampaignRequests.first['scheduledAt'], isNull);
        expect(
          (createdCampaignRequests.first['clientRequestId'] as String?)
              ?.isNotEmpty,
          isTrue,
        );

        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        // 6. Schedule converts IST time (2026-12-12 18:30 IST -> 2026-12-12T13:00:00.000Z) and sends.
        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-title-input')),
          'Sunday ironing slot open',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-body-input')),
          'Morning slots for Sunday are open now.',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('campaign-audience-ALL')),
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        final whenLater = find.byKey(
          const ValueKey<String>('campaign-when-later'),
        );
        await tester.ensureVisible(whenLater);
        await tester.tap(whenLater);
        await tester.pump();

        await tester.enterText(
          find.byKey(const ValueKey<String>('campaign-schedule-input')),
          '2026-12-12 18:30',
        );
        await tester.pump();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('campaign-confirm-send-button')),
        );
        await tester.pumpAndSettle();

        expect(createdCampaignRequests, hasLength(2));
        expect(
          DateTime.parse(createdCampaignRequests.last['scheduledAt']! as String)
              .toUtc(),
          DateTime.utc(2026, 12, 12, 13, 0),
        );

        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        // 7. Cancel a scheduled campaign in history.
        final cancelSchedBtn = find.byKey(
          const ValueKey<String>('campaign-cancel-camp-sched-1'),
        );
        await tester.ensureVisible(cancelSchedBtn);
        await tester.tap(cancelSchedBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('campaign-cancel-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(cancelledCampaignIds, <String>['camp-sched-1']);
        expect(
          find.byKey(const ValueKey<String>('campaign-cancel-camp-sched-1')),
          findsNothing,
        );
      },
    );
  });
}
