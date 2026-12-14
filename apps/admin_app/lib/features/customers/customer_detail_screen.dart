import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/external_launcher.dart';
import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_detail/order_detail_screen.dart';
import 'customer_dialogs.dart';
import 'customers_providers.dart';
import 'customers_repository.dart';

/// Customer detail screen (`/more/customers/:id`): profile edit, suspend/unsuspend, test-account toggle,
/// delete account, addresses CRUD, unpaid dues, and past orders.
class CustomerDetailScreen extends ConsumerWidget {
  const CustomerDetailScreen({super.key, required this.customerId});

  final String customerId;

  Widget _buildBackButton(BuildContext context) {
    return BackButton(
      onPressed: () {
        final router = GoRouter.maybeOf(context);
        if (router != null && router.canPop()) {
          router.pop();
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          router?.go(MoreSection.customers.path);
        }
      },
    );
  }

  Future<void> _refreshAll(WidgetRef ref) async {
    ref
      ..invalidate(customerAddressesProvider(customerId))
      ..invalidate(customerDuesProvider(customerId))
      ..invalidate(customerOrdersProvider(customerId));
    await ref.read(customerDetailProvider(customerId).notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final asyncCustomer = ref.watch(customerDetailProvider(customerId));

    return switch (asyncCustomer) {
      AsyncData<CustomerDetailDto>(:final value) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: _buildBackButton(context),
          title: Text(
            (value.name?.trim().isNotEmpty ?? false)
                ? value.name!.trim()
                : formatPhone(value.phone, l10n),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: () => _refreshAll(ref),
          child: _CustomerDetailBody(customer: value),
        ),
      ),
      AsyncError<CustomerDetailDto>(:final error) => _buildErrorScaffold(
        context,
        ref,
        ApiFailure.from(error),
      ),
      _ => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: _buildBackButton(context),
          title: Text(l10n.customerDetailTitle),
        ),
        body: Semantics(
          key: const ValueKey<String>('customer-detail-loading'),
          label: l10n.commonLoading,
          child: Center(
            child: Text(
              l10n.commonLoading,
              style: context.text.body.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    };
  }

  Widget _buildErrorScaffold(
    BuildContext context,
    WidgetRef ref,
    ApiFailure failure,
  ) {
    final l10n = context.l10n;
    final isNotFound = failure.statusCode == 404;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: _buildBackButton(context),
        title: Text(l10n.customerDetailTitle),
      ),
      body: isNotFound
          ? EmptyState(
              icon: Icons.search_off_outlined,
              title: l10n.customerNotFoundTitle,
              body: l10n.customerNotFoundBody,
            )
          : ErrorState(
              body: failure.userMessage(l10n),
              onRetry: () => unawaited(
                ref.read(customerDetailProvider(customerId).notifier).retry(),
              ),
            ),
    );
  }
}

class _CustomerDetailBody extends StatelessWidget {
  const _CustomerDetailBody({required this.customer});

  final CustomerDetailDto customer;

  void _openOrder(BuildContext context, String orderId) {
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

  void _openCustomer(BuildContext context, String otherCustomerId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.customerDetail(otherCustomerId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CustomerDetailScreen(customerId: otherCustomerId),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s3,
        IdSpace.s4,
        IdSpace.s8,
      ),
      children: [
        _CustomerProfileCard(
          customer: customer,
          onOpenReferrer: (referrerId) => _openCustomer(context, referrerId),
        ),
        const SizedBox(height: IdSpace.s3),
        _CustomerDuesCard(
          customerId: customer.id,
          onOpenOrder: (orderId) => _openOrder(context, orderId),
        ),
        const SizedBox(height: IdSpace.s3),
        _CustomerAddressesCard(customerId: customer.id),
        const SizedBox(height: IdSpace.s3),
        _CustomerOrdersCard(
          customerId: customer.id,
          onOpenOrder: (orderId) => _openOrder(context, orderId),
        ),
      ],
    );
  }
}

