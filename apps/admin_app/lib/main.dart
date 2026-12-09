import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/env.dart';
import 'core/crash_log.dart';
import 'features/push/notification_channels.dart';
import 'firebase_options.dart';

/// Held for the lifetime of the process so crash breadcrumbs show lifecycle transitions before an OS kill.
AppLifecycleListener? _lifecycleListener;

/// Disables silent background provider retries so screens surface explicit Retry controls.
Duration? noAutomaticRetry(int retryCount, Object error) => null;

/// Wraps [IronDostAdminApp] in its root [ProviderScope].
Widget buildAdminRoot({
  List<Override> overrides = const [],
  ThemeMode themeMode = ThemeMode.system,
}) {
  return ProviderScope(
    retry: noAutomaticRetry,
    overrides: overrides,
    child: IronDostAdminApp(themeMode: themeMode),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    final problem = AppEnv.releaseProblem;
    if (problem != null) {
      throw StateError(
        'Release build with a non-production configuration: $problem. '
        'Build with --dart-define=FLAVOR=prod, --dart-define=FIREBASE_ENABLED=true, '
        'and an https API_BASE_URL.',
      );
    }
  }
  if (AppEnv.firebaseEnabled) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  await setUpCrashReporting(firebaseEnabled: AppEnv.firebaseEnabled);
  await Future.wait<void>([
    initializeDateFormatting('en_IN'),
    if (AppEnv.firebaseEnabled) createNotificationChannels(),
  ]);
  runApp(buildAdminRoot());
  _lifecycleListener ??= AppLifecycleListener(
    onStateChange: (state) => CrashLog.log('lifecycle ${state.name}'),
  );
}
