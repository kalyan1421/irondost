import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/crash_log.dart';
import '../../core/version.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../auth/auth_repository.dart';

/// Whether [storeUrl] is a non-empty `https://` URL.
bool hasStoreUrl(String? storeUrl) {
  final trimmed = storeUrl?.trim();
  if (trimmed == null || trimmed.isEmpty) return false;
  final uri = Uri.tryParse(trimmed);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Callback invoked when tapping an Update button (overridable in tests).
typedef StoreLinkLauncher = Future<void> Function(Uri uri);

final storeLinkLauncherProvider = Provider<StoreLinkLauncher>(
  (_) => (_) async {},
);

/// Result of comparing the installed build against `GET /v1/app-versions` for `ClientApp.admin`.
@immutable
class AppVersionCheck {
  const AppVersionCheck({required this.installedVersion, this.policy});

  final String installedVersion;
  final AppVersionDto? policy;

  /// Installed version is older than `minVersion`: block the app until updated.
  bool get updateRequired =>
      policy != null &&
      compareVersions(installedVersion, policy!.minVersion) < 0;

  /// Installed version satisfies `minVersion` but is older than `latestVersion`: show a dismissible banner.
  bool get updateAvailable =>
      policy != null &&
      !updateRequired &&
      compareVersions(installedVersion, policy!.latestVersion) < 0;
}

/// Fetches `GET /v1/app-versions?app=ADMIN&platform=...` once signed in.
final appVersionCheckProvider = FutureProvider<AppVersionCheck>((ref) async {
  final user = ref.watch(currentAdminUserProvider);
  final packageInfo = await ref.watch(packageInfoProvider.future);
  if (user == null) {
    return AppVersionCheck(installedVersion: packageInfo.version);
  }

  final api = ref.watch(adminApiProvider);
  final platform = defaultTargetPlatform == TargetPlatform.iOS
      ? DevicePlatform.ios
      : DevicePlatform.android;

  try {
    final Object? raw = await api.openapi.appVersionsControllerGet(
      app: ClientApp.admin,
      platform: platform,
    );
    final policy = raw is Map<Object?, Object?>
        ? AppVersionDto.fromJson(Map<String, Object?>.from(raw))
        : null;
    return AppVersionCheck(
      installedVersion: packageInfo.version,
      policy: policy,
    );
  } on Object catch (error) {
    CrashLog.log(
      'app-versions unavailable: ${ApiFailure.from(error).kind.name}',
    );
    return AppVersionCheck(installedVersion: packageInfo.version);
  }
});

/// Persists which optional `latestVersion` was dismissed on this device.
class UpdatePromptStore {
  const UpdatePromptStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const String storageKey = 'irondost_admin_dismissed_update_v1';

  final FlutterSecureStorage _storage;

  Future<String?> readDismissedVersion() async {
    try {
      return await _storage.read(key: storageKey);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveDismissedVersion(String version) async {
    try {
      await _storage.write(key: storageKey, value: version);
    } on MissingPluginException {
      // In-memory state still tracks dismissal during tests.
    } on PlatformException {
      // Best-effort persistence.
    }
  }
}

final updatePromptStoreProvider = Provider<UpdatePromptStore>(
  (_) => const UpdatePromptStore(),
);

final dismissedUpdateVersionProvider =
    NotifierProvider<DismissedUpdateVersionNotifier, String?>(
      DismissedUpdateVersionNotifier.new,
    );

class DismissedUpdateVersionNotifier extends Notifier<String?> {
  @override
  String? build() {
    final store = ref.watch(updatePromptStoreProvider);
    unawaited(
      store.readDismissedVersion().then((stored) {
        if (stored != null && ref.mounted && state == null) {
          state = stored;
        }
      }),
    );
    return null;
  }

  Future<void> dismiss(String latestVersion) async {
    state = latestVersion;
    await ref
        .read(updatePromptStoreProvider)
        .saveDismissedVersion(latestVersion);
  }
}

/// Whether the optional update banner should display for [check] and [dismissedVersion].
bool shouldShowUpdateBanner({
  required AppVersionCheck? check,
  required String? dismissedVersion,
}) {
  if (check == null || !check.updateAvailable) return false;
  final latest = check.policy!.latestVersion;
  if (dismissedVersion != null &&
      compareVersions(latest, dismissedVersion) <= 0) {
    return false;
  }
  return true;
}

/// Wraps the signed-in admin shell: blocks completely when below `minVersion`,
/// or displays a dismissible banner when below `latestVersion`.
class AdminUpdateGate extends ConsumerWidget {
  const AdminUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final check = ref.watch(appVersionCheckProvider).value;
    if (check != null && check.updateRequired) {
      return UpdateRequiredScreen(check: check);
    }
    return child;
  }
}

/// Full-screen blocking prompt shown when the installed build is below `minVersion`.
class UpdateRequiredScreen extends ConsumerWidget {
  const UpdateRequiredScreen({super.key, required this.check});

  final AppVersionCheck check;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final policy = check.policy!;
    final customMessage = policy.message?.trim();
    final body = (customMessage != null && customMessage.isNotEmpty)
        ? customMessage
        : l10n.updateRequiredBody(check.installedVersion, policy.minVersion);
    final storeUrl = policy.storeUrl;
    final showStoreButton = hasStoreUrl(storeUrl);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s5,
              vertical: IdSpace.s8,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.system_update_alt,
                        size: 30,
                        color: c.onPrimarySoft,
                      ),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.updateRequiredTitle,
                      style: t.headline,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s2),
                  Text(
                    body,
                    style: t.body.copyWith(color: c.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  if (showStoreButton) ...[
                    const SizedBox(height: IdSpace.s5),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey<String>('update-required-action'),
                        onPressed: () {
                          final uri = Uri.parse(storeUrl!.trim());
                          unawaited(ref.read(storeLinkLauncherProvider)(uri));
                        },
                        child: Text(l10n.updateActionButton),
                      ),
                    ),
                  ],
                  const SizedBox(height: IdSpace.s3),
                  TextButton(
                    onPressed: () =>
                        unawaited(ref.read(authRepositoryProvider).signOut()),
                    child: Text(l10n.meSignOutButton),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dismissible banner shown above the active tab when `minVersion <= installed < latestVersion`.
class UpdatePromptBanner extends ConsumerWidget {
  const UpdatePromptBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final check = ref.watch(appVersionCheckProvider).value;
    final dismissed = ref.watch(dismissedUpdateVersionProvider);
    if (!shouldShowUpdateBanner(check: check, dismissedVersion: dismissed)) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final policy = check!.policy!;
    final latestVersion = policy.latestVersion;
    final customMessage = policy.message?.trim();
    final body = (customMessage != null && customMessage.isNotEmpty)
        ? customMessage
        : l10n.updateBannerBody(latestVersion);
    final storeUrl = policy.storeUrl;
    final showStoreButton = hasStoreUrl(storeUrl);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s2,
          IdSpace.s4,
          IdSpace.s2,
        ),
        child: IdCard(
          key: const ValueKey<String>('update-prompt-banner'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s2,
            IdSpace.s3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        borderRadius: BorderRadius.circular(IdRadius.lg),
                      ),
                      child: Icon(
                        Icons.system_update_alt,
                        size: IdSize.iconMd,
                        color: c.onPrimarySoft,
                      ),
                    ),
                  ),
                  const SizedBox(width: IdSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(l10n.updateBannerTitle, style: t.title),
                        ),
                        const SizedBox(height: IdSpace.s1),
                        Text(body, style: t.body.copyWith(color: c.textMuted)),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey<String>('update-banner-dismiss'),
                    tooltip: l10n.updateDismissTooltip,
                    icon: Icon(
                      Icons.close,
                      size: IdSize.iconMd,
                      color: c.textMuted,
                    ),
                    onPressed: () {
                      unawaited(
                        ref
                            .read(dismissedUpdateVersionProvider.notifier)
                            .dismiss(latestVersion),
                      );
                    },
                  ),
                ],
              ),
              if (showStoreButton) ...[
                const SizedBox(height: IdSpace.s3),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: IdSpace.s2),
                  child: FilledButton(
                    key: const ValueKey<String>('update-banner-action'),
                    onPressed: () {
                      final uri = Uri.parse(storeUrl!.trim());
                      unawaited(ref.read(storeLinkLauncherProvider)(uri));
                    },
                    child: Text(l10n.updateActionButton),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
