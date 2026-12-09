import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/phone.dart';
import '../../core/version.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/brand_logo.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../features/auth/auth_repository.dart';
import '../../features/realtime/realtime.dart';
import '../../l10n/l10n.dart';
import '../env.dart';
import '../router.dart';

export '../../features/auth/sign_in_screen.dart';

/// Plain splash screen (`/splash`) shown while a saved session is being verified on startup.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authRepositoryProvider);
    final l10n = context.l10n;

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final restoreError = auth.restoreError;
        if (restoreError != null) {
          return Scaffold(
            body: SafeArea(
              child: ErrorState(
                title: l10n.splashRestoreFailedTitle,
                body: restoreError.userMessage(l10n),
                onRetry: () => unawaited(auth.restoreSession()),
              ),
            ),
          );
        }
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandLogo(height: 36),
                SizedBox(height: IdSpace.s6),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Today tab (`/today`) placeholder screen.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabToday)),
      body: EmptyState(
        icon: Icons.today_outlined,
        title: l10n.todayEmptyTitle,
        body: l10n.todayEmptyBody,
      ),
    );
  }
}

/// Orders tab (`/orders`) placeholder screen.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabOrders)),
      body: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.ordersEmptyTitle,
        body: l10n.ordersEmptyBody,
      ),
    );
  }
}

/// Order detail placeholder (`/orders/:id`) opened when tapping an order push notification.
class OrderDetailPlaceholderScreen extends StatelessWidget {
  const OrderDetailPlaceholderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.orderDetailPlaceholderTitle(orderId))),
      body: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.orderDetailPlaceholderTitle(orderId),
        body: l10n.orderDetailPlaceholderBody(orderId),
      ),
    );
  }
}

/// New order tab (`/new`) placeholder screen.
class NewOrderScreen extends StatelessWidget {
  const NewOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabNewOrder)),
      body: EmptyState(
        icon: Icons.add_circle_outline,
        title: l10n.newOrderEmptyTitle,
        body: l10n.newOrderEmptyBody,
      ),
    );
  }
}

/// More tab (`/more`) listing the 16 admin sections grouped by domain.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMore)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        children: [
          for (final group in MoreGroup.values) ...[
            SectionHeader(title: group.label(l10n)),
            IdListGroup(
              children: [
                for (final section in MoreSection.forGroup(group))
                  IdListRow(
                    key: ValueKey<String>('more-${section.slug}'),
                    icon: section.icon,
                    label: section.label(l10n),
                    onTap: () => context.go(section.path),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder screen for each of the 16 sections opened from More.
class MoreSectionScreen extends StatelessWidget {
  const MoreSectionScreen({super.key, required this.section});

  final MoreSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = section.label(l10n);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(
        icon: section.icon,
        title: l10n.placeholderEmptyTitle,
        body: l10n.placeholderEmptyBody(title),
      ),
    );
  }
}

/// Me tab (`/me`): signed-in staff details, role chip, app version + flavor, debug live-updates status, and Sign out.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  static String _initialsFor(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    final first = parts.first[0];
    final second = parts.length > 1 ? parts.last[0] : '';
    return '$first$second'.toUpperCase();
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.meSignOutConfirmTitle),
        content: Text(l10n.meSignOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('me-sign-out-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.meSignOutButton),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final user = ref.watch(currentAdminUserProvider);
    final packageInfo = ref.watch(packageInfoProvider).value;
    final realtimeConnected = ref.watch(realtimeConnectedProvider);

    final versionLabel = packageInfo == null
        ? '1.0.0'
        : (packageInfo.buildNumber.isEmpty
              ? packageInfo.version
              : '${packageInfo.version}+${packageInfo.buildNumber}');

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMe)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s2,
          IdSpace.s4,
          IdSpace.s6,
        ),
        children: [
          if (user == null)
            EmptyState(
              icon: Icons.person_outline,
              title: l10n.meEmptyTitle,
              body: l10n.meEmptyBody,
            )
          else
            _AdminProfileCard(user: user, initials: _initialsFor(user.name)),
          SectionHeader(
            title: l10n.environmentSectionTitle,
            trailing: const StatusChip(
              label: AppEnv.flavor,
              tone: AppEnv.isProd ? StatusTone.success : StatusTone.info,
            ),
          ),
          IdListGroup(
            children: [
              IdListRow(
                icon: Icons.info_outline,
                label: l10n.meVersionLabel,
                value: l10n.meVersionFlavorValue(versionLabel, AppEnv.flavor),
                showChevron: false,
              ),
              if (kDebugMode)
                IdListRow(
                  icon: realtimeConnected ? Icons.sync : Icons.sync_disabled,
                  label: realtimeConnected
                      ? l10n.meLiveUpdatesConnected
                      : l10n.meLiveUpdatesDisconnected,
                  showChevron: false,
                ),
            ],
          ),
          if (user != null) ...[
            const SizedBox(height: IdSpace.s4),
            IdListGroup(
              children: [
                IdListRow(
                  key: const ValueKey<String>('me-sign-out'),
                  icon: Icons.logout,
                  label: l10n.meSignOutButton,
                  destructive: true,
                  showChevron: false,
                  onTap: () => unawaited(_confirmSignOut(context, ref)),
                ),
              ],
            ),
          ],
          const SizedBox(height: IdSpace.s2),
          if (user != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s2),
              child: Text(
                '${l10n.appTitle} · $versionLabel',
                style: t.caption.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminProfileCard extends StatelessWidget {
  const _AdminProfileCard({required this.user, required this.initials});

  final UserDto user;
  final String initials;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final rawName = user.name?.trim();
    final displayName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : l10n.meUnnamedAdmin;
    final email = user.email?.trim();
    final phone = user.phone?.trim();
    final isSuper = user.role == Role.superAdmin;
    final roleLabel = isSuper ? l10n.roleSuperAdmin : l10n.roleAdmin;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.primarySoft,
                shape: BoxShape.circle,
              ),
              child: initials.isNotEmpty
                  ? Text(
                      initials,
                      textScaler: TextScaler.noScaling,
                      style: t.title.copyWith(color: c.onPrimarySoft),
                    )
                  : Icon(
                      Icons.person_outline,
                      size: IdSize.iconLg,
                      color: c.onPrimarySoft,
                    ),
            ),
          ),
          const SizedBox(width: IdSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(displayName, style: t.title),
                if (email != null && email.isNotEmpty) ...[
                  const SizedBox(height: IdSpace.s1),
                  Text(email, style: t.body.copyWith(color: c.textMuted)),
                ],
                if (phone != null && phone.isNotEmpty) ...[
                  const SizedBox(height: IdSpace.s1),
                  Text(
                    IndianPhone.display(phone),
                    style: t.body.copyWith(color: c.textMuted),
                  ),
                ],
                const SizedBox(height: IdSpace.s2),
                StatusChip(
                  label: roleLabel,
                  tone: isSuper ? StatusTone.info : StatusTone.neutral,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
