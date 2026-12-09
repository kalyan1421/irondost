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
import 'issue_detail_screen.dart';
import 'issues_models.dart';
import 'issues_providers.dart';

/// Issues list screen (`/more/issues`): status pills, search, overdue & mine toggles, paging, and realtime refresh.
class IssuesScreen extends ConsumerStatefulWidget {
  const IssuesScreen({super.key});

  @override
  ConsumerState<IssuesScreen> createState() => _IssuesScreenState();
}

class _IssuesScreenState extends ConsumerState<IssuesScreen> {
  IssuesFilter _filter = const IssuesFilter();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    setState(() {});
    final delay = ref.read(issuesSearchDebounceProvider);
    _searchDebounce = Timer(delay, () {
      if (!mounted) return;
      final next = _filter.withSearch(raw);
      if (next != _filter) {
        setState(() => _filter = next);
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = _filter.withSearch(''));
  }

  void _selectStatus(IssueStatus? nextStatus) {
    _searchDebounce?.cancel();
    setState(() {
      _filter = _filter
          .withSearch(_searchController.text)
          .selectStatus(nextStatus);
    });
  }

  void _toggleOverdue() {
    _searchDebounce?.cancel();
    setState(() {
      _filter = _filter.withSearch(_searchController.text).toggleOverdue();
    });
  }

  void _toggleMine(String? currentUserId) {
    if (currentUserId == null || currentUserId.isEmpty) return;
    _searchDebounce?.cancel();
    setState(() {
      _filter = _filter
          .withSearch(_searchController.text)
          .toggleAssignedToMe(currentUserId);
    });
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = const IssuesFilter());
  }

