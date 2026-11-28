import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show PlatformDispatcher, kDebugMode, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/env.dart';
import 'app/provider_retry.dart';
import 'features/basket/basket.dart';
import 'features/push/notification_channels.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    final problem = AppEnv.releaseProblem;
    if (problem != null) throw StateError('Release build with a development configuration: $problem. Build with --dart-define-from-file=env/prod.json.');
  }
  final (_, _, prefs) = await (
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    initializeDateFormatting('en_IN'),
    SharedPreferences.getInstance(),
  ).wait;
  await _setUpCrashReporting();
  await createNotificationChannels();
  runApp(
    ProviderScope(
      retry: noAutomaticRetry,
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const IronDostApp(),
    ),
  );
}

/// Debug builds report crashes only with `--dart-define=CRASHLYTICS_DEBUG=true` (to force a test crash for the
/// Firebase console). No user identifier is ever set, so crash data stays "not linked" to a person.
const _crashlyticsInDebug = bool.fromEnvironment('CRASHLYTICS_DEBUG');

Future<void> _setUpCrashReporting() async {
  final crashlytics = FirebaseCrashlytics.instance;
  final enabled = !kDebugMode || _crashlyticsInDebug;
  await crashlytics.setCrashlyticsCollectionEnabled(enabled);
  if (!enabled) return;
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    unawaited(crashlytics.recordFlutterFatalError(details));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };
}
