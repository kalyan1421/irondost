import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../customers/customer_detail_screen.dart';
import '../customers/customers_providers.dart';
import '../order_detail/order_detail_screen.dart';
import 'referrals_providers.dart';
import 'referrals_repository.dart';

/// Referrals screen (`/more/referrals`): status filter chips, paged list, customer/order links, and void with reason.
class ReferralsScreen extends ConsumerStatefulWidget {
  const ReferralsScreen({super.key});

  @override
  ConsumerState<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends ConsumerState<ReferralsScreen> {
  ReferralStatus? _statusFilter;

  void _openCustomer(String customerId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.customerDetail(customerId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CustomerDetailScreen(customerId: customerId),
          ),
        ),
      );
    }
  }

  void _openOrder(String orderId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.orderDetail(orderId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: orderId),
          ),
        ),
      );
    }
  }

  Future<void> _showVoidDialog(AdminReferralDto referral) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _VoidReferralDialog(referral: referral),
    );
    if (reason == null || !mounted) return;

    try {
      await ref
          .read(referralsRepositoryProvider)
          .voidReferral(id: referral.id, reason: reason);
      if (!mounted) return;
      ref.invalidate(customerDetailProvider);
      await ref.read(referralsListProvider(_statusFilter).notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.referralsVoidedSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncReferrals = ref.watch(referralsListProvider(_statusFilter));

    final filters = <(String keySuffix, ReferralStatus? status, String label)>[
      ('ALL', null, l10n.referralsFilterAll),
      ('PENDING', ReferralStatus.pending, l10n.referralsStatusPending),
      ('QUALIFIED', ReferralStatus.qualified, l10n.referralsStatusQualified),
      ('REWARDED', ReferralStatus.rewarded, l10n.referralsStatusRewarded),
      ('VOID', ReferralStatus.valueVoid, l10n.referralsStatusVoid),
    ];

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(l10n.moreReferrals)),
      body: Column(
        children: [
          Material(
            color: c.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    IdSpace.s2,
                    IdSpace.s4,
                    IdSpace.s3,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < filters.length; i++) ...[
                        if (i > 0) const SizedBox(width: IdSpace.s2),
                        ChoiceChip(
                          key: ValueKey<String>(
                            'referrals-status-${filters[i].$1}',
                          ),
                          label: Text(filters[i].$3),
                          selected: _statusFilter == filters[i].$2,
                          onSelected: (_) =>
                              setState(() => _statusFilter = filters[i].$2),
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: c.border),
              ],
            ),
          ),
          Expanded(
            child: switch (asyncReferrals) {
              AsyncData<ReferralsListState>(:final value) =>
                _ReferralsContentView(
                  state: value,
                  hasStatusFilter: _statusFilter != null,
                  onRefresh: () => ref
                      .read(referralsListProvider(_statusFilter).notifier)
                      .refresh(),
                  onOpenCustomer: _openCustomer,
                  onOpenOrder: _openOrder,
                  onVoid: (item) => unawaited(_showVoidDialog(item)),
                  onLoadMore: () => unawaited(
                    ref
                        .read(referralsListProvider(_statusFilter).notifier)
                        .loadNextPage(),
                  ),
                ),
              AsyncError<ReferralsListState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref
                      .read(referralsListProvider(_statusFilter).notifier)
                      .retry(),
                ),
              ),
              _ => Semantics(
                key: const ValueKey<String>('referrals-loading'),
                label: l10n.commonLoading,
                child: Center(
                  child: Text(
                    l10n.commonLoading,
                    style: t.body.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _VoidReferralDialog extends StatefulWidget {
  const _VoidReferralDialog({required this.referral});

  final AdminReferralDto referral;

  @override
  State<_VoidReferralDialog> createState() => _VoidReferralDialogState();
}

class _VoidReferralDialogState extends State<_VoidReferralDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _triedSubmit = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final referrerName = widget.referral.referrer.name?.trim();
    final displayName = (referrerName != null && referrerName.isNotEmpty)
        ? referrerName
        : l10n.commonUnnamedCustomer;
    final rewardCode = widget.referral.rewardCode?.trim();
    final bodyText = (rewardCode != null && rewardCode.isNotEmpty)
        ? l10n.referralsVoidDialogBodyWithReward(displayName, rewardCode)
        : l10n.referralsVoidDialogBodyPending(displayName);
    final trimmedReason = _reasonController.text.trim();
    final isValid = trimmedReason.length >= 3 && trimmedReason.length <= 300;

    return AlertDialog(
      title: Text(l10n.referralsVoidDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(bodyText),
            const SizedBox(height: IdSpace.s4),
            TextField(
              key: const ValueKey<String>('referrals-void-reason-input'),
              controller: _reasonController,
              maxLines: 2,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.referralsVoidReasonLabel,
                hintText: l10n.referralsVoidReasonHint,
                helperText: l10n.referralsVoidReasonHelper,
                errorText: _triedSubmit && !isValid
                    ? l10n.referralsVoidReasonError
                    : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.referralsVoidKeepButton),
        ),
        FilledButton(
          key: const ValueKey<String>('referrals-void-confirm-button'),
          style: FilledButton.styleFrom(
            backgroundColor: c.danger,
            foregroundColor: c.white,
          ),
          onPressed: () {
            if (!isValid) {
              setState(() => _triedSubmit = true);
              return;
            }
            Navigator.of(context).pop(trimmedReason);
          },
          child: Text(l10n.referralsVoidConfirmButton),
        ),
      ],
    );
  }
}

class _ReferralsContentView extends StatelessWidget {
  const _ReferralsContentView({
    required this.state,
    required this.hasStatusFilter,
    required this.onRefresh,
    required this.onOpenCustomer,
    required this.onOpenOrder,
    required this.onVoid,
    required this.onLoadMore,
  });

  final ReferralsListState state;
  final bool hasStatusFilter;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onOpenCustomer;
  final ValueChanged<String> onOpenOrder;
  final ValueChanged<AdminReferralDto> onVoid;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s6),
          children: [
            const SizedBox(height: IdSpace.s8),
            EmptyState(
              icon: Icons.card_giftcard_outlined,
              title: hasStatusFilter
                  ? l10n.referralsEmptyFilteredTitle
                  : l10n.referralsEmptyAllTitle,
              body: l10n.referralsEmptyBody,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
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
            l10n.referralsSubtitle,
            style: t.body.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          for (var i = 0; i < state.items.length; i++) ...[
            if (i > 0) const SizedBox(height: IdSpace.s2),
            _ReferralCard(
              referral: state.items[i],
              onOpenCustomer: onOpenCustomer,
              onOpenOrder: onOpenOrder,
              onVoid: () => onVoid(state.items[i]),
            ),
          ],
          if (state.loadMoreError != null || state.hasMore) ...[
            const SizedBox(height: IdSpace.s3),
            _ReferralsLoadMoreFooter(
              isLoadingMore: state.isLoadingMore,
              loadMoreError: state.loadMoreError,
              onLoadMore: onLoadMore,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReferralCard extends StatelessWidget {
  const _ReferralCard({
    required this.referral,
    required this.onOpenCustomer,
    required this.onOpenOrder,
    required this.onVoid,
  });

  final AdminReferralDto referral;
  final ValueChanged<String> onOpenCustomer;
  final ValueChanged<String> onOpenOrder;
  final VoidCallback onVoid;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final (statusLabel, statusTone) = switch (referral.status) {
      ReferralStatus.pending => (
        l10n.referralsStatusPending,
        StatusTone.warning,
      ),
      ReferralStatus.qualified => (
        l10n.referralsStatusQualified,
        StatusTone.info,
      ),
      ReferralStatus.rewarded => (
        l10n.referralsStatusRewarded,
        StatusTone.success,
      ),
      ReferralStatus.valueVoid ||
      ReferralStatus.$unknown => (l10n.referralsStatusVoid, StatusTone.neutral),
    };

    final rewardCode = referral.rewardCode?.trim();
    final firstOrder = referral.firstOrder;

    return IdCard(
      key: ValueKey<String>('referrals-row-${referral.id}'),
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: IdSpace.s2,
                  runSpacing: IdSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(referral.code, style: t.orderIdLg),
                    StatusChip(label: statusLabel, tone: statusTone),
                  ],
                ),
              ),
              if (referral.status != ReferralStatus.valueVoid)
                TextButton.icon(
                  key: ValueKey<String>('referrals-void-${referral.id}'),
                  onPressed: onVoid,
                  style: TextButton.styleFrom(
                    foregroundColor: c.danger,
                    padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
                  ),
                  icon: const Icon(Icons.block_outlined, size: IdSize.iconSm),
                  label: Text(l10n.referralsVoidButton),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PersonTile(
                  roleLabel: l10n.referralsReferrerLabel,
                  person: referral.referrer,
                  onTap: () => onOpenCustomer(referral.referrer.id),
                ),
              ),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: _PersonTile(
                  roleLabel: l10n.referralsFriendLabel,
                  person: referral.friend,
                  onTap: () => onOpenCustomer(referral.friend.id),
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          if (firstOrder != null)
            InkWell(
              borderRadius: BorderRadius.circular(IdRadius.md),
              onTap: () => onOpenOrder(firstOrder.id),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: IdSpace.s1),
                  child: Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${l10n.referralsFirstOrderLabel}:',
                        style: t.labelSm.copyWith(color: c.textMuted),
                      ),
                      Text(
                        firstOrder.orderNumber,
                        style: t.orderId.copyWith(color: c.primary),
                      ),
                      OrderStatusChip(status: firstOrder.status),
                      Text(
                        formatRupees(firstOrder.totalPaise),
                        style: t.labelSm,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Text(
              l10n.referralsNoOrderYet,
              style: t.caption.copyWith(color: c.textMuted),
            ),
          if (rewardCode != null && rewardCode.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s1),
            Text(l10n.referralsRewardCodeLine(rewardCode), style: t.orderId),
          ],
          const SizedBox(height: IdSpace.s1),
          Text(
            referral.rewardedAt != null
                ? '${l10n.referralsJoinedLine(formatIstDateTime(referral.createdAt))} · ${l10n.referralsRewardedLine(formatIstDateTime(referral.rewardedAt!))}'
                : l10n.referralsJoinedLine(
                    formatIstDateTime(referral.createdAt),
                  ),
            style: t.caption.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.roleLabel,
    required this.person,
    required this.onTap,
  });

  final String roleLabel;
  final ReferralPersonDto person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final trimmedName = person.name?.trim();
    final displayName = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : l10n.commonUnnamedCustomer;

    return InkWell(
      borderRadius: BorderRadius.circular(IdRadius.md),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: IdSpace.s1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(roleLabel, style: t.labelSm.copyWith(color: c.textMuted)),
              const SizedBox(height: 2),
              Text(displayName, style: t.title.copyWith(color: c.primary)),
              Text(
                formatPhone(person.phone, l10n),
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferralsLoadMoreFooter extends StatelessWidget {
  const _ReferralsLoadMoreFooter({
    required this.isLoadingMore,
    required this.loadMoreError,
    required this.onLoadMore,
  });

  final bool isLoadingMore;
  final ApiFailure? loadMoreError;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (loadMoreError != null) {
      return Column(
        children: [
          Text(
            loadMoreError!.userMessage(l10n),
            textAlign: TextAlign.center,
            style: t.caption.copyWith(color: c.danger),
          ),
          const SizedBox(height: IdSpace.s2),
          OutlinedButton.icon(
            key: const ValueKey<String>('referrals-load-more-retry'),
            onPressed: onLoadMore,
            icon: const Icon(Icons.refresh, size: IdSize.iconSm),
            label: Text(l10n.commonRetry),
          ),
        ],
      );
    }

    return Center(
      child: OutlinedButton(
        key: const ValueKey<String>('referrals-load-more'),
        onPressed: onLoadMore,
        child: Text(l10n.referralsLoadMoreButton),
      ),
    );
  }
}