class _CustomerProfileCard extends ConsumerStatefulWidget {
  const _CustomerProfileCard({
    required this.customer,
    required this.onOpenReferrer,
  });

  final CustomerDetailDto customer;
  final ValueChanged<String> onOpenReferrer;

  @override
  ConsumerState<_CustomerProfileCard> createState() =>
      _CustomerProfileCardState();
}

class _CustomerProfileCardState extends ConsumerState<_CustomerProfileCard> {
  bool _togglingTest = false;
  bool _deleting = false;

  Future<void> _handleEditProfile() async {
    final updated = await showEditCustomerDialog(
      context,
      customer: widget.customer,
    );
    if (updated == null) return;
    await ref
        .read(customerDetailProvider(widget.customer.id).notifier)
        .applyProfileUpdate();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.customerProfileUpdatedSnack)),
      );
  }

  Future<void> _handleToggleTest(bool nextValue) async {
    if (_togglingTest) return;
    setState(() => _togglingTest = true);
    try {
      await ref
          .read(customerDetailProvider(widget.customer.id).notifier)
          .toggleTestAccount(nextValue);
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _togglingTest = false);
      }
    }
  }

  Future<void> _handleDeleteAccount() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final c = dialogContext.colors;
        return AlertDialog(
          title: Text(l10n.customerDeleteConfirmTitle),
          content: Text(l10n.customerDeleteConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('customer-delete-confirm-button'),
              style: FilledButton.styleFrom(
                backgroundColor: c.danger,
                foregroundColor: c.surface,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.customerDeleteAccountButton),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref
          .read(customerDetailProvider(widget.customer.id).notifier)
          .deleteAccount();
      if (!mounted) return;
      final l10n = context.l10n;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.customerDeletedSnack)));
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(MoreSection.customers.path);
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final cust = widget.customer;

    final trimmedName = cust.name?.trim();
    final hasName = trimmedName != null && trimmedName.isNotEmpty;
    final trimmedEmail = cust.email?.trim();
    final hasEmail = trimmedEmail != null && trimmedEmail.isNotEmpty;
    final telUri = buildTelUri(cust.phone);
    final referredBy = cust.referredBy;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: IdSpace.s2,
                  runSpacing: IdSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l10n.customerProfileSection, style: t.title),
                    StatusChip(
                      label: cust.isActive
                          ? l10n.customersActiveBadge
                          : l10n.newOrderCustomerInactiveBadge,
                      tone: cust.isActive
                          ? StatusTone.success
                          : StatusTone.danger,
                    ),
                    if (cust.isTest == true)
                      StatusChip(
                        label: l10n.customersTestBadge,
                        tone: StatusTone.neutral,
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('customer-edit-profile-button'),
                  onPressed: _deleting
                      ? null
                      : () => unawaited(_handleEditProfile()),
                  icon: const Icon(Icons.edit_outlined, size: IdSize.iconSm),
                  label: Text(l10n.customerEditProfileButton),
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          _ProfileFieldRow(
            label: l10n.customerFieldName,
            value: hasName ? trimmedName : l10n.customerNotGiven,
          ),
          const SizedBox(height: IdSpace.s2),
          Row(
            children: [
              Expanded(
                child: _ProfileFieldRow(
                  label: l10n.customerFieldMobile,
                  value: formatPhone(cust.phone, l10n),
                ),
              ),
              if (telUri != null)
                IconButton(
                  key: const ValueKey<String>('customer-call-button'),
                  tooltip: l10n.orderCallButton,
                  onPressed: () => unawaited(
                    ref.read(externalUriLauncherProvider)(telUri),
                  ),
                  icon: const Icon(Icons.phone_outlined),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          _ProfileFieldRow(
            label: l10n.customerFieldEmail,
            value: hasEmail ? trimmedEmail : l10n.customerNotGiven,
          ),
          const SizedBox(height: IdSpace.s2),
          _ProfileFieldRow(
            label: l10n.customerFieldSince,
            value: formatIstDate(cust.createdAt),
          ),
          const SizedBox(height: IdSpace.s2),
          _ProfileFieldRow(
            label: l10n.customerFieldStatus,
            value: cust.isActive
                ? l10n.customerStatusActiveDetail
                : l10n.customerStatusInactiveDetail,
          ),
          const SizedBox(height: IdSpace.s2),
          if (referredBy == null)
            _ProfileFieldRow(
              label: l10n.customerFieldReferredBy,
              value: l10n.customerReferredNobody,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.customerFieldReferredBy,
                  style: t.caption.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const ValueKey<String>('customer-referrer-link'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, IdSize.touchTarget),
                    ),
                    onPressed: () =>
                        widget.onOpenReferrer(referredBy.referrerId),
                    child: Text(
                      '${(referredBy.referrerName?.trim().isNotEmpty ?? false) ? referredBy.referrerName!.trim() : formatPhone(referredBy.referrerPhone, l10n)} · ${_referralStatusLabel(referredBy.status, l10n)}',
                    ),
                  ),
                ),
              ],
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: IdSpace.s2),
            child: Divider(),
          ),
          SwitchListTile.adaptive(
            key: const ValueKey<String>('customer-test-account-switch'),
            contentPadding: EdgeInsets.zero,
            value: cust.isTest == true,
            title: Text(l10n.customerTestAccountTitle, style: t.body),
            subtitle: Text(
              l10n.customerTestAccountSubtitle,
              style: t.caption.copyWith(color: c.textMuted),
            ),
            onChanged: _togglingTest || _deleting
                ? null
                : (val) => unawaited(_handleToggleTest(val)),
          ),
          const Divider(),
          const SizedBox(height: IdSpace.s2),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
              child: OutlinedButton.icon(
                key: const ValueKey<String>('customer-delete-button'),
                style: OutlinedButton.styleFrom(foregroundColor: c.danger),
                onPressed: _deleting
                    ? null
                    : () => unawaited(_handleDeleteAccount()),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: IdSize.iconSm,
                ),
                label: Text(l10n.customerDeleteAccountButton),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _referralStatusLabel(
    ReferralStatus status,
    AppLocalizations l10n,
  ) {
    return switch (status) {
      ReferralStatus.pending => l10n.customerReferralPending,
      ReferralStatus.qualified => l10n.customerReferralQualified,
      ReferralStatus.rewarded => l10n.customerReferralRewarded,
      ReferralStatus.valueVoid ||
      ReferralStatus.$unknown => l10n.customerReferralVoid,
    };
  }
}

