import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/design/widgets/status_chip.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  Widget buildMeApp({
    required AuthRepository auth,
    required String flavor,
    required RealtimeStatus realtimeStatus,
  }) {
    return ProviderScope(
      retry: noAutomaticRetry,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        realtimeStatusProvider.overrideWithValue(realtimeStatus),
      ],
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        locale: englishLocale,
        supportedLocales: supportedAppLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MeScreen(flavor: flavor),
      ),
    );
  }

  group('MeScreen', () {
    testWidgets('hides Environment chip in prod flavor and shows it in dev', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildMeApp(
          auth: auth,
          flavor: 'prod',
          realtimeStatus: RealtimeStatus.connected,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(StatusChip, 'prod'), findsNothing);
      expect(find.textContaining('IronDost Admin ·'), findsNothing);

      await tester.pumpWidget(
        buildMeApp(
          auth: auth,
          flavor: 'dev',
          realtimeStatus: RealtimeStatus.connected,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(StatusChip, 'dev'), findsOneWidget);
    });

    testWidgets(
      'renders green, amber, and grey status dots for connected, connecting, and off states',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        Color dotColor() {
          final container = tester.widget<Container>(
            find.byKey(const ValueKey<String>('me-live-updates-dot')),
          );
          return (container.decoration! as BoxDecoration).color!;
        }

        await tester.pumpWidget(
          buildMeApp(
            auth: auth,
            flavor: 'dev',
            realtimeStatus: RealtimeStatus.connected,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(en.meLiveUpdatesConnected), findsOneWidget);
        expect(dotColor(), IdColors.light.success);

        await tester.pumpWidget(
          buildMeApp(
            auth: auth,
            flavor: 'dev',
            realtimeStatus: RealtimeStatus.connecting,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(en.meLiveUpdatesConnecting), findsOneWidget);
        expect(dotColor(), IdColors.light.warning);

        await tester.pumpWidget(
          buildMeApp(
            auth: auth,
            flavor: 'dev',
            realtimeStatus: RealtimeStatus.off,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(en.meLiveUpdatesDisconnected), findsOneWidget);
        expect(dotColor(), IdColors.light.textMuted);
      },
    );
  });
}
