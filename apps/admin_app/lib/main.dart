import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/env.dart';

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
        'Build with --dart-define=FLAVOR=prod and an https API_BASE_URL.',
      );
    }
  }
  await initializeDateFormatting('en_IN');
  runApp(buildAdminRoot());
}
