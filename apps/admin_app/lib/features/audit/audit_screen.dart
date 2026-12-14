import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import 'audit_models.dart';
import 'audit_providers.dart';

String _formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Audit log screen (`/more/audit-log`).
///
/// Only `SUPER_ADMIN` can view the audit log, filter by record/staff/action/dates, page through entries,
/// and inspect an entry's full JSON payload.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  AuditLogFilter _filter = const AuditLogFilter();

  Future<void> _refresh() async {
    try {
      await ref.read(auditFeedProvider(_filter).notifier).refresh();
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openFilterSheet() async {
    final next = await showModalBottomSheet<AuditLogFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AuditFilterSheet(
        initial: _filter,
        nowUtc: ref.read(istClockProvider)(),
      ),
    );
    if (next != null && mounted && next != _filter) {
      setState(() => _filter = next);
    }
  }

  Future<void> _openEntryDetail(AuditEntryDto entry) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AuditDetailSheet(entry: entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final user = ref.watch(currentAdminUserProvider);
    final isSuperAdmin = user?.role == Role.superAdmin;

    if (!isSuperAdmin) {
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(MoreSection.auditLog.label(l10n)),
        ),
        body: EmptyState(
          icon: Icons.history,
          title: l10n.auditSuperAdminOnlyTitle,
          body: l10n.auditSuperAdminOnlyBody,
        ),
      );
    }

    final feedAsync = ref.watch(auditFeedProvider(_filter));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(MoreSection.auditLog.label(l10n)),
        actions: [
          IconButton(
            key: const ValueKey<String>('audit-refresh-button'),
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => unawaited(_refresh()),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s4,
              IdSpace.s3,
              IdSpace.s4,
              IdSpace.s2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.auditSubtitle,
                  style: t.body.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s3),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey<String>('audit-open-filters'),
                        onPressed: () => unawaited(_openFilterSheet()),
                        icon: const Icon(Icons.tune, size: 18),
                        label: Text(
                          _filter.hasActiveFilters
                              ? l10n.auditFiltersActiveCount(
                                  _filter.activeCount.toString(),
                                )
                              : l10n.auditFiltersButton,
                        ),
                      ),
                      if (_filter.hasActiveFilters)
                        TextButton(
                          key: const ValueKey<String>('audit-clear-filters'),
                          onPressed: () =>
                              setState(() => _filter = const AuditLogFilter()),
                          child: Text(l10n.commonClear),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: feedAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorState(
                title: l10n.errorDefaultTitle,
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => ref.invalidate(auditFeedProvider(_filter)),
              ),
              data: (feed) {
                if (feed.items.isEmpty) {
                  return EmptyState(
                    icon: Icons.history,
                    title: l10n.auditEmptyTitle,
                    body: l10n.auditEmptyBody,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      IdSpace.s4,
                      IdSpace.s2,
                      IdSpace.s4,
                      IdSpace.s8,
                    ),
                    children: [
                      for (var i = 0; i < feed.items.length; i++) ...[
                        if (i > 0) const SizedBox(height: IdSpace.s3),
                        _AuditEntryCard(
                          entry: feed.items[i],
                          onTap: () => unawaited(
                            _openEntryDetail(feed.items[i]),
                          ),
                        ),
                      ],
                      if (feed.loadMoreError != null) ...[
                        const SizedBox(height: IdSpace.s3),
                        Text(
                          ApiFailure.from(
                            feed.loadMoreError!,
                          ).userMessage(l10n),
                          style: t.caption.copyWith(color: c.danger),
                        ),
                      ],
                      if (feed.hasMore) ...[
                        const SizedBox(height: IdSpace.s4),
                        Center(
                          child: OutlinedButton(
                            key: const ValueKey<String>('audit-load-more'),
                            onPressed: feed.isLoadingMore
                                ? null
                                : () => unawaited(
                                    ref
                                        .read(
                                          auditFeedProvider(_filter).notifier,
                                        )
                                        .loadMore(),
                                  ),
                            child: feed.isLoadingMore
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.auditLoadMore),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditEntryCard extends StatelessWidget {
  const _AuditEntryCard({required this.entry, required this.onTap});

  final AuditEntryDto entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final actor = (entry.actorName?.trim().isNotEmpty ?? false)
        ? entry.actorName!.trim()
        : l10n.auditActorSystem;

    return IdCard(
      key: ValueKey<String>('audit-row-${entry.id}'),
      padding: const EdgeInsets.all(IdSpace.s4),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  describeAuditAction(entry.action),
                  style: t.title,
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              Icon(Icons.chevron_right, size: 20, color: c.textMuted),
            ],
          ),
          const SizedBox(height: IdSpace.s1),
          Text(
            '$actor · ${formatIstDateTime(entry.createdAt)}',
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s2),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusChip(
                  label: describeAuditEntity(entry.entity),
                  tone: StatusTone.neutral,
                ),
                if (entry.entityId != null && entry.entityId!.isNotEmpty)
                  Text(
                    entry.entityId!,
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditFilterSheet extends StatefulWidget {
  const _AuditFilterSheet({required this.initial, required this.nowUtc});

  final AuditLogFilter initial;
  final DateTime nowUtc;

  @override
  State<_AuditFilterSheet> createState() => _AuditFilterSheetState();
}

class _AuditFilterSheetState extends State<_AuditFilterSheet> {
  late final TextEditingController _entityCtrl;
  late final TextEditingController _entityIdCtrl;
  late final TextEditingController _actorIdCtrl;
  late final TextEditingController _actionCtrl;
  late String _from;
  late String _to;

  @override
  void initState() {
    super.initState();
    _entityCtrl = TextEditingController(text: widget.initial.entity);
    _entityIdCtrl = TextEditingController(text: widget.initial.entityId);
    _actorIdCtrl = TextEditingController(text: widget.initial.actorId);
    _actionCtrl = TextEditingController(text: widget.initial.action);
    _from = widget.initial.from;
    _to = widget.initial.to;
  }

  @override
  void dispose() {
    _entityCtrl.dispose();
    _entityIdCtrl.dispose();
    _actorIdCtrl.dispose();
    _actionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final currentRaw = isFrom ? _from : _to;
    final parsed = currentRaw.isNotEmpty
        ? DateTime.tryParse('${currentRaw}T00:00:00Z')
        : null;
    final istNow = toIst(widget.nowUtc);
    final seed = parsed ?? DateTime(istNow.year, istNow.month, istNow.day);
    final firstDate = DateTime(2024, 1, 1);
    final lastDate = DateTime(2035, 12, 31);
    final clamped = seed.isBefore(firstDate)
        ? firstDate
        : (seed.isAfter(lastDate) ? lastDate : seed);

    final picked = await showDatePicker(
      context: context,
      initialDate: clamped,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    final formatted = _formatIsoDate(picked);
    setState(() {
      if (isFrom) {
        _from = formatted;
      } else {
        _to = formatted;
      }
    });
  }

  void _clear() {
    setState(() {
      _entityCtrl.clear();
      _entityIdCtrl.clear();
      _actorIdCtrl.clear();
      _actionCtrl.clear();
      _from = '';
      _to = '';
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      AuditLogFilter(
        entity: _entityCtrl.text.trim(),
        entityId: _entityIdCtrl.text.trim(),
        actorId: _actorIdCtrl.text.trim(),
        action: _actionCtrl.text.trim(),
        from: _from.trim(),
        to: _to.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.text;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s4,
        IdSpace.s4,
        IdSpace.s6 + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.auditFilterSheetTitle, style: t.titleLg),
          const SizedBox(height: IdSpace.s4),
          TextField(
            key: const ValueKey<String>('audit-filter-entity'),
            controller: _entityCtrl,
            decoration: InputDecoration(
              labelText: l10n.auditFilterEntityLabel,
              hintText: l10n.auditFilterEntityHint,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          TextField(
            key: const ValueKey<String>('audit-filter-entityId'),
            controller: _entityIdCtrl,
            decoration: InputDecoration(
              labelText: l10n.auditFilterEntityIdLabel,
              hintText: l10n.auditFilterEntityIdHint,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          TextField(
            key: const ValueKey<String>('audit-filter-actorId'),
            controller: _actorIdCtrl,
            decoration: InputDecoration(
              labelText: l10n.auditFilterActorIdLabel,
              hintText: l10n.auditFilterActorIdHint,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          TextField(
            key: const ValueKey<String>('audit-filter-action'),
            controller: _actionCtrl,
            decoration: InputDecoration(
              labelText: l10n.auditFilterActionLabel,
              hintText: l10n.auditFilterActionHint,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: IdSpace.s3,
              runSpacing: IdSpace.s2,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey<String>('audit-filter-from'),
                  onPressed: () => unawaited(_pickDate(isFrom: true)),
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    '${l10n.auditFilterFromLabel}: '
                    '${_from.isEmpty ? l10n.auditFilterAnyDate : _from}',
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey<String>('audit-filter-to'),
                  onPressed: () => unawaited(_pickDate(isFrom: false)),
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    '${l10n.auditFilterToLabel}: '
                    '${_to.isEmpty ? l10n.auditFilterAnyDate : _to}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s4),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: IdSpace.s3,
              runSpacing: IdSpace.s2,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(
                  key: const ValueKey<String>('audit-sheet-clear'),
                  onPressed: _clear,
                  child: Text(l10n.commonClear),
                ),
                FilledButton(
                  key: const ValueKey<String>('audit-sheet-apply'),
                  onPressed: _apply,
                  child: Text(l10n.auditFilterApplyButton),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditDetailSheet extends StatelessWidget {
  const _AuditDetailSheet({required this.entry});

  final AuditEntryDto entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final actorName = (entry.actorName?.trim().isNotEmpty ?? false)
        ? entry.actorName!.trim()
        : l10n.auditActorSystem;
    final actorId = (entry.actorId?.trim().isNotEmpty ?? false)
        ? entry.actorId!.trim()
        : l10n.auditActorSystem;
    final entityId = (entry.entityId?.trim().isNotEmpty ?? false)
        ? entry.entityId!.trim()
        : '—';
    final Object? rawPayload = entry.data;
    final formattedPayload = formatAuditPayload(rawPayload);

    final canOpenOrder =
        entry.entity == 'order' && (entry.entityId?.trim().isNotEmpty ?? false);
    final canOpenIssue =
        entry.entity == 'issue' && (entry.entityId?.trim().isNotEmpty ?? false);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s4,
        IdSpace.s4,
        IdSpace.s6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.auditDetailTitle, style: t.titleLg),
          const SizedBox(height: IdSpace.s1),
          Text(describeAuditAction(entry.action), style: t.title),
          const SizedBox(height: IdSpace.s4),
          _DetailKeyValue(
            label: l10n.auditDetailWhenLabel,
            value: formatIstDateTime(entry.createdAt),
          ),
          _DetailKeyValue(label: l10n.auditDetailWhoLabel, value: actorName),
          _DetailKeyValue(label: l10n.auditDetailStaffIdLabel, value: actorId),
          _DetailKeyValue(
            label: l10n.auditDetailActionLabel,
            value: entry.action,
          ),
          _DetailKeyValue(
            label: l10n.auditDetailRecordLabel,
            value: describeAuditEntity(entry.entity),
          ),
          _DetailKeyValue(
            label: l10n.auditDetailRecordIdLabel,
            value: entityId,
          ),
          if (canOpenOrder || canOpenIssue) ...[
            const SizedBox(height: IdSpace.s3),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: IdSpace.s2,
                runSpacing: IdSpace.s2,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      final id = entry.entityId!.trim();
                      Navigator.of(context).pop();
                      context.push(
                        canOpenOrder
                            ? AdminRoutes.orderDetail(id)
                            : AdminRoutes.issueDetail(id),
                      );
                    },
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(
                      canOpenOrder
                          ? l10n.auditOpenOrderButton
                          : l10n.auditOpenIssueButton,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: IdSpace.s4),
          Text(l10n.auditDetailChangesHeading, style: t.label),
          const SizedBox(height: IdSpace.s2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(IdSpace.s3),
            decoration: BoxDecoration(
              color: c.surfaceSoft,
              borderRadius: BorderRadius.circular(IdRadius.md),
              border: Border.all(color: c.border),
            ),
            child: Text(
              formattedPayload ?? l10n.auditDetailNoData,
              style: t.orderId,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailKeyValue extends StatelessWidget {
  const _DetailKeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: IdSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: t.caption.copyWith(color: c.textMuted)),
          ),
          Expanded(child: Text(value, style: t.body)),
        ],
      ),
    );
  }
}
