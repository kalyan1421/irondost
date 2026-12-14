import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import 'promotion_form_screen.dart';
import 'promotions_models.dart';
import 'promotions_providers.dart';
import 'promotions_repository.dart';

/// Promotions screen (`/more/promotions`): coupon codes, referral rules, validation, toggles, and CRUD.
class PromotionsScreen extends ConsumerStatefulWidget {
  const PromotionsScreen({super.key});

  @override
  ConsumerState<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends ConsumerState<PromotionsScreen> {
  bool _includeRewards = false;
  final Set<String> _busyIds = <String>{};

  Future<void> _openForm({PromotionDto? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PromotionFormScreen(existing: existing),
      ),
    );
    if (saved != true || !mounted) return;
    await ref.read(promotionsListProvider(_includeRewards).notifier).refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(context.l10n.promoSavedSnack)));
  }

  Future<void> _toggleActive(PromotionDto promo) async {
    if (_busyIds.contains(promo.id)) return;
    final l10n = context.l10n;
    final nextActive = !promo.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          l10n.promoConfirmToggleTitle(
            promo.code,
            nextActive
                ? l10n.promoConfirmToggleOnWord
                : l10n.promoConfirmToggleOffWord,
          ),
        ),
        content: Text(l10n.promoConfirmToggleBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('promotions-confirm-action-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.promoConfirmActionButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(promo.id));
    try {
      await ref
          .read(promotionsRepositoryProvider)
          .togglePromotionActive(id: promo.id, isActive: nextActive);
      if (!mounted) return;
      await ref
          .read(promotionsListProvider(_includeRewards).notifier)
          .refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l10n.promoSavedSnack)));
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(promo.id));
      }
    }
  }

  Future<void> _deletePromotion(PromotionDto promo) async {
    if (_busyIds.contains(promo.id)) return;
    final l10n = context.l10n;
    final c = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.promoDeleteTitle(promo.code)),
        content: Text(l10n.promoDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('promotions-delete-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: c.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.promoDeleteConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(promo.id));
    try {
      final result = await ref
          .read(promotionsRepositoryProvider)
          .deletePromotion(promo.id);
      if (!mounted) return;
      await ref
          .read(promotionsListProvider(_includeRewards).notifier)
          .refresh();
      if (!mounted) return;
      final currentL10n = context.l10n;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.deleted
                  ? currentL10n.promoDeletedSnack
                  : currentL10n.promoDeactivatedSnack,
            ),
          ),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(promo.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final nowUtc = ref.watch(istClockProvider)();
    final asyncPromos = ref.watch(promotionsListProvider(_includeRewards));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.morePromotions),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: TextButton.icon(
              key: const ValueKey<String>('promotions-add-button'),
              onPressed: () => unawaited(_openForm()),
              icon: const Icon(Icons.add, size: IdSize.iconSm),
              label: Text(l10n.promoAddButton),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: c.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    IdSpace.s2,
                    IdSpace.s4,
                    IdSpace.s3,
                  ),
                  child: Wrap(
                    spacing: IdSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        key: const ValueKey<String>(
                          'promotions-include-rewards-chip',
                        ),
                        label: Text(l10n.promoIncludeRewardsFilter),
                        selected: _includeRewards,
                        onSelected: (next) =>
                            setState(() => _includeRewards = next),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: c.border),
              ],
            ),
          ),
          Expanded(
            child: switch (asyncPromos) {
              AsyncData<List<PromotionDto>>(:final value) =>
                value.isEmpty
                    ? RefreshIndicator(
                        onRefresh: () => ref
                            .read(
                              promotionsListProvider(_includeRewards).notifier,
                            )
                            .refresh(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(IdSpace.s6),
                          children: [
                            const SizedBox(height: IdSpace.s8),
                            EmptyState(
                              icon: Icons.percent,
                              title: l10n.promoEmptyTitle,
                              body: l10n.promoEmptyBody,
                              action: FilledButton.icon(
                                onPressed: () => unawaited(_openForm()),
                                icon: const Icon(Icons.add),
                                label: Text(l10n.promoAddButton),
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => ref
                            .read(
                              promotionsListProvider(_includeRewards).notifier,
                            )
                            .refresh(),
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
                              l10n.promoSubtitle,
                              style: t.body.copyWith(color: c.textMuted),
                            ),
                            const SizedBox(height: IdSpace.s3),
                            for (var i = 0; i < value.length; i++) ...[
                              if (i > 0) const SizedBox(height: IdSpace.s2),
                              _PromotionCard(
                                promo: value[i],
                                nowUtc: nowUtc,
                                isBusy: _busyIds.contains(value[i].id),
                                onToggleActive: () =>
                                    unawaited(_toggleActive(value[i])),
                                onEdit: () =>
                                    unawaited(_openForm(existing: value[i])),
                                onDelete: () =>
                                    unawaited(_deletePromotion(value[i])),
                              ),
                            ],
                          ],
                        ),
                      ),
              AsyncError<List<PromotionDto>>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref
                      .read(promotionsListProvider(_includeRewards).notifier)
                      .retry(),
                ),
              ),
              _ => Semantics(
                key: const ValueKey<String>('promotions-loading'),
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

class _PromotionCard extends StatelessWidget {
  const _PromotionCard({
    required this.promo,
    required this.nowUtc,
    required this.isBusy,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  final PromotionDto promo;
  final DateTime nowUtc;
  final bool isBusy;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final isPublic = promo.kind == PromotionKind.public;
    final lifecycle = promotionLifecycleState(promo, nowUtc);
    final (stateLabel, stateTone) = switch (lifecycle) {
      PromotionLifecycleState.live => (l10n.promoStateLive, StatusTone.success),
      PromotionLifecycleState.scheduled => (
        l10n.promoStateScheduled,
        StatusTone.info,
      ),
      PromotionLifecycleState.expired => (
        l10n.promoStateExpired,
        StatusTone.neutral,
      ),
      PromotionLifecycleState.depleted => (
        l10n.promoStateDepleted,
        StatusTone.warning,
      ),
      PromotionLifecycleState.off => (l10n.promoStateOff, StatusTone.neutral),
    };

    final minOrderText = promo.minOrderPaise > 0
        ? l10n.promoMinOrderSummary(formatRupees(promo.minOrderPaise))
        : l10n.promoNoMinOrderSummary;
    final redemptionsText = promo.maxRedemptions != null
        ? l10n.promoRedemptionsCapped(
            '${promo.redemptions.toInt()}',
            '${promo.maxRedemptions!.toInt()}',
          )
        : l10n.promoRedemptionsUnlimited('${promo.redemptions.toInt()}');
    final hasImage =
        promo.imageUrl != null && promo.imageUrl!.trim().isNotEmpty;

    return IdCard(
      key: ValueKey<String>('promotions-row-${promo.id}'),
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
                    Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(promo.code, style: t.orderIdLg),
                        StatusChip(label: stateLabel, tone: stateTone),
                        if (promo.kind == PromotionKind.referralFriend)
                          StatusChip(
                            label: l10n.promoKindSystemBadge,
                            tone: StatusTone.info,
                          )
                        else if (promo.kind == PromotionKind.referralReward)
                          StatusChip(
                            label: l10n.promoKindPersonalBadge,
                            tone: StatusTone.neutral,
                          ),
                      ],
                    ),
                    const SizedBox(height: IdSpace.s1),
                    Text(promo.title, style: t.title),
                  ],
                ),
              ),
              Switch(
                key: ValueKey<String>('promotions-active-${promo.id}'),
                value: promo.isActive,
                onChanged: isBusy ? null : (_) => onToggleActive(),
              ),
            ],
          ),
          if (hasImage) ...[
            const SizedBox(height: IdSpace.s2),
            ClipRRect(
              borderRadius: BorderRadius.circular(IdRadius.sm),
              child: Container(
                height: 110,
                width: double.infinity,
                color: c.surfaceSoft,
                child: Image.network(
                  resolveAdminImageUrl(promo.imageUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Icon(Icons.image_outlined, color: c.textMuted),
                ),
              ),
            ),
          ],
          const SizedBox(height: IdSpace.s2),
          Text(
            '${promotionDiscountSummary(promo, l10n)} · $minOrderText',
            style: t.body.copyWith(color: c.text),
          ),
          const SizedBox(height: 2),
          Text(
            promo.perCustomerLimit != null
                ? '$redemptionsText · ${l10n.promoPerCustomerSummary('${promo.perCustomerLimit!.toInt()}')}'
                : redemptionsText,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.promoValidityWindow(
              formatIstDateTime(promo.validFrom),
              formatIstDateTime(promo.validTo),
            ),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (isPublic) ...[
            const SizedBox(height: IdSpace.s2),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: IdSpace.s1,
                children: [
                  TextButton.icon(
                    key: ValueKey<String>('promotions-edit-${promo.id}'),
                    onPressed: isBusy ? null : onEdit,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: IdSpace.s3,
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: IdSize.iconSm),
                    label: Text(l10n.promoEditButton),
                  ),
                  TextButton.icon(
                    key: ValueKey<String>('promotions-delete-${promo.id}'),
                    onPressed: isBusy ? null : onDelete,
                    style: TextButton.styleFrom(
                      foregroundColor: c.danger,
                      padding: const EdgeInsets.symmetric(
                        horizontal: IdSpace.s3,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: IdSize.iconSm),
                    label: Text(l10n.catalogueDeleteConfirmButton),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              l10n.promoSystemLockedHint,
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
