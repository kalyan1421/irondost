import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/startup/update_prompt.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  AppVersionDto versionPolicy({
    required String minVersion,
    required String latestVersion,
    String? storeUrl,
    String? message,
  }) {
    return AppVersionDto(
      app: ClientApp.admin,
      platform: DevicePlatform.android,
      minVersion: minVersion,
      latestVersion: latestVersion,
      storeUrl: storeUrl,
      message: message,
    );
  }

  group('Update prompt & blocking gate', () {
    testWidgets(
      'blocks with "Update IronDost Admin" when installed build is below minVersion',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        // Empty storeUrl: action button is hidden.
        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              appVersionCheckProvider.overrideWith(
                (_) async => AppVersionCheck(
                  installedVersion: '1.0.0',
                  policy: versionPolicy(
                    minVersion: '1.2.0',
                    latestVersion: '1.3.0',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(UpdateRequiredScreen), findsOneWidget);
        expect(find.text('Update IronDost Admin'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('update-required-action')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'shows Update action button on blocking screen when storeUrl is configured',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final openedUris = <Uri>[];

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              storeLinkLauncherProvider.overrideWithValue((uri) async {
                openedUris.add(uri);
              }),
              appVersionCheckProvider.overrideWith(
                (_) async => AppVersionCheck(
                  installedVersion: '1.0.0',
                  policy: versionPolicy(
                    minVersion: '1.1.0',
                    latestVersion: '1.2.0',
                    storeUrl: 'https://play.google.com/store/apps/details?id=com.irondost.admin',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final actionButton = find.byKey(
          const ValueKey<String>('update-required-action'),
        );
        expect(actionButton, findsOneWidget);
        await tester.tap(actionButton);
        await tester.pump();
        expect(openedUris, hasLength(1));
      },
    );

    testWidgets(
      'shows dismissible banner when installed build is below latestVersion',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              appVersionCheckProvider.overrideWith(
                (_) async => AppVersionCheck(
                  installedVersion: '1.2.0',
                  policy: versionPolicy(
                    minVersion: '1.1.0',
                    latestVersion: '1.3.0',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TodayScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('update-prompt-banner')),
          findsOneWidget,
        );
        expect(find.text(en.updateBannerTitle), findsOneWidget);
        // Store URL is empty -> Update button hidden on banner too.
        expect(
          find.byKey(const ValueKey<String>('update-banner-action')),
          findsNothing,
        );

        // Dismissing hides the banner.
        await tester.tap(
          find.byKey(const ValueKey<String>('update-banner-dismiss')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('update-prompt-banner')),
          findsNothing,
        );
      },
    );

    testWidgets('shows nothing when installed build is current', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            appVersionCheckProvider.overrideWith(
              (_) async => AppVersionCheck(
                installedVersion: '1.3.0',
                policy: versionPolicy(
                  minVersion: '1.1.0',
                  latestVersion: '1.3.0',
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byType(UpdateRequiredScreen), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('update-prompt-banner')),
        findsNothing,
      );
    });
  });
}
