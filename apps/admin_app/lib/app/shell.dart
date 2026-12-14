import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../features/push/push_handler.dart';
import '../features/realtime/realtime.dart';
import '../features/startup/update_prompt.dart';
import '../l10n/l10n.dart';
import 'router.dart';

/// Five-tab bottom navigation shell: Today, Orders, New order, More, Me.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;

    // Maintain Socket.IO live updates and post-sign-in push registration while the shell is active.
    ref
      ..watch(realtimeClientProvider)
      ..watch(pushCoordinatorProvider)
      ..listen<String?>(pushTapProvider, (_, route) {
        if (route == null) return;
        ref.read(pushTapProvider.notifier).clear();
        context.go(route);
      });

    final pendingPushRoute = ref.watch(pushTapProvider);
    if (pendingPushRoute != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (ref.read(pushTapProvider) != pendingPushRoute) return;
        ref.read(pushTapProvider.notifier).clear();
        context.go(pendingPushRoute);
      });
    }

    final check = ref.watch(appVersionCheckProvider).value;
    final dismissed = ref.watch(dismissedUpdateVersionProvider);
    final showBanner = shouldShowUpdateBanner(
      check: check,
      dismissedVersion: dismissed,
    );

    // Five destinations share the bar: allow text scaling up to 130% so narrow 360 px screens never overflow.
    final clampedScaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.3);

    final Widget body = showBanner
        ? Column(
            children: [
              const UpdatePromptBanner(),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: shell,
                ),
              ),
            ],
          )
        : shell;

    return AdminUpdateGate(
      child: Scaffold(
        body: body,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: Builder(
            builder: (navContext) => MediaQuery(
              data: MediaQuery.of(navContext)
                  .removePadding(removeTop: true)
                  .copyWith(textScaler: clampedScaler),
              child: NavigationBar(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: (index) => shell.goBranch(
                  index,
                  initialLocation: index == shell.currentIndex,
                ),
                destinations: [
                  for (final tab in AdminTab.values)
                    NavigationDestination(
                      key: ValueKey<String>('admin-tab-${tab.name}'),
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon),
                      label: tab.label(l10n),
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