  void _openIssue(String issueId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.issueDetail(issueId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => IssueDetailScreen(issueId: issueId),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final currentUserId = ref.watch(authRepositoryProvider).currentUser?.id;
    final nowUtc = ref.watch(istClockProvider)();
    final asyncIssues = ref.watch(issuesListProvider(_filter));

    final statusChoices = <({String keySuffix, IssueStatus? status, String label})>[
      (keySuffix: 'OPEN', status: IssueStatus.open, label: l10n.issuesStatusNew),
      (
        keySuffix: 'ACKNOWLEDGED',
        status: IssueStatus.acknowledged,
        label: l10n.issuesStatusInProgress,
      ),
      (
        keySuffix: 'RESOLVED',
        status: IssueStatus.resolved,
        label: l10n.issuesStatusResolved,
      ),
      (
        keySuffix: 'REJECTED',
        status: IssueStatus.rejected,
        label: l10n.issuesStatusRejected,
      ),
      (keySuffix: 'ALL', status: null, label: l10n.issuesStatusAll),
    ];

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(l10n.moreIssues)),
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
                    IdSpace.s2,
                  ),
                  child: TextField(
                    key: const ValueKey<String>('issues-search-input'),
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.issuesSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey<String>(
                                'issues-search-clear',
                              ),
                              tooltip: l10n.ordersSearchClearTooltip,
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    0,
                    IdSpace.s4,
                    IdSpace.s2,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < statusChoices.length; i++) ...[
                        if (i > 0) const SizedBox(width: IdSpace.s2),
                        _IssueFilterPill(
                          pillKey: ValueKey<String>(
                            'issues-status-${statusChoices[i].keySuffix}',
                          ),
                          label: statusChoices[i].label,
                          selected: _filter.status == statusChoices[i].status,
                          onTap: () => _selectStatus(statusChoices[i].status),
                        ),
                      ],
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    0,
                    IdSpace.s4,
                    IdSpace.s3,
                  ),
                  child: Row(
                    children: [
                      _IssueFilterPill(
                        pillKey: const ValueKey<String>(
                          'issues-filter-overdue',
                        ),
                        label: l10n.issuesFilterOverdue,
                        selected: _filter.overdue,
                        isDangerTone: true,
                        onTap: _toggleOverdue,
                      ),
                      if (currentUserId != null) ...[
                        const SizedBox(width: IdSpace.s2),
                        _IssueFilterPill(
                          pillKey: const ValueKey<String>('issues-filter-mine'),
                          label: l10n.issuesFilterMine,
                          selected: _filter.isAssignedToMe,
                          onTap: () => _toggleMine(currentUserId),
                        ),
                      ],
                      if (_filter.isFiltered) ...[
                        const SizedBox(width: IdSpace.s2),
                        _IssueFilterPill(
                          pillKey: const ValueKey<String>(
                            'issues-clear-filters',
                          ),
                          label: l10n.ordersClearFiltersButton,
                          selected: false,
                          onTap: _resetFilters,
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
            child: switch (asyncIssues) {
              AsyncData<IssuesListState>(:final value) => _IssuesContentView(
                state: value,
                filter: _filter,
                nowUtc: nowUtc,
                onRefresh: () =>
                    ref.read(issuesListProvider(_filter).notifier).refresh(),
                onClearFilters: _resetFilters,
                onOpenIssue: _openIssue,
                onLoadMore: () => unawaited(
                  ref.read(issuesListProvider(_filter).notifier).loadNextPage(),
                ),
              ),
              AsyncError<IssuesListState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref.read(issuesListProvider(_filter).notifier).retry(),
                ),
              ),
              _ => Semantics(
                key: const ValueKey<String>('issues-loading'),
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

class _IssuesContentView extends StatelessWidget {
  const _IssuesContentView({
    required this.state,
    required this.filter,
    required this.nowUtc,
    required this.onRefresh,
    required this.onClearFilters,
    required this.onOpenIssue,
    required this.onLoadMore,
  });

  final IssuesListState state;
  final IssuesFilter filter;
  final DateTime nowUtc;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearFilters;
  final ValueChanged<String> onOpenIssue;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s6),
          children: [
            const SizedBox(height: IdSpace.s8),
            EmptyState(
              icon: Icons.report_outlined,
              title: l10n.issuesEmptyTitle,
              body: l10n.issuesEmptyBody,
              action: filter.isFiltered
                  ? OutlinedButton(
                      onPressed: onClearFilters,
                      child: Text(l10n.ordersClearFiltersButton),
                    )
                  : null,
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
          for (var i = 0; i < state.items.length; i++) ...[
            if (i > 0) const SizedBox(height: IdSpace.s2),
            _IssueRowCard(
              issue: state.items[i],
              nowUtc: nowUtc,
              onTap: () => onOpenIssue(state.items[i].id),
            ),
          ],
          if (state.loadMoreError != null || state.hasMore) ...[
            const SizedBox(height: IdSpace.s3),
            _IssuesLoadMoreFooter(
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

class _IssueRowCard extends StatelessWidget {
  const _IssueRowCard({
    required this.issue,
    required this.nowUtc,
    required this.onTap,
  });

  final IssueDto issue;
  final DateTime nowUtc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final (statusLabel, statusTone) = issueStatusChip(issue.status, l10n);
    final overdue = isIssueOverdue(issue, nowUtc);
    final slaText = issue.acknowledgedAt != null
        ? l10n.issuesSeenAt(formatIstDateTime(issue.acknowledgedAt!))
        : issue.firstResponseDueAt != null
        ? l10n.issuesTargetDueAt(formatIstDateTime(issue.firstResponseDueAt!))
        : l10n.issuesNoPublicDeadline;

    return IdCard(
      key: ValueKey<String>('issues-row-${issue.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(issue.orderNumber, style: t.orderId),
              const SizedBox(width: IdSpace.s2),
              Expanded(
                child: Text(
                  issueCategoryLabel(issue.category, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.title,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: IdSize.iconMd,
                color: c.textMuted,
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s1,
            children: [
              StatusChip(label: statusLabel, tone: statusTone),
              if (overdue)
                StatusChip(
                  label: l10n.issuesFilterOverdue,
                  tone: StatusTone.danger,
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Text(
            issue.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.body,
          ),
          const SizedBox(height: IdSpace.s2),
          Text(
            slaText,
            style: t.caption.copyWith(
              color: overdue ? c.danger : c.textMuted,
              fontWeight: overdue ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _IssueFilterPill extends StatelessWidget {
  const _IssueFilterPill({
    this.pillKey,
    required this.label,
    required this.selected,
    this.isDangerTone = false,
    required this.onTap,
  });

  final Key? pillKey;
  final String label;
  final bool selected;
  final bool isDangerTone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final bg = selected
        ? (isDangerTone ? c.dangerSoft : c.primarySoft)
        : c.surfaceSoft;
    final fg = selected ? (isDangerTone ? c.danger : c.primary) : c.text;
    final border = selected ? (isDangerTone ? c.danger : c.primary) : c.border;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        key: pillKey,
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.full),
          side: BorderSide(color: border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(IdRadius.full),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IdSpace.s4,
                vertical: IdSpace.s2,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(label, style: t.label.copyWith(color: fg)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IssuesLoadMoreFooter extends StatelessWidget {
  const _IssuesLoadMoreFooter({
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
            key: const ValueKey<String>('issues-load-more-retry'),
            onPressed: onLoadMore,
            icon: const Icon(Icons.refresh, size: IdSize.iconSm),
            label: Text(l10n.commonRetry),
          ),
        ],
      );
    }

    return Center(
      child: OutlinedButton(
        key: const ValueKey<String>('issues-load-more'),
        onPressed: onLoadMore,
        child: Text(l10n.issuesLoadMoreButton),
      ),
    );
  }
}
