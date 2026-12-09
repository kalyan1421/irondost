import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'pickup_repository.dart';
import 'pickup_rules.dart';

enum PickupApprovalNotice { approved, declined }

/// Items editing, live quoting (`POST /items/quote`), and price-approval banner on the Pickup page.
class PickupItemsCard extends StatelessWidget {
  const PickupItemsCard({
    super.key,
    required this.order,
    required this.lines,
    required this.editable,
    required this.itemsDirty,
    required this.pendingApproval,
    required this.approvalNotice,
    required this.isQuoting,
    required this.quote,
    required this.quoteErrorMessage,
    required this.busy,
    required this.onChangeQuantity,
    required this.onRemoveLine,
    required this.onAddCatalogItem,
    required this.onRequestApproval,
    required this.onUndoChanges,
    required this.repository,
  });

  final OrderDto order;
  final List<PickupDraftLine> lines;
  final bool editable;
  final bool itemsDirty;
  final OrderAdjustmentDto? pendingApproval;
  final PickupApprovalNotice? approvalNotice;
  final bool isQuoting;
  final ItemEditPreviewDto? quote;
  final String? quoteErrorMessage;
  final bool busy;
  final void Function(String catalogItemId, int delta) onChangeQuantity;
  final void Function(String catalogItemId) onRemoveLine;
  final void Function(CatalogItemDto item) onAddCatalogItem;
  final VoidCallback onRequestApproval;
  final VoidCallback onUndoChanges;
  final PickupRepository repository;

  String _formatUnitQuantity(
    ItemUnit unit,
    int quantity,
    AppLocalizations l10n,
  ) {
    final count = '$quantity';
    return switch (unit) {
      ItemUnit.kg => l10n.unitKg(count),
      ItemUnit.pair =>
        quantity == 1 ? l10n.unitPairSingular(count) : l10n.unitPairPlural(count),
      ItemUnit.valueSet =>
        quantity == 1 ? l10n.unitSetSingular(count) : l10n.unitSetPlural(count),
      ItemUnit.piece || ItemUnit.$unknown =>
        quantity == 1 ? l10n.unitItemSingular(count) : l10n.unitItemPlural(count),
    };
  }