class _ProfileFieldRow extends StatelessWidget {
  const _ProfileFieldRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: t.body),
      ],
    );
  }
}

class _CustomerDuesCard extends ConsumerWidget {
  const _CustomerDuesCard({
    required this.customerId,
    required this.onOpenOrder,
  });

  final String customerId;
  final ValueChanged<String> onOpenOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncDues = ref.watch(customerDuesProvider(customerId));

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.customerDuesSection, style: t.title),
          const SizedBox(height: IdSpace.s3),
          switch (asyncDues) {
            AsyncData<List<OrderDto>>(:final value) =>
              value.isEmpty
                  ? Text(
                      l10n.customerDuesNoneBody,
                      style: t.body.copyWith(color: c.textMuted),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < value.length; i++) ...[
                          if (i > 0) const Divider(height: IdSpace.s4),
                          InkWell(
                            key: ValueKey<String>(
                              'customer-due-order-${value[i].id}',
                            ),
                            borderRadius: BorderRadius.circular(IdRadius.sm),
                            onTap: () => onOpenOrder(value[i].id),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: IdSize.touchTarget,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          value[i].orderNumber,
                                          style: t.orderId,
                                        ),
                                        Text(
                                          formatIstDate(value[i].createdAt),
                                          style: t.caption.copyWith(
                                            color: c.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatRupees(value[i].amountDuePaise),
                                    style: t.title.copyWith(color: c.danger),
                                  ),
                                  const SizedBox(width: IdSpace.s1),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: IdSize.iconMd,
                                    color: c.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            AsyncError<List<OrderDto>>(:final error) => Text(
              ApiFailure.from(error).userMessage(l10n),
              style: t.body.copyWith(color: c.danger),
            ),
            _ => Text(
              l10n.commonLoading,
              style: t.body.copyWith(color: c.textMuted),
            ),
          },
        ],
      ),
    );
  }
}

