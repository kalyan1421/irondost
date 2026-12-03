import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/store_link.dart';
import '../../core/version.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../analytics/analytics.dart';
import '../basket/basket.dart' show sharedPreferencesProvider;
import '../home/home_layout.dart';
import 'startup.dart';

/// Persists the `latestVersion` the customer dismissed on Home, per device (not per user).
class UpdatePromptStore {
  const UpdatePromptStore(this._prefs);

  static const key = 'dismissed_update_version_v1';

  final SharedPreferences? _prefs;

  String? readDismissedVersion() => _prefs?.getString(key);

  Future<void> saveDismissedVersion(String version) async {
    await _prefs?.setString(key, version);
  }
}

final updatePromptStoreProvider = Provider<UpdatePromptStore>((ref) {
  SharedPreferences? prefs;
  try {
    prefs = ref.watch(sharedPreferencesProvider);
  } catch (_) {
    prefs = null;
  }
  return UpdatePromptStore(prefs);
});

/// The highest `latestVersion` dismissed on this device, or null when nothing was dismissed.
final dismissedUpdateVersionProvider =
    NotifierProvider<DismissedUpdateVersion, String?>(DismissedUpdateVersion.new);

class DismissedUpdateVersion extends Notifier<String?> {
  @override
  String? build() => ref.watch(updatePromptStoreProvider).readDismissedVersion();

  Future<void> dismiss(String latestVersion) async {
    state = latestVersion;
    await ref.read(updatePromptStoreProvider).saveDismissedVersion(latestVersion);
  }
}

/// Tracks which `latestVersion` has already logged `update_prompt_shown` in this session.
class _ShownUpdatePromptVersion extends Notifier<String?> {
  @override
  String? build() => null;

  bool markShown(String version) {
    if (state == version) return false;
    state = version;
    return true;
  }
}

final _shownUpdatePromptVersionProvider =
    NotifierProvider<_ShownUpdatePromptVersion, String?>(_ShownUpdatePromptVersion.new);

/// Whether the soft Home update card should show for [startup] and [dismissedVersion].
bool shouldShowUpdateBanner({
  required Startup? startup,
  required String? dismissedVersion,
}) {
  if (startup == null) return false;
  final version = startup.version;
  if (version == null) return false;
  if (!startup.updateAvailable || startup.updateRequired) return false;
  if (!hasStoreUrl(version.storeUrl)) return false;
  if (dismissedVersion != null &&
      compareVersions(version.latestVersion, dismissedVersion) <= 0) {
    return false;
  }
  return true;
}

/// Compact dismissible card at the top of Home when a newer optional version is in the store.
class UpdatePromptBanner extends ConsumerStatefulWidget {
  const UpdatePromptBanner({super.key});

  @override
  ConsumerState<UpdatePromptBanner> createState() => _UpdatePromptBannerState();
}

class _UpdatePromptBannerState extends ConsumerState<UpdatePromptBanner> {
  String? _scheduledVersion;

  void _scheduleShownLog(String latestVersion) {
    if (_scheduledVersion == latestVersion) return;
    _scheduledVersion = latestVersion;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final marked = ref
          .read(_shownUpdatePromptVersionProvider.notifier)
          .markShown(latestVersion);
      if (marked) {
        ref.read(analyticsProvider).log(
          UpdateEvents.shown,
          {'latest_version': latestVersion},
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final startup = ref.watch(startupProvider).value;
    final dismissed = ref.watch(dismissedUpdateVersionProvider);
    if (!shouldShowUpdateBanner(startup: startup, dismissedVersion: dismissed)) {
      return const SizedBox.shrink();
    }

    final version = startup!.version!;
    final latestVersion = version.latestVersion;
    final storeUrl = version.storeUrl;
    _scheduleShownLog(latestVersion);

    final c = context.colors;
    final t = context.text;
    final customMessage = version.message?.trim();
    final bodyText = (customMessage != null && customMessage.isNotEmpty)
        ? customMessage
        : context.l10n.updatePromptBody;

    return Padding(
      padding: const EdgeInsets.only(bottom: homeSectionGap),
      child: IdCard(
        padding: const EdgeInsetsDirectional.fromSTEB(
          IdSpace.s4,
          IdSpace.s3,
          IdSpace.s2,
          IdSpace.s4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(top: IdSpace.s1),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        borderRadius: BorderRadius.circular(IdRadius.tile),
                      ),
                      child: Icon(
                        LucideIcons.download,
                        size: IdSize.iconMd,
                        color: c.onPrimarySoft,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: IdSpace.s1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            context.l10n.updatePromptTitle,
                            style: t.title,
                          ),
                        ),
                        const SizedBox(height: IdSpace.s1),
                        Text(
                          bodyText,
                          style: t.body.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.updatePromptDismiss,
                  icon: Icon(
                    LucideIcons.x,
                    size: IdSize.iconMd,
                    color: c.textMuted,
                  ),
                  onPressed: () {
                    ref.read(analyticsProvider).log(
                      UpdateEvents.dismissed,
                      {'latest_version': latestVersion},
                    );
                    unawaited(
                      ref
                          .read(dismissedUpdateVersionProvider.notifier)
                          .dismiss(latestVersion),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: IdSpace.s3),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: IdSpace.s2),
              child: IdButton(
                label: context.l10n.updatePromptAction,
                onPressed: () {
                  ref.read(analyticsProvider).log(
                    UpdateEvents.tapped,
                    {'latest_version': latestVersion},
                  );
                  unawaited(openStoreLink(context, storeUrl));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
