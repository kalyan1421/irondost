import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _issueJson({
  String id = 'iss-101',
  String orderId = 'ord-501',
  String orderNumber = 'ID00501',
  String category = 'DAMAGED',
  String status = 'OPEN',
  String description = 'Collar stitching came loose on one white linen shirt.',
  List<String> photoUrls = const <String>[],
  String? firstResponseDueAt = '2026-12-10T10:00:00.000Z',
  String? acknowledgedAt,
  String? resolvedAt,
  String? resolutionNote,
  int? compensationPaise,
  String? handledById,
  String? refundId,
  List<Map<String, Object?>> messages = const <Map<String, Object?>>[],
}) {
  return <String, Object?>{
    'id': id,
    'orderId': orderId,
    'orderNumber': orderNumber,
    'category': category,
    'status': status,
    'description': description,
    'photoUrls': photoUrls,
    'firstResponseDueAt': firstResponseDueAt,
    'acknowledgedAt': acknowledgedAt,
    'resolvedAt': resolvedAt,
    'resolutionNote': resolutionNote,
    'compensationPaise': compensationPaise,
    'handledById': handledById,
    'refundId': refundId,
    'createdAt': '2026-12-10T04:00:00.000Z',
    'updatedAt': '2026-12-10T04:00:00.000Z',
    'messages': messages,
  };
}