class _CustomerAddressesCard extends ConsumerWidget {
  const _CustomerAddressesCard({required this.customerId});

  final String customerId;

  Future<void> _handleAddAddress(
    BuildContext context,
    WidgetRef ref,
    List<AddressDto> current,
  ) async {
    final saved = await showAddAddressDialog(
      context,
      customerId: customerId,
      makePrimary: current.isEmpty,
    );
    if (saved == null) return;
    ref.invalidate(customerAddressesProvider(customerId));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.customerAddressSavedSnack)),
      );
  }

  Future<void> _handleEditAddress(
    BuildContext context,
    WidgetRef ref,
    AddressDto existing,
  ) async {
    final saved = await showEditAddressDialog(
      context,
      customerId: customerId,
      existing: existing,
    );
    if (saved == null) return;
    ref.invalidate(customerAddressesProvider(customerId));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.customerAddressSavedSnack)),
      );
  }

  Future<void> _handleDeleteAddress(
    BuildContext context,
    WidgetRef ref,
    AddressDto address,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final c = dialogContext.colors;
        return AlertDialog(
          title: Text(l10n.customerDeleteAddressTitle(address.label)),
          content: Text(l10n.customerDeleteAddressBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('customer-address-delete-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: c.danger,
                foregroundColor: c.surface,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.customerDeleteAddressConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(customersRepositoryProvider)
          .deleteAddress(customerId: customerId, addressId: address.id);
      ref.invalidate(customerAddressesProvider(customerId));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.customerAddressDeletedSnack)),
        );
    } on Object catch (error) {
      if (!context.mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncAddresses = ref.watch(customerAddressesProvider(customerId));
    final currentAddresses = switch (asyncAddresses) {
      AsyncData<List<AddressDto>>(:final value) => value,
      _ => const <AddressDto>[],
    };
    final atMax = currentAddresses.length >= maxCustomerAddresses;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.customerAddressesSection, style: t.title),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('customer-add-address-button'),
                  onPressed: atMax
                      ? null
                      : () => unawaited(
                          _handleAddAddress(context, ref, currentAddresses),
                        ),
                  icon: const Icon(
                    Icons.add_location_alt_outlined,
                    size: IdSize.iconSm,
                  ),
                  label: Text(l10n.newOrderAddAddressButton),
                ),
              ),
            ],
          ),
          if (atMax) ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              l10n.customerAddressesMaxHint,
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
          const SizedBox(height: IdSpace.s3),
          switch (asyncAddresses) {
            AsyncData<List<AddressDto>>(:final value) =>
              value.isEmpty
                  ? Text(
                      l10n.customerAddressesEmptyBody,
                      style: t.body.copyWith(color: c.textMuted),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < value.length; i++) ...[
                          if (i > 0) const Divider(height: IdSpace.s4),
                          _AddressItemRow(
                            address: value[i],
                            onEdit: () => unawaited(
                              _handleEditAddress(context, ref, value[i]),
                            ),
                            onDelete: () => unawaited(
                              _handleDeleteAddress(context, ref, value[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
            AsyncError<List<AddressDto>>(:final error) => Text(
              ApiFailure.from(error).userMessage(l10n),
              style: t.body.copyWith(color: c.danger),
            ),
            _ => Text(
              l10n.commonLoading,
              style: t.body.copyWith(color: c.textMuted),
            ),
          },
        ],
      ),
    );
  }
}

class _AddressItemRow extends StatelessWidget {
  const _AddressItemRow({
    required this.address,
    required this.onEdit,
    required this.onDelete,
  });

