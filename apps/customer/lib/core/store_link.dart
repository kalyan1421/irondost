import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';

/// Opens an app store URL outside the app. Overridden in tests so no real URLs are opened.
typedef StoreLinkLauncher = Future<bool> Function(Uri uri);

final storeLinkLauncherProvider = Provider<StoreLinkLauncher>(
  (_) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Whether [storeUrl] is non-null and non-blank.
bool hasStoreUrl(String? storeUrl) {
  final trimmed = storeUrl?.trim();
  return trimmed != null && trimmed.isNotEmpty;
}

/// Opens [storeUrl] in the external store application; shows a snackbar if it could not be opened.
Future<bool> openStoreLink(BuildContext context, String? storeUrl) async {
  var opened = false;
  try {
    final trimmed = storeUrl?.trim();
    final uri = (trimmed == null || trimmed.isEmpty) ? null : Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      final launch = ProviderScope.containerOf(context, listen: false).read(storeLinkLauncherProvider);
      opened = await launch(uri);
    }
  } catch (_) {
    // A missing store application should leave a useful recovery path.
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.systemScreensUpdateLinkFailed,
        ),
      ),
    );
  }
  return opened;
}
