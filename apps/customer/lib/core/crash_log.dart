import 'package:flutter/widgets.dart';

/// Breadcrumbs for the next crash report. A no-op until main() connects Crashlytics, so tests need nothing.
abstract final class CrashLog {
  static void Function(String message) sink = _ignore;
  static void log(String message) => sink(message);
  static void _ignore(String _) {}
}

/// Records which screen becomes visible so a crash report shows where the customer was, without parameters or PII.
class CrashLogObserver extends NavigatorObserver {
  void _screen(Route<dynamic>? route) {
    final name = route?.settings.name;
    CrashLog.log('screen ${name == null || name.isEmpty ? '?' : name}');
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _screen(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _screen(newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _screen(previousRoute);
}