  final AddressDto address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final landmark = address.landmark?.trim();

    return Row(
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
                  Text(address.label, style: t.title),
                  if (address.isPrimary)
                    StatusChip(
                      label: l10n.newOrderPrimaryBadge,
                      tone: StatusTone.accent,
                    ),
                  if (!address.serviceable)
                    StatusChip(
                      label: l10n.customerOutsideAreaBadge,
                      tone: StatusTone.warning,
                    ),
                ],
              ),
              const SizedBox(height: IdSpace.s1),
              Text(address.formatted, style: t.body),
              if (landmark != null && landmark.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(landmark, style: t.caption.copyWith(color: c.textMuted)),
              ],
            ],
          ),
        ),
        IconButton(
          key: ValueKey<String>('customer-address-edit-${address.id}'),
          tooltip: l10n.customerEditAddressTooltip(address.label),
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: IdSize.iconMd),
        ),
        IconButton(
          key: ValueKey<String>('customer-address-delete-${address.id}'),
          tooltip: l10n.customerDeleteAddressTooltip(address.label),
          color: c.danger,
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded, size: IdSize.iconMd),
        ),
      ],
    );
  }
}

class _CustomerOrdersCard extends ConsumerWidget {
  const _CustomerOrdersCard({
    required this.customerId,
    required this.onOpenOrder,
  });

  final String customerId;
  final ValueChanged<String> onOpenOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncOrders = ref.watch(customerOrdersProvider(customerId));

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.customerOrdersSection, style: t.title),
          const SizedBox(height: IdSpace.s3),
          switch (asyncOrders) {
            AsyncData<CustomerOrdersState>(:final value) =>
              value.items.isEmpty
                  ? Text(
                      l10n.customerOrdersEmptyBody,
                      style: t.body.copyWith(color: c.textMuted),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < value.items.length; i++) ...[
                          if (i > 0) const Divider(height: IdSpace.s4),
                          _CustomerOrderRow(
                            order: value.items[i],
                            onTap: () => onOpenOrder(value.items[i].id),
                          ),
                        ],
                        if (value.hasMore) ...[
                          const SizedBox(height: IdSpace.s3),
                          Center(
                            child: OutlinedButton(
                              key: const ValueKey<String>(
                                'customer-orders-load-more',
                              ),
                              onPressed: value.isLoadingMore
                                  ? null
                                  : () => unawaited(
                                      ref
                                          .read(
                                            customerOrdersProvider(
                                              customerId,
                                            ).notifier,
                                          )
                                          .loadNextPage(),
                                    ),
                              child: Text(l10n.ordersLoadMoreButton),
                            ),
                          ),
                        ],
                      ],
                    ),
            AsyncError<CustomerOrdersState>(:final error) => Text(
              ApiFailure.from(error).userMessage(l10n),
              style: t.body.copyWith(color: c.danger),
            ),
            _ => Text(
              l10n.commonLoading,
              style: t.body.copyWith(color: c.textMuted),
            ),
          },
        ],
      ),
    );
  }
}

class _CustomerOrderRow extends StatelessWidget {
  const _CustomerOrderRow({required this.order, required this.onTap});

  final OrderDto order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final hasDue = order.duesWaivedAt == null && order.amountDuePaise > 0;

    return InkWell(
      key: ValueKey<String>('customer-order-${order.id}'),
      borderRadius: BorderRadius.circular(IdRadius.sm),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(order.orderNumber, style: t.orderId),
                      OrderStatusChip(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatIstDate(order.createdAt),
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  formatRupees(order.totalPaise),
                  style: t.body.copyWith(fontWeight: FontWeight.w600),
                ),
                if (hasDue)
                  Text(
                    context.l10n.ordersRowAmountDue(
                      formatRupees(order.amountDuePaise),
                    ),
                    style: t.caption.copyWith(
                      color: c.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: IdSpace.s1),
            Icon(
              Icons.chevron_right_rounded,
              size: IdSize.iconMd,
              color: c.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
