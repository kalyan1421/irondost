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
import 'customer_detail_screen.dart';
import 'customer_dialogs.dart';
import 'customers_providers.dart';

/// Customers list screen (`/more/customers`): debounced search, paging, add customer, and detail navigation.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _search = '';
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
    final delay = ref.read(customersSearchDebounceProvider);
    _searchDebounce = Timer(delay, () {
      if (!mounted) return;
      final trimmed = raw.trim();
      if (trimmed != _search) {
        setState(() => _search = trimmed);
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _search = '');
  }

  Future<void> _handleAddCustomer() async {
    final created = await showAddCustomerDialog(
      context,
      initialPhoneSeed: _searchController.text,
    );
    if (created == null || !mounted) return;
    ref.invalidate(customersListProvider);
    _openCustomerDetail(created.id);
  }

  void _openCustomerDetail(String customerId) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncCustomers = ref.watch(customersListProvider(_search));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreCustomers),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: TextButton.icon(
              key: const ValueKey<String>('customers-add-button'),
              onPressed: () => unawaited(_handleAddCustomer()),
              icon: const Icon(
                Icons.person_add_alt_1_outlined,
                size: IdSize.iconSm,
              ),
              label: Text(l10n.customersAddButton),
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
                  child: TextField(
                    key: const ValueKey<String>('customers-search-input'),
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.customersSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey<String>(
                                'customers-search-clear',
                              ),
                              tooltip: l10n.ordersSearchClearTooltip,
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                Divider(height: 1, thickness: 1, color: c.border),
              ],
            ),
          ),
          Expanded(
            child: switch (asyncCustomers) {
              AsyncData<CustomersListState>(:final value) =>
                _CustomersContentView(
                  state: value,
                  hasSearch: _search.isNotEmpty,
                  onRefresh: () => ref
                      .read(customersListProvider(_search).notifier)
                      .refresh(),
                  onAddCustomer: () => unawaited(_handleAddCustomer()),
                  onOpenCustomer: _openCustomerDetail,
                  onLoadMore: () => unawaited(
                    ref
                        .read(customersListProvider(_search).notifier)
                        .loadNextPage(),
                  ),
                ),
              AsyncError<CustomersListState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref.read(customersListProvider(_search).notifier).retry(),
                ),
              ),
              _ => Semantics(
                key: const ValueKey<String>('customers-loading'),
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

class _CustomersContentView extends StatelessWidget {
  const _CustomersContentView({
    required this.state,
    required this.hasSearch,
    required this.onRefresh,
    required this.onAddCustomer,
    required this.onOpenCustomer,
    required this.onLoadMore,
  });

  final CustomersListState state;
  final bool hasSearch;
  final Future<void> Function() onRefresh;
  final VoidCallback onAddCustomer;
  final ValueChanged<String> onOpenCustomer;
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
              icon: Icons.people_outline,
              title: hasSearch
                  ? l10n.customersEmptySearchTitle
                  : l10n.customersEmptyTitle,
              body: hasSearch
                  ? l10n.customersEmptySearchBody
                  : l10n.customersEmptyBody,
              action: FilledButton.icon(
                onPressed: onAddCustomer,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(l10n.customersAddButton),
              ),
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
            _CustomerRowCard(
              customer: state.items[i],
              onTap: () => onOpenCustomer(state.items[i].id),
            ),
          ],
          if (state.loadMoreError != null || state.hasMore) ...[
            const SizedBox(height: IdSpace.s3),
            _CustomersLoadMoreFooter(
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

class _CustomerRowCard extends StatelessWidget {
  const _CustomerRowCard({required this.customer, required this.onTap});

  final CustomerListItemDto customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final trimmedName = customer.name?.trim();
    final hasName = trimmedName != null && trimmedName.isNotEmpty;
    final trimmedEmail = customer.email?.trim();
    final hasEmail = trimmedEmail != null && trimmedEmail.isNotEmpty;
    final orderCount = customer.orderCount.toInt();

    final ordersText = orderCount == 0
        ? l10n.customersNoOrdersYet
        : (orderCount == 1
              ? l10n.paymentMixOrdersCountSingular('1')
              : l10n.paymentMixOrdersCountPlural('$orderCount'));

    final activityText = customer.lastOrderAt != null
        ? l10n.customersLastOrderOn(formatIstDate(customer.lastOrderAt!))
        : l10n.customersJoinedOn(formatIstDate(customer.createdAt));

    return IdCard(
      key: ValueKey<String>('customers-row-${customer.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Row(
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
                    Text(
                      hasName ? trimmedName : l10n.customerNotGiven,
                      style: t.title,
                    ),
                    if (!customer.isActive)
                      StatusChip(
                        label: l10n.newOrderCustomerInactiveBadge,
                        tone: StatusTone.danger,
                      ),
                    if (customer.isTest == true)
                      StatusChip(
                        label: l10n.customersTestBadge,
                        tone: StatusTone.neutral,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  formatPhone(customer.phone, l10n),
                  style: t.body.copyWith(color: c.textMuted),
                ),
                if (hasEmail) ...[
                  const SizedBox(height: 2),
                  Text(
                    trimmedEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                ],
                const SizedBox(height: IdSpace.s2),
                Text(
                  '$ordersText · $activityText',
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: IdSize.iconMd,
            color: c.textMuted,
          ),
        ],
      ),
    );
  }
}

class _CustomersLoadMoreFooter extends StatelessWidget {
  const _CustomersLoadMoreFooter({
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
            key: const ValueKey<String>('customers-load-more-retry'),
            onPressed: onLoadMore,
            icon: const Icon(Icons.refresh, size: IdSize.iconSm),
            label: Text(l10n.commonRetry),
          ),
        ],
      );
    }

    return Center(
      child: OutlinedButton(
        key: const ValueKey<String>('customers-load-more'),
        onPressed: onLoadMore,
        child: Text(l10n.customersLoadMoreButton),
      ),
    );
  }
}
