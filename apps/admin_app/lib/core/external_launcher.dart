import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Launches external `tel:` and `https:` (Google Maps) URIs. Overridable in tests.
typedef ExternalUriLauncher = Future<bool> Function(Uri uri);

final externalUriLauncherProvider = Provider<ExternalUriLauncher>(
  (_) => (Uri uri) {
    final mode = uri.scheme == 'tel'
        ? LaunchMode.platformDefault
        : LaunchMode.externalApplication;
    return launchUrl(uri, mode: mode);
  },
);
