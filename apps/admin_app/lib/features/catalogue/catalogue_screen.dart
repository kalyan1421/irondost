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
import 'catalogue_providers.dart';
import 'catalogue_repository.dart';
import 'category_form_screen.dart';
import 'item_form_screen.dart';

/// Catalogue and prices screen (`/more/catalogue`): categories, items, rupee prices, images, active toggles, and CRUD.
class CatalogueScreen extends ConsumerStatefulWidget {
  const CatalogueScreen({super.key});

  @override
  ConsumerState<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends ConsumerState<CatalogueScreen> {
  final Set<String> _busyItemIds = <String>{};

  Future<void> _openCategoryForm({
    CatalogCategoryDto? existing,
    int nextSortOrder = 0,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CategoryFormScreen(
          existing: existing,
          nextSortOrder: nextSortOrder,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    await ref.read(catalogueListProvider.notifier).refresh();
    if (!mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.catalogueCategorySavedSnack)));
  }

  Future<void> _openItemForm({
    required List<CatalogCategoryDto> categories,
    String? initialCategoryId,
    CatalogItemDto? existing,
    int nextSortOrder = 0,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ItemFormScreen(
          categories: categories,
          initialCategoryId: initialCategoryId,
          existing: existing,
          nextSortOrder: nextSortOrder,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    await ref.read(catalogueListProvider.notifier).refresh();
    if (!mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.catalogueItemSavedSnack)));
  }

  Future<void> _toggleItemActive(CatalogItemDto item) async {
    if (_busyItemIds.contains(item.id)) return;
    final l10n = context.l10n;
    final nextActive = !item.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.catalogueToggleItemActiveTitle(item.name)),
        content: Text(
          nextActive
              ? l10n.catalogueToggleItemShowBody(item.name)
              : l10n.catalogueToggleItemHideBody(item.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('catalogue-confirm-action-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.catalogueConfirmUpdateButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyItemIds.add(item.id));
    try {
      await ref
          .read(catalogueRepositoryProvider)
          .toggleItemActive(id: item.id, isActive: nextActive);
      if (!mounted) return;
      await ref.read(catalogueListProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.catalogueItemSavedSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyItemIds.remove(item.id));
      }
    }
  }

  Future<void> _deleteCategory(CatalogCategoryDto category) async {
    final l10n = context.l10n;
    final c = context.colors;

    if (category.items.isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.catalogueDeleteCategoryHasItemsNotice(category.name),
            ),
          ),
        );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.catalogueDeleteCategoryTitle(category.name)),
        content: Text(l10n.catalogueDeleteCategoryBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('catalogue-delete-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: c.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.catalogueDeleteConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(catalogueRepositoryProvider).deleteCategory(category.id);
      if (!mounted) return;
      await ref.read(catalogueListProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.catalogueCategoryDeletedSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _deleteItem(CatalogItemDto item) async {
    final l10n = context.l10n;
    final c = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.catalogueDeleteItemTitle(item.name)),
        content: Text(l10n.catalogueDeleteItemBody(item.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('catalogue-delete-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: c.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.catalogueDeleteConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyItemIds.add(item.id));
    try {
      final result = await ref
          .read(catalogueRepositoryProvider)
          .deleteItem(item.id);
      if (!mounted) return;
      await ref.read(catalogueListProvider.notifier).refresh();
      if (!mounted) return;
      final currentL10n = context.l10n;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.deleted
                  ? currentL10n.catalogueItemDeletedSnack
                  : currentL10n.catalogueItemDeactivatedSnack,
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
        setState(() => _busyItemIds.remove(item.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncCategories = ref.watch(catalogueListProvider);
    final loadedCategories = asyncCategories.value;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreCatalogue),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: IconButton(
              key: const ValueKey<String>('catalogue-add-category-button'),
              tooltip: l10n.catalogueAddCategoryButton,
              onPressed: () => unawaited(
                _openCategoryForm(nextSortOrder: loadedCategories?.length ?? 0),
              ),
              icon: const Icon(Icons.create_new_folder_outlined),
            ),
          ),
        ],
      ),
      body: switch (asyncCategories) {
        AsyncData<List<CatalogCategoryDto>>(:final value) =>
          value.isEmpty
              ? RefreshIndicator(
                  onRefresh: () =>
                      ref.read(catalogueListProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(IdSpace.s6),
                    children: [
                      const SizedBox(height: IdSpace.s8),
                      EmptyState(
                        icon: Icons.sell_outlined,
                        title: l10n.catalogueEmptyTitle,
                        body: l10n.catalogueEmptyBody,
                        action: FilledButton.icon(
                          onPressed: () => unawaited(_openCategoryForm()),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.catalogueAddCategoryButton),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(catalogueListProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      IdSpace.s4,
                      IdSpace.s2,
                      IdSpace.s4,
                      IdSpace.s8,
                    ),
                    children: [
                      Text(
                        l10n.catalogueSubtitle,
                        style: t.body.copyWith(color: c.textMuted),
                      ),
                      const SizedBox(height: IdSpace.s3),
                      for (var i = 0; i < value.length; i++) ...[
                        if (i > 0) const SizedBox(height: IdSpace.s3),
                        _CategoryCard(
                          category: value[i],
                          busyItemIds: _busyItemIds,
                          onAddItem: () => unawaited(
                            _openItemForm(
                              categories: value,
                              initialCategoryId: value[i].id,
                              nextSortOrder: value[i].items.length,
                            ),
                          ),
                          onEditCategory: () =>
                              unawaited(_openCategoryForm(existing: value[i])),
                          onDeleteCategory: () =>
                              unawaited(_deleteCategory(value[i])),
                          onToggleItemActive: (item) =>
                              unawaited(_toggleItemActive(item)),
                          onEditItem: (item) => unawaited(
                            _openItemForm(categories: value, existing: item),
                          ),
                          onDeleteItem: (item) => unawaited(_deleteItem(item)),
                        ),
                      ],
                    ],
                  ),
                ),
        AsyncError<List<CatalogCategoryDto>>(:final error) => ErrorState(
          body: ApiFailure.from(error).userMessage(l10n),
          onRetry: () =>
              unawaited(ref.read(catalogueListProvider.notifier).retry()),
        ),
        _ => Semantics(
          key: const ValueKey<String>('catalogue-loading'),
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

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.busyItemIds,
    required this.onAddItem,
    required this.onEditCategory,
    required this.onDeleteCategory,
    required this.onToggleItemActive,
    required this.onEditItem,
    required this.onDeleteItem,
  });

  final CatalogCategoryDto category;
  final Set<String> busyItemIds;
  final VoidCallback onAddItem;
  final VoidCallback onEditCategory;
  final VoidCallback onDeleteCategory;
  final ValueChanged<CatalogItemDto> onToggleItemActive;
  final ValueChanged<CatalogItemDto> onEditItem;
  final ValueChanged<CatalogItemDto> onDeleteItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final hasImage =
        category.imageUrl != null && category.imageUrl!.trim().isNotEmpty;

    return IdCard(
      key: ValueKey<String>('catalogue-category-${category.id}'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s4,
              IdSpace.s4,
              IdSpace.s3,
              IdSpace.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasImage) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(IdRadius.sm),
                        child: Container(
                          width: 44,
                          height: 44,
                          color: c.surfaceSoft,
                          child: Image.network(
                            resolveAdminImageUrl(category.imageUrl!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.category_outlined,
                              size: IdSize.iconMd,
                              color: c.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: IdSpace.s3),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category.name, style: t.titleLg),
                          const SizedBox(height: IdSpace.s1),
                          Wrap(
                            spacing: IdSpace.s2,
                            runSpacing: IdSpace.s1,
                            children: [
                              if (!category.isActive)
                                StatusChip(
                                  label: l10n.catalogueHiddenBadge,
                                  tone: StatusTone.neutral,
                                ),
                              StatusChip(
                                label: category.expressAllowed
                                    ? l10n.catalogueExpressAllowedBadge
                                    : l10n.catalogueStandardOnlyBadge,
                                tone: category.expressAllowed
                                    ? StatusTone.info
                                    : StatusTone.neutral,
                              ),
                              StatusChip(
                                label: l10n.catalogueTurnaroundChip(
                                  '${category.turnaroundHours.toInt()}',
                                ),
                                tone: StatusTone.neutral,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: ValueKey<String>(
                        'catalogue-category-edit-${category.id}',
                      ),
                      tooltip: l10n.catalogueEditCategoryTooltip(category.name),
                      onPressed: onEditCategory,
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: IdSize.iconMd,
                      ),
                    ),
                    IconButton(
                      key: ValueKey<String>(
                        'catalogue-category-delete-${category.id}',
                      ),
                      tooltip: l10n.catalogueDeleteCategoryTooltip(
                        category.name,
                      ),
                      onPressed: onDeleteCategory,
                      icon: Icon(
                        Icons.delete_outline,
                        size: IdSize.iconMd,
                        color: c.danger,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: ValueKey<String>(
                      'catalogue-category-add-item-${category.id}',
                    ),
                    onPressed: onAddItem,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: IdSpace.s3,
                      ),
                    ),
                    icon: const Icon(Icons.add, size: IdSize.iconSm),
                    label: Text(l10n.catalogueAddItemButton),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          if (category.items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Text(
                l10n.catalogueCategoryEmptyItems,
                style: t.body.copyWith(color: c.textMuted),
              ),
            )
          else
            for (var i = 0; i < category.items.length; i++) ...[
              if (i > 0) const Divider(),
              _CatalogueItemRow(
                item: category.items[i],
                isBusy: busyItemIds.contains(category.items[i].id),
                onToggleActive: () => onToggleItemActive(category.items[i]),
                onEdit: () => onEditItem(category.items[i]),
                onDelete: () => onDeleteItem(category.items[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _CatalogueItemRow extends StatelessWidget {
  const _CatalogueItemRow({
    required this.item,
    required this.isBusy,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  final CatalogItemDto item;
  final bool isBusy;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _unitSuffix(ItemUnit unit, AppLocalizations l10n) {
    return switch (unit) {
      ItemUnit.piece || ItemUnit.$unknown => l10n.catalogueUnitPerPiece,
      ItemUnit.pair => l10n.catalogueUnitPerPair,
      ItemUnit.valueSet => l10n.catalogueUnitPerSet,
      ItemUnit.kg => l10n.catalogueUnitPerKg,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final hasOffer = item.offerPricePaise != null;
    final description = item.description?.trim();
    final hasImage = item.imageUrl != null && item.imageUrl!.trim().isNotEmpty;

    return Padding(
      key: ValueKey<String>('catalogue-item-${item.id}'),
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s3,
        IdSpace.s2,
        IdSpace.s3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasImage) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(IdRadius.sm),
              child: Container(
                width: 44,
                height: 44,
                color: c.surfaceSoft,
                child: Image.network(
                  resolveAdminImageUrl(item.imageUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.checkroom_outlined,
                    size: IdSize.iconMd,
                    color: c.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(width: IdSpace.s3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: IdSpace.s2,
                  runSpacing: IdSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(item.name, style: t.title),
                    if (!item.isActive)
                      StatusChip(
                        label: l10n.catalogueHiddenBadge,
                        tone: StatusTone.neutral,
                      ),
                  ],
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                ],
                const SizedBox(height: IdSpace.s1),
                Wrap(
                  spacing: IdSpace.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatRupees(item.effectivePricePaise),
                      style: t.label.copyWith(color: c.text),
                    ),
                    if (hasOffer)
                      Text(
                        formatRupees(item.pricePaise),
                        style: t.caption.copyWith(
                          color: c.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    Text(
                      _unitSuffix(item.unit, l10n),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Switch(
            key: ValueKey<String>('catalogue-item-active-${item.id}'),
            value: item.isActive,
            onChanged: isBusy ? null : (_) => onToggleActive(),
          ),
          IconButton(
            key: ValueKey<String>('catalogue-item-edit-${item.id}'),
            tooltip: l10n.catalogueEditItemTooltip(item.name),
            onPressed: isBusy ? null : onEdit,
            icon: const Icon(Icons.edit_outlined, size: IdSize.iconMd),
          ),
          IconButton(
            key: ValueKey<String>('catalogue-item-delete-${item.id}'),
            tooltip: l10n.catalogueDeleteItemTooltip(item.name),
            onPressed: isBusy ? null : onDelete,
            icon: Icon(
              Icons.delete_outline,
              size: IdSize.iconMd,
              color: c.danger,
            ),
          ),
        ],
      ),
    );
  }
}
