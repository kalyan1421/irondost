import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// Widget tests for App versions (`/more/app-versions`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  group('AppVersionsScreen', () {
    testWidgets(
      'requires strong acknowledgement confirm before PUTting updated app version payload',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn(
          user: testAdminUser(role: Role.superAdmin),
        );
        addTearDown(auth.dispose);

        final savedByKey = <String, Map<String, Object?>>{
          'CUSTOMER:IOS': <String, Object?>{
            'app': 'CUSTOMER',
            'platform': 'IOS',
            'minVersion': '1.0.0',
            'latestVersion': '1.2.0',
            'storeUrl': 'https://apps.apple.com/in/app/irondost/id100',
            'message': null,
          },
        };
        final getQueries = <Map<String, String>>[];
        final putBodies = <Map<String, Object?>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/app-versions' && options.method == 'GET') {
            final qp = Map<String, String>.of(options.uri.queryParameters);
            getQueries.add(qp);
            final key = '${qp['app']}:${qp['platform']}';
            return FakeHttpClientAdapter.json(savedByKey[key]);
          }
          if (path == '/v1/app-versions' && options.method == 'PUT') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            putBodies.add(body);
            final key = '${body['app']}:${body['platform']}';
            final stored = <String, Object?>{
              'app': body['app'],
              'platform': body['platform'],
              'minVersion': body['minVersion'],
              'latestVersion': body['latestVersion'],
              'storeUrl': body['storeUrl'],
              'message': body['message'],
            };
            savedByKey[key] = stored;
            return FakeHttpClientAdapter.json(stored);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.appVersions.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('iPhone (App Store)'), findsOneWidget);
        expect(find.text('Android (Google Play)'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('app-versions-app-PARTNER')),
          findsNothing,
        );

        // Edit iOS versions, store URL, and message.
        await tester.enterText(
          find.byKey(const ValueKey<String>('app-versions-min-IOS')),
          '2.1.0',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('app-versions-latest-IOS')),
          '2.2.0',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('app-versions-url-IOS')),
          'https://apps.apple.com/in/app/irondost/id999',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('app-versions-message-IOS')),
          'Faster booking flow',
        );
        await tester.pump();

        final saveIosBtn = find.byKey(
          const ValueKey<String>('app-versions-save-IOS'),
        );
        await tester.ensureVisible(saveIosBtn);
        await tester.tap(saveIosBtn);
        await tester.pumpAndSettle();

        // Strong confirm opens; PUT has not happened yet.
        expect(find.textContaining('2.1.0'), findsWidgets);
        expect(putBodies, isEmpty);

        final confirmSaveBtn = find.byKey(
          const ValueKey<String>('app-versions-confirm-save'),
        );
        // Tapping Save before ticking acknowledgement checkbox must NOT send PUT.
        await tester.tap(confirmSaveBtn);
        await tester.pumpAndSettle();
        expect(putBodies, isEmpty);

        await tester.tap(
          find.byKey(const ValueKey<String>('app-versions-confirm-ack')),
        );
        await tester.pumpAndSettle();
        await tester.tap(confirmSaveBtn);
        await tester.pumpAndSettle();

        expect(putBodies, hasLength(1));
        expect(putBodies.single, <String, Object?>{
          'app': 'CUSTOMER',
          'platform': 'IOS',
          'minVersion': '2.1.0',
          'latestVersion': '2.2.0',
          'storeUrl': 'https://apps.apple.com/in/app/irondost/id999',
          'message': 'Faster booking flow',
        });

        // Switching to Admin app chip queries app=ADMIN.
        final adminAppChip = find.byKey(
          const ValueKey<String>('app-versions-app-ADMIN'),
        );
        await tester.ensureVisible(adminAppChip);
        await tester.tap(adminAppChip);
        await tester.pumpAndSettle();
        expect(getQueries.any((q) => q['app'] == 'ADMIN'), isTrue);
      },
    );
  });
}