/// Widget tests for Issues list (`/more/issues`) and Issue detail (`/more/issues/:id`).
///
/// Uses only pre-G36 imports so it compiles and executes RED on the pre-G36 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('IssuesScreen and IssueDetailScreen', () {
    testWidgets(
      'queries by status filter, blocks empty reply, sends reply & refreshes, sends status PATCH body, refreshes on realtime event, and links to order',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn(
          user: testAdminUser(id: 'admin-1', name: 'Asha Rao'),
        );
        addTearDown(auth.dispose);
        final realtime = FakeRealtimeSource();

        final listQueries = <Map<String, String>>[];
        var issueStatus = 'OPEN';
        String? savedResolutionNote;
        int? savedCompensationPaise;
        final messages = <Map<String, Object?>>[
          <String, Object?>{
            'id': 'msg-1',
            'fromStaff': false,
            'body': 'Please check the photo I attached.',
            'createdAt': '2026-12-10T04:05:00.000Z',
          },
        ];
        Map<String, Object?>? postedMessageBody;
        Map<String, Object?>? patchedIssueBody;

        Map<String, Object?> currentIssue() => _issueJson(
          id: 'iss-101',
          orderId: 'ord-501',
          orderNumber: 'ID00501',
          category: 'DAMAGED',
          status: issueStatus,
          resolutionNote: savedResolutionNote,
          compensationPaise: savedCompensationPaise,
          messages: List<Map<String, Object?>>.of(messages),
        );

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/issues' && options.method == 'GET') {
            listQueries.add(
              Map<String, String>.of(options.uri.queryParameters),
            );
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[currentIssue()],
              'page': 1,
              'pageSize': 25,
              'total': 1,
            });
          }
          if (path == '/v1/admin/issues/iss-101' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(currentIssue());
          }
          if (path == '/v1/admin/issues/iss-101/messages' &&
              options.method == 'POST') {
            postedMessageBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            messages.add(<String, Object?>{
              'id': 'msg-2',
              'fromStaff': true,
              'body': postedMessageBody!['body'],
              'createdAt': '2026-12-10T06:01:00.000Z',
            });
            issueStatus = 'ACKNOWLEDGED';
            return FakeHttpClientAdapter.json(currentIssue(), statusCode: 201);
          }
          if (path == '/v1/admin/issues/iss-101' && options.method == 'PATCH') {
            patchedIssueBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            issueStatus =
                (patchedIssueBody!['status'] as String?) ?? issueStatus;
            savedResolutionNote =
                (patchedIssueBody!['resolutionNote'] as String?) ??
                savedResolutionNote;
            savedCompensationPaise =
                (patchedIssueBody!['compensationPaise'] as int?) ??
                savedCompensationPaise;
            return FakeHttpClientAdapter.json(currentIssue());
          }
          if (path == '/v1/admin/orders/ord-501' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(id: 'ord-501', orderNumber: 'ID00501'),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.issues.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              realtimeSourceProvider.overrideWithValue(realtime),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. Default status query is OPEN ("New").
        expect(listQueries.first['status'], 'OPEN');
        expect(find.text('ID00501'), findsOneWidget);

        // Switch status filter to ACKNOWLEDGED ("In progress") -> status=ACKNOWLEDGED.
        listQueries.clear();
        await tester.tap(
          find.byKey(const ValueKey<String>('issues-status-ACKNOWLEDGED')),
        );
        await tester.pumpAndSettle();
        expect(listQueries.last['status'], 'ACKNOWLEDGED');

        // Switch status filter to ALL -> status omitted.
        listQueries.clear();
        final allPill = find.byKey(const ValueKey<String>('issues-status-ALL'));
        await tester.ensureVisible(allPill);
        await tester.tap(allPill);
        await tester.pumpAndSettle();
        expect(listQueries.last.containsKey('status'), isFalse);

        // 2. Open issue detail.
        await tester.tap(
          find.byKey(const ValueKey<String>('issues-row-iss-101')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Collar stitching came loose on one white linen shirt.'),
          findsOneWidget,
        );
        expect(find.text('Please check the photo I attached.'), findsOneWidget);

        // 3. Empty or whitespace-only reply is blocked.
        final replyInput = find.byKey(
          const ValueKey<String>('issue-reply-input'),
        );
        final sendReplyBtn = find.byKey(
          const ValueKey<String>('issue-reply-send-button'),
        );
        expect(tester.widget<FilledButton>(sendReplyBtn).onPressed, isNull);
        await tester.enterText(replyInput, '   ');
        await tester.pump();
        expect(tester.widget<FilledButton>(sendReplyBtn).onPressed, isNull);

        // 4. Non-empty reply posts trimmed body and refreshes thread.
        await tester.enterText(
          replyInput,
          '  We inspected the shirt and will repair the collar free of charge.  ',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(sendReplyBtn).onPressed, isNotNull);

        await tester.ensureVisible(sendReplyBtn);
        await tester.tap(sendReplyBtn);
        await tester.pumpAndSettle();

        expect(postedMessageBody, <String, Object?>{
          'body': 'We inspected the shirt and will repair the collar free of charge.',
        });
        expect(
          find.text(
            'We inspected the shirt and will repair the collar free of charge.',
          ),
          findsOneWidget,
        );

        // 5. Realtime IssueUpdatedEvent refreshes the open thread live.
        messages.add(<String, Object?>{
          'id': 'msg-3',
          'fromStaff': false,
          'body': 'Thank you for checking so quickly!',
          'createdAt': '2026-12-10T06:03:00.000Z',
        });
        realtime.latestConnection.eventsController.add(
          const IssueUpdatedEvent(orderId: 'ord-501', issueId: 'iss-101'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Thank you for checking so quickly!'), findsOneWidget);

        // 6. Status change to RESOLVED requires resolution note and sends right PATCH body.
        final resolvedOption = find.byKey(
          const ValueKey<String>('issue-next-status-RESOLVED'),
        );
        await tester.ensureVisible(resolvedOption);
        await tester.tap(resolvedOption);
        await tester.pump();

        final saveStatusBtn = find.byKey(
          const ValueKey<String>('issue-save-status-button'),
        );
        // Closing without a 3+ char resolution note is blocked.
        expect(tester.widget<FilledButton>(saveStatusBtn).onPressed, isNull);

        final resolutionInput = find.byKey(
          const ValueKey<String>('issue-resolution-note-input'),
        );
        await tester.ensureVisible(resolutionInput);
        await tester.enterText(
          resolutionInput,
          'Collar re-stitched by master tailor and ₹50 goodwill credit agreed.',
        );
        final remedyInput = find.byKey(
          const ValueKey<String>('issue-remedy-input'),
        );
        await tester.ensureVisible(remedyInput);
        await tester.enterText(remedyInput, '50');
        await tester.pump();

        expect(tester.widget<FilledButton>(saveStatusBtn).onPressed, isNotNull);
        await tester.ensureVisible(saveStatusBtn);
        await tester.tap(saveStatusBtn);
        await tester.pumpAndSettle();

        expect(patchedIssueBody, <String, Object?>{
          'status': 'RESOLVED',
          'resolutionNote': 'Collar re-stitched by master tailor and ₹50 goodwill credit agreed.',
          'compensationPaise': 5000,
        });

        // 7. Link to the order opens OrderDetailScreen.
        final openOrderBtn = find.byKey(
          const ValueKey<String>('issue-open-order-button'),
        );
        await tester.tap(openOrderBtn);
        await tester.pumpAndSettle();
        expect(find.byType(OrderDetailScreen), findsOneWidget);
      },
    );
  });
}
