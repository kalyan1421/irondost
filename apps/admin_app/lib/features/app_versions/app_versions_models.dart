import '../../core/version.dart';
import '../../data/api/export.dart';
import '../../l10n/l10n.dart';

/// Client apps configurable in IronDost Admin (partner app intentionally excluded).
const List<ClientApp> editableClientApps = <ClientApp>[
  ClientApp.customer,
  ClientApp.admin,
];

/// Mobile platforms configurable in IronDost Admin.
const List<DevicePlatform> editablePlatforms = <DevicePlatform>[
  DevicePlatform.ios,
  DevicePlatform.android,
];

const int maxAppVersionMessageLength = 300;

final RegExp _semverPattern = RegExp(r'^\d+\.\d+\.\d+$');

/// Returns `true` when [raw] is a strict 3-part semantic version such as `"2.1.0"`.
bool isValidSemver(String raw) => _semverPattern.hasMatch(raw.trim());

/// Validates app-version form inputs and builds an [UpsertAppVersionDto] when valid.
({UpsertAppVersionDto? dto, String? error}) validateAppVersionInput({
  required ClientApp app,
  required DevicePlatform platform,
  required String minVersion,
  required String latestVersion,
  required String storeUrl,
  required String message,
  required AppLocalizations l10n,
}) {
  final minTrim = minVersion.trim();
  final latestTrim = latestVersion.trim();
  final urlTrim = storeUrl.trim();
  final msgTrim = message.trim();

  if (!isValidSemver(minTrim) || !isValidSemver(latestTrim)) {
    return (dto: null, error: l10n.appVersionsErrorSemver);
  }

  if (compareVersions(minTrim, latestTrim) > 0) {
    return (dto: null, error: l10n.appVersionsErrorMinAboveLatest);
  }

  if (urlTrim.isNotEmpty) {
    final uri = Uri.tryParse(urlTrim);
    if (!urlTrim.startsWith('https://') ||
        uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty) {
      return (dto: null, error: l10n.appVersionsErrorStoreUrl);
    }
  }

  if (msgTrim.length > maxAppVersionMessageLength) {
    return (dto: null, error: l10n.appVersionsErrorMessageTooLong);
  }

  return (
    dto: UpsertAppVersionDto(
      app: app,
      platform: platform,
      minVersion: minTrim,
      latestVersion: latestTrim,
      storeUrl: urlTrim.isEmpty ? null : urlTrim,
      message: msgTrim.isEmpty ? null : msgTrim,
    ),
    error: null,
  );
}
