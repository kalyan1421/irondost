import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// Real-provider end-to-end flow test:
/// dev sign-in → More → Issues → open → reply.
///
/// Uses only pre-G36 imports/symbols so it compiles and executes RED on the pre-G36 codebase.
void main() {
  testWidgets(
    'dev sign-in -> More -> Issues -> open -> reply',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

      var issueStatus = 'OPEN';
      Map<String, Object?>? postedReplyBody;
      final messages = <Map<String, Object?>>[
        <String, Object?>{
          'id': 'msg-initial-1',
          'fromStaff': false,
          'body': 'One dupatta was missing from my delivered bag.',
          'createdAt': '2026-12-10T05:00:00.000Z',
        },
      ];

      Map<String, Object?> buildIssue() {
        return <String, Object?>{
          'id': 'iss-e2e-1',
          'orderId': 'ord-e2e-99',
          'orderNumber': 'ID00999',
          'category': 'MISSING_ITEM',
          'status': issueStatus,
          'description': 'Dupatta missing from silk kurta set.',
          'photoUrls': const <String>[],
          'firstResponseDueAt': '2026-12-10T10:00:00.000Z',
          'acknowledgedAt': issueStatus == 'OPEN'
              ? null
              : '2026-12-10T06:02:00.000Z',
          'resolvedAt': null,
          'resolutionNote': null,
          'compensationPaise': null,
          'handledById': issueStatus == 'OPEN'
              ? null
              : '6f1c2d3e-0000-4000-8000-000000000001',
          'refundId': null,
          'createdAt': '2026-12-10T04:55:00.000Z',
          'updatedAt': '2026-12-10T05:00:00.000Z',
          'messages': List<Map<String, Object?>>.of(messages),
        };
      }

      final adapter = FakeHttpClientAdapter((options) {
        final path = options.uri.path;

        if (path == '/v1/auth/session') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'id': '6f1c2d3e-0000-4000-8000-000000000001',
            'phone': '+919000000001',
            'phoneVerified': true,
            'name': 'Owner',
            'email': 'owner@irondost.in',
            'role': 'SUPER_ADMIN',
            'isActive': true,
            'isProfileComplete': true,
            'offersPush': false,
            'createdAt': '2026-12-01T00:00:00.000Z',
          });
        }

        if (path == '/v1/app-versions') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'app': 'ADMIN',
            'platform': 'ANDROID',
            'minVersion': '1.0.0',
            'latestVersion': '1.0.0',
            'storeUrl': null,
            'message': null,
          });
        }

        if (path == '/v1/admin/dashboard') {
          return FakeHttpClientAdapter.json(
            testDashboardJson(openIssues: issueStatus == 'OPEN' ? 1 : 0),
          );
        }

        if (path == '/v1/admin/orders' && options.method == 'GET') {
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        }

        if (path == '/v1/admin/issues' && options.method == 'GET') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'items': <Map<String, Object?>>[buildIssue()],
            'page': 1,
            'pageSize': 25,
            'total': 1,
          });
        }

        if (path == '/v1/admin/issues/iss-e2e-1' && options.method == 'GET') {
          return FakeHttpClientAdapter.json(buildIssue());
        }

        if (path == '/v1/admin/issues/iss-e2e-1/messages' &&
            options.method == 'POST') {
          postedReplyBody =
              jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
          messages.add(<String, Object?>{
            'id': 'msg-reply-2',
            'fromStaff': true,
            'body': postedReplyBody!['body'],
            'createdAt': '2026-12-10T06:02:00.000Z',
          });
          issueStatus = 'ACKNOWLEDGED';
          return FakeHttpClientAdapter.json(buildIssue(), statusCode: 201);
        }

        if (path == '/v1/admin/orders/ord-e2e-99' && options.method == 'GET') {
          return FakeHttpClientAdapter.json(
            testOrderJson(id: 'ord-e2e-99', orderNumber: 'ID00999'),
          );
        }

        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            httpClientAdapterProvider.overrideWithValue(adapter),
            istClockProvider.overrideWithValue(() => fixedUtc),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // 1. Dev sign-in through real AuthRepository + Dio + GoRouter.
      expect(find.byType(SignInScreen), findsOneWidget);
      final devPhoneField = find.byKey(
        const ValueKey<String>('sign-in-dev-phone'),
      );
      final devSubmit = find.byKey(
        const ValueKey<String>('sign-in-dev-submit'),
      );
      await tester.ensureVisible(devSubmit);
      await tester.enterText(devPhoneField, '9000000001');
      await tester.tap(devSubmit);
      await tester.pumpAndSettle();
      expect(find.byType(TodayScreen), findsOneWidget);

      // 2. Tap More tab -> tap Issues.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('More'),
        ),
      );
      await tester.pumpAndSettle();

      final issuesRow = find.byKey(const ValueKey<String>('more-issues'));
      await tester.ensureVisible(issuesRow);
      await tester.tap(issuesRow);
      await tester.pumpAndSettle();

      // 3. Open the issue from the Issues list.
      expect(find.text('ID00999'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('issues-row-iss-e2e-1')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Dupatta missing from silk kurta set.'),
        findsOneWidget,
      );
      expect(
        find.text('One dupatta was missing from my delivered bag.'),
        findsOneWidget,
      );

      // 4. Enter and send reply.
      final replyInput = find.byKey(
        const ValueKey<String>('issue-reply-input'),
      );
      final sendBtn = find.byKey(
        const ValueKey<String>('issue-reply-send-button'),
      );
      await tester.ensureVisible(replyInput);
      await tester.enterText(
        replyInput,
        'We located the dupatta on rack B4 and will deliver it this evening.',
      );
      await tester.pump();

      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(postedReplyBody, <String, Object?>{
        'body':
            'We located the dupatta on rack B4 and will deliver it this evening.',
      });
      expect(
        find.text(
          'We located the dupatta on rack B4 and will deliver it this evening.',
        ),
        findsOneWidget,
      );
      expect(find.text('In progress'), findsWidgets);
    },
  );
}
