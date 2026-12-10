import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import 'banner_form_screen.dart';
import 'banners_providers.dart';
import 'banners_repository.dart';

/// Banners screen (`/more/banners`): home carousel image previews, sort order, tap target, active toggle, and CRUD.
class BannersScreen extends ConsumerStatefulWidget {
  const BannersScreen({super.key});

  @override
  ConsumerState<BannersScreen> createState() => _BannersScreenState();
}

class _BannersScreenState extends ConsumerState<BannersScreen> {
  final Set<String> _busyIds = <String>{};

  Future<void> _openForm({BannerDto? existing, int nextSortOrder = 0}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            BannerFormScreen(existing: existing, nextSortOrder: nextSortOrder),
      ),
    );
    if (saved != true || !mounted) return;
    await ref.read(bannersListProvider.notifier).refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(context.l10n.bannerSavedSnack)));
  }

  Future<void> _toggleActive(BannerDto banner) async {
    if (_busyIds.contains(banner.id)) return;
    final l10n = context.l10n;
    final nextActive = !banner.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bannerConfirmToggleTitle),
        content: Text(l10n.bannerConfirmToggleBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('banners-confirm-action-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.bannerConfirmActionButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(banner.id));
    try {
      await ref
          .read(bannersRepositoryProvider)
          .toggleBannerActive(id: banner.id, isActive: nextActive);
      if (!mounted) return;
      await ref.read(bannersListProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l10n.bannerSavedSnack)));
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(banner.id));
      }
    }
  }

  Future<void> _deleteBanner(BannerDto banner) async {
    if (_busyIds.contains(banner.id)) return;
    final l10n = context.l10n;
    final c = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bannerDeleteTitle),
        content: Text(l10n.bannerDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('banners-delete-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: c.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.bannerDeleteConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(banner.id));
    try {
      await ref.read(bannersRepositoryProvider).deleteBanner(banner.id);
      if (!mounted) return;
      await ref.read(bannersListProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.bannerDeletedSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(banner.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncBanners = ref.watch(bannersListProvider);
    final nextSortOrder = asyncBanners.value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreBanners),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: TextButton.icon(
              key: const ValueKey<String>('banners-add-button'),
              onPressed: () =>
                  unawaited(_openForm(nextSortOrder: nextSortOrder)),
              icon: const Icon(Icons.add, size: IdSize.iconSm),
              label: Text(l10n.bannerAddButton),
            ),
          ),
        ],
      ),
      body: switch (asyncBanners) {
        AsyncData<List<BannerDto>>(:final value) =>
          value.isEmpty
              ? RefreshIndicator(
                  onRefresh: () =>
                      ref.read(bannersListProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(IdSpace.s6),
                    children: [
                      const SizedBox(height: IdSpace.s8),
                      EmptyState(
                        icon: Icons.image_outlined,
                        title: l10n.bannerEmptyTitle,
                        body: l10n.bannerEmptyBody,
                        action: FilledButton.icon(
                          onPressed: () => unawaited(_openForm()),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.bannerAddButton),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(bannersListProvider.notifier).refresh(),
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
                        l10n.bannerSubtitle,
                        style: t.body.copyWith(color: c.textMuted),
                      ),
                      const SizedBox(height: IdSpace.s3),
                      for (var i = 0; i < value.length; i++) ...[
                        if (i > 0) const SizedBox(height: IdSpace.s3),
                        _BannerCard(
                          banner: value[i],
                          isBusy: _busyIds.contains(value[i].id),
                          onToggleActive: () =>
                              unawaited(_toggleActive(value[i])),
                          onEdit: () =>
                              unawaited(_openForm(existing: value[i])),
                          onDelete: () => unawaited(_deleteBanner(value[i])),
                        ),
                      ],
                    ],
                  ),
                ),
        AsyncError<List<BannerDto>>(:final error) => ErrorState(
          body: ApiFailure.from(error).userMessage(l10n),
          onRetry: () =>
              unawaited(ref.read(bannersListProvider.notifier).retry()),
        ),
        _ => Semantics(
          key: const ValueKey<String>('banners-loading'),
          label: l10n.commonLoading,
          child: Center(
            child: Text(
              l10n.commonLoading,
              style: t.body.copyWith(color: c.textMuted),
            ),
          ),
        ),
      },
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.banner,
    required this.isBusy,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  final BannerDto banner;
  final bool isBusy;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final title = banner.title?.trim();
    final hasTitle = title != null && title.isNotEmpty;
    final link = banner.linkUrl?.trim();
    final hasLink = link != null && link.isNotEmpty;

    return IdCard(
      key: ValueKey<String>('banners-card-${banner.id}'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(IdRadius.card),
            ),
            child: Container(
              color: c.surfaceSoft,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  resolveAdminImageUrl(banner.imageUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(
                      Icons.image_outlined,
                      size: IdSize.iconLg,
                      color: c.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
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
                            hasTitle ? title : l10n.bannerUntitled,
                            style: t.title,
                          ),
                          const SizedBox(height: IdSpace.s1),
                          Wrap(
                            spacing: IdSpace.s2,
                            runSpacing: IdSpace.s1,
                            children: [
                              StatusChip(
                                label: banner.isActive
                                    ? l10n.bannerActiveBadge
                                    : l10n.bannerHiddenBadge,
                                tone: banner.isActive
                                    ? StatusTone.success
                                    : StatusTone.neutral,
                              ),
                              StatusChip(
                                label: l10n.bannerSortOrderBadge(
                                  '${banner.sortOrder.toInt()}',
                                ),
                                tone: StatusTone.neutral,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      key: ValueKey<String>('banners-active-${banner.id}'),
                      value: banner.isActive,
                      onChanged: isBusy ? null : (_) => onToggleActive(),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s2),
                Text(
                  hasLink ? l10n.bannerLinkLine(link) : l10n.bannerNoLinkLine,
                  style: t.caption.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s1),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      key: ValueKey<String>('banners-edit-${banner.id}'),
                      onPressed: isBusy ? null : onEdit,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: IdSpace.s3,
                        ),
                      ),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: IdSize.iconSm,
                      ),
                      label: Text(l10n.bannerEditTitle),
                    ),
                    TextButton.icon(
                      key: ValueKey<String>('banners-delete-${banner.id}'),
                      onPressed: isBusy ? null : onDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: c.danger,
                        padding: const EdgeInsets.symmetric(
                          horizontal: IdSpace.s3,
                        ),
                      ),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: IdSize.iconSm,
                      ),
                      label: Text(l10n.catalogueDeleteConfirmButton),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
