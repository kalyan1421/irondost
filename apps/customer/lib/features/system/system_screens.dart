import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../addresses/addresses_controller.dart';
import '../auth/session.dart';
import '../startup/startup.dart';
import '../support/support.dart';
import '../../l10n/l10n.dart';

/// Shown while the app checks the API and the saved sign-in. If that takes a while (the API wakes slowly after a quiet
/// spell), it says so instead of leaving a bare logo.
class LaunchScreen extends StatefulWidget {
  const LaunchScreen({super.key});

  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends State<LaunchScreen> {
  Timer? _slow;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    _slow = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _showHint = true);
    });
  }

  @override
  void dispose() {
    _slow?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surface,
      body: Stack(
        children: [
          const Center(child: BrandLogo(height: 32)),
          if (_showHint)
            Positioned(
              left: IdSpace.s5,
              right: IdSpace.s5,
              bottom: IdSpace.s12,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  context.l10n.systemScreensGettingReady,
                  textAlign: TextAlign.center,
                  style: context.text.body.copyWith(color: c.textMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// No internet, or the API is down. Retries whatever failed.
class UnavailableScreen extends ConsumerWidget {
  const UnavailableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(startupProvider);
    final session = ref.watch(sessionProvider);
    // The saved addresses can fail on their own (right after sign-in, the first load after the name screen).
    final addresses = ref.watch(addressesProvider);
    final error = startup.error ?? session.error ?? addresses.error;
    final failure = error == null ? null : ApiFailure.from(error);
    final retrying = startup.isLoading || session.isLoading || (addresses.hasError && addresses.isLoading);

    void retry() {
      if (startup.hasError) {
        ref.invalidate(startupProvider);
      } else if (session.hasError) {
        ref.read(sessionProvider.notifier).retry();
      } else {
        // Retrying the session would not reload these: the same customer is still signed in, so nothing would change.
        ref.invalidate(addressesProvider);
      }
    }

    final offline = failure?.isConnectivity ?? false;
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: offline
          ? StateView(
              icon: LucideIcons.wifiOff,
              title: context.l10n.systemScreensOfflineTitle,
              body: context.l10n.systemScreensOfflineBody,
              primary: IdButton(
                label: context.l10n.commonTryAgain,
                icon: LucideIcons.refreshCw,
                loading: retrying,
                expand: true,
                onPressed: retry,
              ),
            )
          : StateView(
              icon: LucideIcons.cloudOff,
              tone: StateTone.primary,
              title: context.l10n.systemScreensDownTitle,
              body: context.l10n.systemScreensDownBody,
              primary: IdButton(
                label: context.l10n.commonTryAgain,
                icon: LucideIcons.refreshCw,
                loading: retrying,
                expand: true,
                onPressed: retry,
              ),
              secondary: IdButton.outline(
                label: context.l10n.systemScreensCall(IndianPhone.display(Support.fallbackPhone)),
                icon: LucideIcons.phone,
                expand: true,
                onPressed: () => Support.dial(Support.fallbackPhone, context: context),
              ),
            ),
    );
  }
}

/// This build is below the minimum version.
class UpdateScreen extends ConsumerWidget {
  const UpdateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(startupProvider).value;
    final version = startup?.version;
    final storeUrl = version?.storeUrl;
    Future<void> openStore() async {
      var opened = false;
      try {
        final uri = storeUrl == null ? null : Uri.tryParse(storeUrl);
        if (uri != null) {
          opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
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
    }

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: StateView(
        icon: LucideIcons.download,
        tone: StateTone.primary,
        title: context.l10n.systemScreensUpdateTitle,
        body: version?.message ?? context.l10n.systemScreensUpdateBody,
        caption: storeUrl == null
            ? context.l10n.systemScreensUpdateLinkUnavailable
            : context.l10n.systemScreensVersions(startup!.installedVersion, version!.latestVersion),
        primary: IdButton(
          label: context.l10n.systemScreensUpdateNow,
          expand: true,
          onPressed: storeUrl == null ? null : openStore,
        ),
        secondary: IdButton.outline(
          label: context.l10n.systemScreensContactSupport,
          expand: true,
          onPressed: () => Support.dial(Support.of(ref).phone, context: context),
        ),
      ),
    );
  }
}

/// Staff disabled the account, or a staff number opened the customer app.
class PausedScreen extends ConsumerWidget {
  const PausedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final support = Support.of(ref);
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: StateView(
        icon: LucideIcons.circlePause,
        tone: StateTone.warning,
        title: context.l10n.systemScreensPausedTitle,
        body: context.l10n.systemScreensPausedBody,
        primary: IdButton(
          label: context.l10n.systemScreensCall(IndianPhone.display(support.phone)),
          icon: LucideIcons.phone,
          expand: true,
          onPressed: () => Support.dial(support.phone, context: context, fallback: support),
        ),
        secondary: support.email == null
            ? null
            : IdButton.outline(
                label: context.l10n.systemScreensEmailSupport,
                icon: LucideIcons.mail,
                expand: true,
                onPressed: () => Support.mail(support.email!, context: context, fallback: support),
              ),
        tertiary: IdButton.text(
          label: context.l10n.systemScreensLogOut,
          expand: true,
          onPressed: () => ref.read(sessionProvider.notifier).signOut(),
        ),
      ),
    );
  }
}
