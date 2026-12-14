import 'dart:async';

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

export '../../features/app_versions/app_versions_screen.dart';
export '../../features/audit/audit_screen.dart';
export '../../features/auth/sign_in_screen.dart';
export '../../features/banners/banners_screen.dart';
export '../../features/campaigns/campaigns_screen.dart';
export '../../features/catalogue/catalogue_screen.dart';
export '../../features/customers/customer_detail_screen.dart';
export '../../features/customers/customers_screen.dart';
export '../../features/delivery/delivery_screen.dart';
export '../../features/dues/dues_screen.dart';
export '../../features/insights/insights_screen.dart';
export '../../features/issues/issue_detail_screen.dart';
export '../../features/issues/issues_screen.dart';
export '../../features/new_order/new_order_screen.dart';
export '../../features/notification_log/notification_log_screen.dart';
export '../../features/order_detail/order_detail_screen.dart';
export '../../features/orders/orders_screen.dart';
export '../../features/outside_area/outside_area_screen.dart';
export '../../features/payments/payment_mix_screen.dart';
export '../../features/payments/payments_screen.dart';
export '../../features/pickup/pickup_screen.dart';
export '../../features/promotions/promotions_screen.dart';
export '../../features/referrals/referrals_screen.dart';
export '../../features/settings/settings_screen.dart';
export '../../features/staff/staff_screen.dart';
export '../../features/today/today_screen.dart';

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
      appBar: AppBar(titleSpacing: 0, title: Text(title)),
      body: EmptyState(
        icon: section.icon,
        title: l10n.placeholderEmptyTitle,
        body: l10n.placeholderEmptyBody,
      ),
    );
  }
}

/// Me tab (`/me`): signed-in staff details, role chip, app version, live-updates status dot, and Sign out.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key, this.flavor = AppEnv.flavor});

  final String flavor;

  bool get _isProd => flavor == 'prod';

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
    final user = ref.watch(currentAdminUserProvider);
    final packageInfo = ref.watch(packageInfoProvider).value;
    final realtimeStatus = ref.watch(realtimeStatusProvider);

    final versionLabel = packageInfo == null
        ? '1.0.0'
        : (packageInfo.buildNumber.isEmpty
              ? packageInfo.version
              : '${packageInfo.version}+${packageInfo.buildNumber}');

    final (liveIcon, liveLabel, liveDotColor) = switch (realtimeStatus) {
      RealtimeStatus.connected => (
        Icons.sync,
        l10n.meLiveUpdatesConnected,
        c.success,
      ),
      RealtimeStatus.connecting => (
        Icons.sync,
        l10n.meLiveUpdatesConnecting,
        c.warning,
      ),
      RealtimeStatus.off => (
        Icons.sync_disabled,
        l10n.meLiveUpdatesDisconnected,
        c.textMuted,
      ),
    };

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
            trailing: _isProd
                ? null
                : StatusChip(label: flavor, tone: StatusTone.info),
          ),
          IdListGroup(
            children: [
              IdListRow(
                icon: Icons.info_outline,
                label: l10n.meVersionLabel,
                value: _isProd
                    ? versionLabel
                    : l10n.meVersionFlavorValue(versionLabel, flavor),
                showChevron: false,
              ),
              IdListRow(
                icon: liveIcon,
                label: liveLabel,
                trailing: ExcludeSemantics(
                  child: Container(
                    key: const ValueKey<String>('me-live-updates-dot'),
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: liveDotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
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
