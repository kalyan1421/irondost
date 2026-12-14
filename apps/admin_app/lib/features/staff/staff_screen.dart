import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../auth/auth_repository.dart';
import 'staff_form_screen.dart';
import 'staff_providers.dart';

/// Staff management screen (`/more/staff`).
///
/// Only `SUPER_ADMIN` can view, add, or edit staff members.
class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  Future<void> _openForm(
    BuildContext context, {
    required UserDto? member,
    required bool isSelf,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => StaffFormScreen(member: member, isSelf: isSelf),
      ),
    );
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(staffListProvider.notifier).refresh();
    } on Object catch (error) {
      if (!context.mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final currentUser = ref.watch(currentAdminUserProvider);
    final isSuperAdmin = currentUser?.role == Role.superAdmin;

    if (!isSuperAdmin) {
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(MoreSection.staff.label(l10n)),
        ),
        body: EmptyState(
          icon: Icons.shield_outlined,
          title: l10n.staffSuperAdminOnlyTitle,
          body: l10n.staffSuperAdminOnlyBody,
        ),
      );
    }

    final staffAsync = ref.watch(staffListProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(MoreSection.staff.label(l10n)),
        actions: [
          IconButton(
            key: const ValueKey<String>('staff-refresh-button'),
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => unawaited(_refresh(context, ref)),
          ),
          IconButton(
            key: const ValueKey<String>('staff-add-button'),
            tooltip: l10n.staffAddButton,
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () =>
                unawaited(_openForm(context, member: null, isSelf: false)),
          ),
        ],
      ),
      body: staffAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          title: l10n.errorDefaultTitle,
          body: ApiFailure.from(error).userMessage(l10n),
          onRetry: () => ref.invalidate(staffListProvider),
        ),
        data: (members) {
          if (members.isEmpty) {
            return EmptyState(
              icon: Icons.shield_outlined,
              title: l10n.staffEmptyTitle,
              body: l10n.staffEmptyBody,
            );
          }

          return RefreshIndicator(
            onRefresh: () => _refresh(context, ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s4,
                IdSpace.s3,
                IdSpace.s4,
                IdSpace.s8,
              ),
              children: [
                Text(
                  l10n.staffSubtitle,
                  style: t.body.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s4),
                for (var i = 0; i < members.length; i++) ...[
                  if (i > 0) const SizedBox(height: IdSpace.s3),
                  _StaffMemberCard(
                    member: members[i],
                    isSelf: members[i].id == currentUser?.id,
                    onEdit: () => unawaited(
                      _openForm(
                        context,
                        member: members[i],
                        isSelf: members[i].id == currentUser?.id,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StaffMemberCard extends StatelessWidget {
  const _StaffMemberCard({
    required this.member,
    required this.isSelf,
    required this.onEdit,
  });

  final UserDto member;
  final bool isSelf;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final rawName = member.name?.trim();
    final displayName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : l10n.staffUnnamed;
    final isSuper = member.role == Role.superAdmin;
    final roleLabel = isSuper ? l10n.roleSuperAdmin : l10n.roleAdmin;
    final telUri = buildTelUri(member.phone);

    return IdCard(
      key: ValueKey<String>('staff-row-${member.id}'),
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: t.title.copyWith(
                        color: member.isActive ? c.text : c.textMuted,
                      ),
                    ),
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      formatPhone(member.phone, l10n),
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      l10n.staffJoinedOn(formatIstDate(member.createdAt)),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              if (telUri != null)
                IconButton(
                  tooltip: l10n.commonCallTooltip(displayName),
                  icon: const Icon(Icons.phone_outlined),
                  onPressed: () => unawaited(launchUrl(telUri)),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (isSelf)
                  StatusChip(label: l10n.staffYouBadge, tone: StatusTone.info),
                StatusChip(
                  label: roleLabel,
                  tone: isSuper ? StatusTone.info : StatusTone.neutral,
                ),
                StatusChip(
                  label: member.isActive
                      ? l10n.staffActiveBadge
                      : l10n.staffInactiveBadge,
                  tone: member.isActive
                      ? StatusTone.success
                      : StatusTone.neutral,
                ),
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  key: ValueKey<String>('staff-edit-${member.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l10n.staffEditButton),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