  Future<void> _openCatalogSheet(BuildContext context) async {
    final chosen = await showModalBottomSheet<CatalogItemDto>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PickupCatalogSheet(repository: repository),
    );
    if (chosen != null) {
      onAddCatalogItem(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final locked = !editable || pendingApproval != null || busy;
    final displayedLines = pendingApproval != null
        ? draftLinesFromAdjustment(pendingApproval!)
        : lines;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.pickupItemsTitle, style: t.title),
          ),
          const SizedBox(height: IdSpace.s1),
          Text(
            editable ? l10n.pickupItemsHint : l10n.pickupItemsFixedHint,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (pendingApproval != null) ...[
            const SizedBox(height: IdSpace.s3),
            _StatusCallout(
              backgroundColor: c.warningSoft,
              foregroundColor: c.warning,
              icon: Icons.hourglass_top_rounded,
              title: l10n.pickupWaitingApprovalTitle,
              body: l10n.pickupWaitingApprovalBody(
                formatRupees(pendingApproval!.newTotalPaise),
                formatRupees(pendingApproval!.oldTotalPaise),
              ),
            ),
          ] else if (approvalNotice == PickupApprovalNotice.approved) ...[
            const SizedBox(height: IdSpace.s3),
            _StatusCallout(
              backgroundColor: c.successSoft,
              foregroundColor: c.success,
              icon: Icons.check_circle_outline,
              title: l10n.pickupApprovalApprovedNotice,
            ),
          ] else if (approvalNotice == PickupApprovalNotice.declined) ...[
            const SizedBox(height: IdSpace.s3),
            _StatusCallout(
              backgroundColor: c.primarySoft,
              foregroundColor: c.onPrimarySoft,
              icon: Icons.info_outline,
              title: l10n.pickupApprovalDeclinedNotice,
            ),
          ],
          const SizedBox(height: IdSpace.s3),
          for (final (i, line) in displayedLines.indexed) ...[
            if (i > 0) const Divider(height: IdSpace.s4),
            _EditableItemRow(
              line: line,
              locked: locked,
              canRemove: displayedLines.length > 1,
              quantityLabel: _formatUnitQuantity(line.unit, line.quantity, l10n),
              onDecrease: () => onChangeQuantity(line.catalogItemId, -1),
              onIncrease: () => onChangeQuantity(line.catalogItemId, 1),
              onRemove: () => onRemoveLine(line.catalogItemId),
            ),
          ],
          if (!locked) ...[
            const SizedBox(height: IdSpace.s3),
            OutlinedButton.icon(
              key: const ValueKey<String>('pickup-add-item-button'),
              onPressed: () => unawaited(_openCatalogSheet(context)),
              icon: const Icon(Icons.add, size: IdSize.iconMd),
              label: Text(l10n.pickupAddItemButton),
            ),
          ],
          const SizedBox(height: IdSpace.s3),
          if (itemsDirty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(IdSpace.s3),
              decoration: BoxDecoration(
                color: c.surfaceSoft,
                borderRadius: BorderRadius.circular(IdRadius.md),
              ),
              child: Semantics(
                liveRegion: true,
                child: _buildQuoteStatus(context),
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              children: [
                if (quote != null && quote!.requiresApproval && !isQuoting)
                  FilledButton.tonal(
                    key: const ValueKey<String>(
                      'pickup-request-approval-button',
                    ),
                    onPressed: busy ? null : onRequestApproval,
                    child: Text(l10n.pickupRequestApprovalButton),
                  ),
                TextButton(
                  key: const ValueKey<String>('pickup-undo-items-button'),
                  onPressed: busy ? null : onUndoChanges,
                  child: Text(l10n.pickupUndoChangesButton),
                ),
              ],
            ),
          ] else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.orderTotalLabel,
                  style: t.body.copyWith(color: c.textMuted),
                ),
                Text(formatRupees(order.totalPaise), style: t.title),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildQuoteStatus(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (isQuoting) {
      return Text(
        l10n.pickupCheckingTotal,
        style: t.body.copyWith(color: c.textMuted),
      );
    }
    if (quoteErrorMessage != null) {
      return Text(
        quoteErrorMessage!,
        style: t.caption.copyWith(color: c.danger, fontWeight: FontWeight.w500),
      );
    }
    if (quote == null) {
      return Text(
        l10n.pickupCheckingTotal,
        style: t.body.copyWith(color: c.textMuted),
      );
    }

    final oldFormatted = formatRupees(quote!.oldTotalPaise);
    final newFormatted = formatRupees(quote!.newTotalPaise);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.pickupNewTotalLine(newFormatted, oldFormatted),
          style: t.title,
        ),
        if (quote!.requiresApproval) ...[
          const SizedBox(height: IdSpace.s2),
          Text(
            l10n.pickupHigherTotalApproval(oldFormatted, newFormatted),
            style: t.caption.copyWith(
              color: c.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _EditableItemRow extends StatelessWidget {
  const _EditableItemRow({
    required this.line,
    required this.locked,
    required this.canRemove,
    required this.quantityLabel,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final PickupDraftLine line;
  final bool locked;
  final bool canRemove;
  final String quantityLabel;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (locked) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.name, style: t.body),
                Text(
                  formatRupees(line.unitPricePaise),
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          Text(quantityLabel, style: t.title),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name, style: t.body),
                  Text(
                    formatRupees(line.unitPricePaise),
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            IconButton(
              key: ValueKey<String>('pickup-item-remove-${line.catalogItemId}'),
              tooltip: l10n.pickupItemRemoveTooltip(line.name),
              onPressed: canRemove ? onRemove : null,
              icon: Icon(
                Icons.delete_outline,
                size: IdSize.iconMd,
                color: canRemove ? c.danger : c.textMuted,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton.outlined(
              key: ValueKey<String>('pickup-item-minus-${line.catalogItemId}'),
              tooltip: l10n.pickupItemDecreaseTooltip(line.name),
              onPressed: line.quantity > 1 ? onDecrease : null,
              icon: const Icon(Icons.remove, size: IdSize.iconMd),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
              child: Text(
                quantityLabel,
                key: ValueKey<String>('pickup-item-qty-${line.catalogItemId}'),
                style: t.title,
              ),
            ),
            IconButton.outlined(
              key: ValueKey<String>('pickup-item-plus-${line.catalogItemId}'),
              tooltip: l10n.pickupItemIncreaseTooltip(line.name),
              onPressed: line.quantity < maxLineQuantity ? onIncrease : null,
              icon: const Icon(Icons.add, size: IdSize.iconMd),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusCallout extends StatelessWidget {
  const _StatusCallout({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.title,
    this.body,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(IdSpace.s3),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: IdSize.iconMd, color: foregroundColor),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.label.copyWith(color: foregroundColor),
                  ),
                  if (body != null) ...[
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      body!,
                      style: t.caption.copyWith(color: foregroundColor),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickupCatalogSheet extends StatefulWidget {
  const _PickupCatalogSheet({required this.repository});

  final PickupRepository repository;

  @override
  State<_PickupCatalogSheet> createState() => _PickupCatalogSheetState();
}

class _PickupCatalogSheetState extends State<_PickupCatalogSheet> {
  List<CatalogCategoryDto>? _categories;
  ApiFailure? _failure;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      final list = await widget.repository.fetchCatalog();
      if (!mounted) return;
      setState(() {
        _categories = list;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _failure = ApiFailure.from(error);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final activeCategories = (_categories ?? const <CatalogCategoryDto>[])
        .where(
          (cat) => cat.isActive && cat.items.any((item) => item.isActive),
        )
        .toList();

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            0,
            IdSpace.s4,
            IdSpace.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(l10n.pickupAddItemSheetTitle, style: t.titleLg),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: IdSize.iconLg),
                  ),
                ],
              ),
              const SizedBox(height: IdSpace.s2),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(IdSpace.s6),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_failure != null)
                Flexible(
                  child: SingleChildScrollView(
                    child: ErrorState(
                      body: _failure!.userMessage(l10n),
                      onRetry: () => unawaited(_load()),
                    ),
                  ),
                )
              else if (activeCategories.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: IdSpace.s5),
                  child: Text(
                    l10n.pickupCatalogEmpty,
                    style: t.body.copyWith(color: c.textMuted),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final category in activeCategories) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: IdSpace.s3,
                            bottom: IdSpace.s2,
                          ),
                          child: Text(
                            category.name,
                            style: t.labelSm.copyWith(color: c.textMuted),
                          ),
                        ),
                        IdListGroup(
                          children: [
                            for (final item in category.items.where(
                              (i) => i.isActive,
                            ))
                              InkWell(
                                key: ValueKey<String>(
                                  'pickup-catalog-item-${item.id}',
                                ),
                                onTap: () => Navigator.of(context).pop(item),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: IdSize.touchTarget,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: IdSpace.s4,
                                      vertical: IdSpace.s3,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(item.name, style: t.body),
                                        ),
                                        const SizedBox(width: IdSpace.s2),
                                        Text(
                                          formatRupees(item.effectivePricePaise),
                                          style: t.title,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
