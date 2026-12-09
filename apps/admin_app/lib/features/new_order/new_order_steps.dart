import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'new_order_models.dart';

/// Step 1: Search existing customers by phone/name or create a new customer (`+91`).
class NewOrderCustomerStep extends StatelessWidget {
  const NewOrderCustomerStep({
    super.key,
    required this.searchController,
    required this.searching,
    required this.searchFailure,
    required this.results,
    required this.selectedCustomer,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onRetrySearch,
    required this.onSelectCustomer,
    required this.onClearSelectedCustomer,
    required this.onAddCustomer,
  });

  final TextEditingController searchController;
  final bool searching;
  final ApiFailure? searchFailure;
  final List<CustomerListItemDto> results;
  final SelectedOrderCustomer? selectedCustomer;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onRetrySearch;
  final ValueChanged<SelectedOrderCustomer> onSelectCustomer;
  final VoidCallback onClearSelectedCustomer;
  final VoidCallback onAddCustomer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final query = searchController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey<String>('new-order-customer-search'),
          controller: searchController,
          textInputAction: TextInputAction.search,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: l10n.newOrderCustomerSearchHint,
            prefixIcon: const Icon(Icons.search, size: IdSize.iconMd),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l10n.ordersSearchClearTooltip,
                    icon: const Icon(Icons.close, size: IdSize.iconMd),
                    onPressed: onClearSearch,
                  ),
          ),
        ),
        const SizedBox(height: IdSpace.s3),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey<String>('new-order-add-customer-button'),
            onPressed: onAddCustomer,
            icon: const Icon(Icons.person_add_outlined, size: IdSize.iconMd),
            label: Text(l10n.newOrderAddCustomerButton),
          ),
        ),
        if (selectedCustomer != null) ...[
          const SizedBox(height: IdSpace.s4),
          _SelectedCustomerCard(
            customer: selectedCustomer!,
            onClear: onClearSelectedCustomer,
          ),
        ],
        const SizedBox(height: IdSpace.s4),
        if (searching)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: IdSpace.s6),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (searchFailure != null)
          ErrorState(
            body: searchFailure!.userMessage(l10n),
            onRetry: onRetrySearch,
          )
        else if (query.length < 2 && selectedCustomer == null)
          EmptyState(
            icon: Icons.person_search_outlined,
            title: l10n.newOrderEmptyTitle,
            body: l10n.newOrderEmptyBody,
          )
        else if (query.length >= 2 && results.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: IdSpace.s4),
            child: Text(
              l10n.newOrderCustomerNoMatches,
              style: t.body.copyWith(color: c.textMuted),
              textAlign: TextAlign.center,
            ),
          )
        else if (query.length >= 2)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < results.length; i++) ...[
                if (i > 0) const SizedBox(height: IdSpace.s2),
                _CustomerResultTile(
                  customer: results[i],
                  isSelected: selectedCustomer?.id == results[i].id,
                  onTap: () => onSelectCustomer(
                    SelectedOrderCustomer.fromListItem(results[i]),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _SelectedCustomerCard extends StatelessWidget {
  const _SelectedCustomerCard({required this.customer, required this.onClear});

  final SelectedOrderCustomer customer;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final displayName = (customer.name?.trim().isNotEmpty ?? false)
        ? customer.name!.trim()
        : l10n.commonUnnamedCustomer;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.newOrderCustomerSelectedLabel,
                  style: t.labelSm.copyWith(color: c.textMuted),
                ),
              ),
              TextButton(
                onPressed: onClear,
                child: Text(l10n.newOrderCustomerChangeButton),
              ),
            ],
          ),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(displayName, style: t.title),
              if (!customer.isActive)
                StatusChip(
                  label: l10n.newOrderCustomerInactiveBadge,
                  tone: StatusTone.danger,
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s1),
          Text(
            formatPhone(customer.phone, l10n),
            style: t.body.copyWith(color: c.textMuted),
          ),
          if (!customer.isActive) ...[
            const SizedBox(height: IdSpace.s3),
            _InlineNotice(
              tone: StatusTone.danger,
              message: l10n.newOrderCustomerInactiveWarning,
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerResultTile extends StatelessWidget {
  const _CustomerResultTile({
    required this.customer,
    required this.isSelected,
    required this.onTap,
  });

  final CustomerListItemDto customer;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final displayName = (customer.name?.trim().isNotEmpty ?? false)
        ? customer.name!.trim()
        : l10n.commonUnnamedCustomer;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.lg),
          side: BorderSide(color: isSelected ? c.primary : c.border),
        ),
        child: InkWell(
          key: ValueKey<String>('new-order-customer-${customer.id}'),
          borderRadius: BorderRadius.circular(IdRadius.lg),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.all(IdSpace.s3),
              child: Row(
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
                              displayName,
                              style: t.title.copyWith(color: c.text),
                            ),
                            if (!customer.isActive)
                              StatusChip(
                                label: l10n.newOrderCustomerInactiveBadge,
                                tone: StatusTone.danger,
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatPhone(customer.phone, l10n),
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: IdSize.iconMd,
                    color: isSelected ? c.primary : c.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Step 2: Select or add a saved address and check service-area rules.
class NewOrderAddressStep extends StatelessWidget {
  const NewOrderAddressStep({
    super.key,
    required this.loading,
    required this.loadFailure,
    required this.addresses,
    required this.selectedAddressId,
    required this.areaCheckResult,
    required this.checkingArea,
    required this.outsideReasonController,
    required this.onRetryLoad,
    required this.onSelectAddress,
    required this.onAddAddress,
    required this.onOutsideReasonChanged,
  });

  final bool loading;
  final ApiFailure? loadFailure;
  final List<AddressDto> addresses;
  final String? selectedAddressId;
  final CheckAddressResultDto? areaCheckResult;
  final bool checkingArea;
  final TextEditingController outsideReasonController;
  final VoidCallback onRetryLoad;
  final ValueChanged<AddressDto> onSelectAddress;
  final VoidCallback onAddAddress;
  final VoidCallback onOutsideReasonChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.text;

    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: IdSpace.s8),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (loadFailure != null) {
      return ErrorState(
        body: loadFailure!.userMessage(l10n),
        onRetry: onRetryLoad,
      );
    }

    final areaState = evaluateAreaCheck(
      areaCheckResult,
      checking: checkingArea,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: IdSpace.s2,
          runSpacing: IdSpace.s2,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.newOrderAddressHeading, style: t.title),
            OutlinedButton.icon(
              key: const ValueKey<String>('new-order-add-address-button'),
              onPressed: onAddAddress,
              icon: const Icon(
                Icons.add_location_alt_outlined,
                size: IdSize.iconMd,
              ),
              label: Text(l10n.newOrderAddAddressButton),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s3),
        if (addresses.isEmpty)
          EmptyState(
            icon: Icons.location_on_outlined,
            title: l10n.newOrderNoAddressesTitle,
            body: l10n.newOrderNoAddressesBody,
          )
        else ...[
          for (var i = 0; i < addresses.length; i++) ...[
            if (i > 0) const SizedBox(height: IdSpace.s2),
            _AddressChoiceTile(
              address: addresses[i],
              selected: addresses[i].id == selectedAddressId,
              onTap: () => onSelectAddress(addresses[i]),
            ),
          ],
          if (selectedAddressId != null) ...[
            const SizedBox(height: IdSpace.s4),
            _AreaNoticeSection(
              state: areaState,
              result: areaCheckResult,
              outsideReasonController: outsideReasonController,
              onOutsideReasonChanged: onOutsideReasonChanged,
            ),
          ],
        ],
      ],
    );
  }
}

class _AddressChoiceTile extends StatelessWidget {
  const _AddressChoiceTile({
    required this.address,
    required this.selected,
    required this.onTap,
  });

  final AddressDto address;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.lg),
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          key: ValueKey<String>('new-order-address-${address.id}'),
          borderRadius: BorderRadius.circular(IdRadius.lg),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.all(IdSpace.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: IdSize.iconMd,
                    color: selected ? c.primary : c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s3),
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
                                tone: StatusTone.info,
                              ),
                          ],
                        ),
                        const SizedBox(height: IdSpace.s1),
                        Text(
                          address.formatted,
                          style: t.body.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AreaNoticeSection extends StatelessWidget {
  const _AreaNoticeSection({
    required this.state,
    required this.result,
    required this.outsideReasonController,
    required this.onOutsideReasonChanged,
  });

  final AreaCheckState state;
  final CheckAddressResultDto? result;
  final TextEditingController outsideReasonController;
  final VoidCallback onOutsideReasonChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final km = result?.distanceKm?.toStringAsFixed(1);

    return switch (state) {
      AreaCheckState.checking => _InlineNotice(
        tone: StatusTone.neutral,
        message: l10n.newOrderAreaChecking,
      ),
      AreaCheckState.inside => _InlineNotice(
        tone: StatusTone.success,
        message: km != null
            ? l10n.newOrderAreaInsideWithKm(km)
            : l10n.newOrderAreaInside,
      ),
      AreaCheckState.needsLocation => _InlineNotice(
        tone: StatusTone.warning,
        message: l10n.newOrderAreaNeedsLocation,
      ),
      AreaCheckState.outside => IdCard(
        padding: const EdgeInsets.all(IdSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InlineNotice(
              tone: StatusTone.warning,
              message:
                  result?.reason == NotServiceableReason.outsideRadius &&
                      km != null
                  ? l10n.newOrderAreaOutsideRadius(km)
                  : l10n.newOrderAreaOutsidePincode,
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.newOrderOutsideReasonLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('new-order-outside-reason-input'),
              controller: outsideReasonController,
              maxLines: 2,
              maxLength: overrideReasonMaxLength,
              onChanged: (_) => onOutsideReasonChanged(),
              decoration: InputDecoration(
                hintText: l10n.newOrderOutsideReasonHint,
                helperText: l10n.newOrderOverrideReasonHelper,
              ),
            ),
          ],
        ),
      ),
      AreaCheckState.unknown => const SizedBox.shrink(),
    };
  }
}

/// Step 3: Pick active catalogue items, optional promo code, Express toggle, and live quote preview.
class NewOrderItemsStep extends StatelessWidget {
  const NewOrderItemsStep({
    super.key,
    required this.loadingCatalog,
    required this.catalogFailure,
    required this.categories,
    required this.quantities,
    required this.expressEnabledInConfig,
    required this.basketAllowsExpress,
    required this.express,
    required this.promoController,
    required this.quoting,
    required this.quote,
    required this.quoteFailure,
    required this.onRetryCatalog,
    required this.onChangeQuantity,
    required this.onToggleExpress,
    required this.onPromoChanged,
  });

  final bool loadingCatalog;
  final ApiFailure? catalogFailure;
  final List<CatalogCategoryDto> categories;
  final Map<String, int> quantities;
  final bool expressEnabledInConfig;
  final bool basketAllowsExpress;
  final bool express;
  final TextEditingController promoController;
  final bool quoting;
  final QuoteDto? quote;
  final ApiFailure? quoteFailure;
  final VoidCallback onRetryCatalog;
  final void Function(String itemId, int nextQty) onChangeQuantity;
  final ValueChanged<bool> onToggleExpress;
  final ValueChanged<String> onPromoChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (loadingCatalog) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: IdSpace.s8),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (catalogFailure != null) {
      return ErrorState(
        body: catalogFailure!.userMessage(l10n),
        onRetry: onRetryCatalog,
      );
    }

    final activeCategories = categories
        .where((cat) => cat.isActive && cat.items.any((it) => it.isActive))
        .toList();

    if (activeCategories.isEmpty) {
      return EmptyState(
        icon: Icons.checkroom_outlined,
        title: l10n.newOrderCatalogEmpty,
      );
    }

    final hasItems = quantities.values.any((q) => q > 0);
    final canSwitchExpress = expressEnabledInConfig && basketAllowsExpress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < activeCategories.length; i++) ...[
          if (i > 0) const SizedBox(height: IdSpace.s4),
          Text(activeCategories[i].name, style: t.title),
          const SizedBox(height: IdSpace.s2),
          IdCard(
            child: Column(
              children: [
                for (
                  var j = 0;
                  j <
                      activeCategories[i].items
                          .where((it) => it.isActive)
                          .length;
                  j++
                ) ...[
                  if (j > 0) Divider(height: 1, color: c.border),
                  _CatalogItemStepperRow(
                    item: activeCategories[i].items
                        .where((it) => it.isActive)
                        .elementAt(j),
                    quantity:
                        quantities[activeCategories[i].items
                            .where((it) => it.isActive)
                            .elementAt(j)
                            .id] ??
                        0,
                    onChangeQuantity: onChangeQuantity,
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: IdSpace.s4),
        if (expressEnabledInConfig)
          IdCard(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s4,
              vertical: IdSpace.s2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.newOrderExpressTitle, style: t.title),
                            Text(
                              l10n.newOrderExpressSubtitle,
                              style: t.caption.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        key: const ValueKey<String>('new-order-express-switch'),
                        value: express,
                        onChanged: canSwitchExpress ? onToggleExpress : null,
                      ),
                    ],
                  ),
                ),
                if (hasItems && !basketAllowsExpress) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: IdSpace.s2),
                    child: Text(
                      l10n.newOrderExpressUnavailableHint,
                      style: t.caption.copyWith(color: c.warning),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: IdSpace.s3),
        Text(
          l10n.newOrderPromoLabel,
          style: t.labelSm.copyWith(color: c.text),
        ),
        const SizedBox(height: IdSpace.s1),
        TextField(
          key: const ValueKey<String>('new-order-promo-input'),
          controller: promoController,
          textCapitalization: TextCapitalization.characters,
          onChanged: onPromoChanged,
          decoration: InputDecoration(hintText: l10n.newOrderPromoHint),
        ),
        if (hasItems) ...[
          const SizedBox(height: IdSpace.s4),
          NewOrderQuoteBreakdownCard(
            cardKey: const ValueKey<String>('new-order-quote-card'),
            quote: quote,
            quoting: quoting,
            quoteFailure: quoteFailure,
            expressRequested: express,
          ),
        ],
      ],
    );
  }
}

class _CatalogItemStepperRow extends StatelessWidget {
  const _CatalogItemStepperRow({
    required this.item,
    required this.quantity,
    required this.onChangeQuantity,
  });

  final CatalogItemDto item;
  final int quantity;
  final void Function(String itemId, int nextQty) onChangeQuantity;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final hasOffer =
        item.offerPricePaise != null && item.offerPricePaise! < item.pricePaise;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s3,
        vertical: IdSpace.s2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: t.body.copyWith(color: c.text)),
                const SizedBox(height: 2),
                Wrap(
                  spacing: IdSpace.s2,
                  children: [
                    Text(
                      '${formatRupees(item.effectivePricePaise)} / ${unitShortLabel(item.unit)}',
                      style: t.caption.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (hasOffer)
                      Text(
                        formatRupees(item.pricePaise),
                        style: t.caption.copyWith(
                          color: c.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: ValueKey<String>('new-order-item-dec-${item.id}'),
                onPressed: quantity > 0
                    ? () => onChangeQuantity(item.id, quantity - 1)
                    : null,
                icon: const Icon(
                  Icons.remove_circle_outline,
                  size: IdSize.iconLg,
                ),
              ),
              SizedBox(
                width: 28,
                child: Text(
                  '$quantity',
                  textAlign: TextAlign.center,
                  style: t.title.copyWith(color: c.text),
                ),
              ),
              IconButton(
                key: ValueKey<String>('new-order-item-inc-${item.id}'),
                onPressed: quantity < 99
                    ? () => onChangeQuantity(item.id, quantity + 1)
                    : null,
                icon: Icon(
                  Icons.add_circle_outline,
                  size: IdSize.iconLg,
                  color: c.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Reusable quote summary card showing items subtotal, discount, travel charge, Express charge, and total.
class NewOrderQuoteBreakdownCard extends StatelessWidget {
  const NewOrderQuoteBreakdownCard({
    super.key,
    this.cardKey,
    required this.quote,
    required this.quoting,
    required this.quoteFailure,
    required this.expressRequested,
  });

  final Key? cardKey;
  final QuoteDto? quote;
  final bool quoting;
  final ApiFailure? quoteFailure;
  final bool expressRequested;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (quoteFailure != null) {
      return IdCard(
        key: cardKey,
        padding: const EdgeInsets.all(IdSpace.s4),
        child: _InlineNotice(
          tone: StatusTone.danger,
          message: quoteFailure!.userMessage(l10n),
        ),
      );
    }

    final q = quote;
    if (q == null) {
      return IdCard(
        key: cardKey,
        padding: const EdgeInsets.all(IdSpace.s4),
        child: Text(
          l10n.newOrderQuoteUpdating,
          style: t.body.copyWith(color: c.textMuted),
        ),
      );
    }

    final promoErr = promoErrorMessage(q, l10n);
    final minShortfall = (q.minOrderShortfallPaise ?? 0).toInt();
    final freeTravelShortfall = (q.freeTravelShortfallPaise ?? 0).toInt();

    Widget row(String label, String value, {bool bold = false, Color? color}) {
      final style = bold
          ? t.title.copyWith(color: color ?? c.text)
          : t.body.copyWith(color: color ?? c.text);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: style)),
            Text(value, style: style),
          ],
        ),
      );
    }

    return IdCard(
      key: cardKey,
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.newOrderQuoteHeading, style: t.title)),
              if (quoting)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          row(l10n.newOrderSubtotalLabel, formatRupees(q.subtotalPaise)),
          if (q.discountPaise > 0)
            row(
              l10n.newOrderDiscountLabel,
              '−${formatRupees(q.discountPaise)}',
              color: c.success,
            ),
          row(
            l10n.newOrderTravelChargeLabel,
            formatTravelCharge(q.deliveryFeePaise, l10n),
          ),
          if (expressRequested || q.expressFeePaise > 0)
            row(
              l10n.newOrderExpressChargeLabel,
              formatRupees(q.expressFeePaise),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
            child: Divider(height: 1, color: c.border),
          ),
          row(
            l10n.newOrderTotalLabel,
            formatRupees(q.totalPaise),
            bold: true,
          ),
          if (freeTravelShortfall > 0) ...[
            const SizedBox(height: IdSpace.s2),
            Text(
              l10n.newOrderFreeTravelHint(formatRupees(freeTravelShortfall)),
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
          if (promoErr != null) ...[
            const SizedBox(height: IdSpace.s2),
            _InlineNotice(tone: StatusTone.warning, message: promoErr),
          ],
          if (minShortfall > 0) ...[
            const SizedBox(height: IdSpace.s2),
            _InlineNotice(
              tone: StatusTone.danger,
              message: l10n.newOrderMinOrderHint(formatRupees(minShortfall)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Step 4: Select pickup and delivery dates & slots, with optional full-window override.
class NewOrderSlotsStep extends StatelessWidget {
  const NewOrderSlotsStep({
    super.key,
    required this.loadingPickup,
    required this.pickupFailure,
    required this.pickupSlots,
    required this.selectedPickup,
    required this.allowFullPickup,
    required this.capacityReasonController,
    required this.loadingDelivery,
    required this.deliveryFailure,
    required this.deliverySlots,
    required this.selectedDelivery,
    required this.onRetryPickup,
    required this.onSelectPickup,
    required this.onToggleAllowFullPickup,
    required this.onCapacityReasonChanged,
    required this.onRetryDelivery,
    required this.onSelectDelivery,
  });

  final bool loadingPickup;
  final ApiFailure? pickupFailure;
  final List<ScheduleSlotOption> pickupSlots;
  final ScheduleSlotOption? selectedPickup;
  final bool allowFullPickup;
  final TextEditingController capacityReasonController;
  final bool loadingDelivery;
  final ApiFailure? deliveryFailure;
  final List<ScheduleSlotOption> deliverySlots;
  final ScheduleSlotOption? selectedDelivery;
  final VoidCallback onRetryPickup;
  final ValueChanged<ScheduleSlotOption> onSelectPickup;
  final ValueChanged<bool> onToggleAllowFullPickup;
  final VoidCallback onCapacityReasonChanged;
  final VoidCallback onRetryDelivery;
  final ValueChanged<ScheduleSlotOption> onSelectDelivery;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (loadingPickup) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: IdSpace.s8),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (pickupFailure != null) {
      return ErrorState(
        body: pickupFailure!.userMessage(l10n),
        onRetry: onRetryPickup,
      );
    }

    final hasFullPickupSlots = pickupSlots.any((s) => s.isFull);
    final visiblePickupSlots = pickupSlots
        .where((s) => s.available || s.isFull)
        .toList();
    final visibleDeliverySlots = deliverySlots
        .where((s) => s.available)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.newOrderPickupSlotHeading, style: t.title),
        const SizedBox(height: IdSpace.s2),
        if (hasFullPickupSlots) ...[
          IdCard(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s4,
              vertical: IdSpace.s2,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.newOrderAllowFullSlotTitle, style: t.body),
                        Text(
                          l10n.newOrderAllowFullSlotSubtitle,
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    key: const ValueKey<String>(
                      'new-order-capacity-override-switch',
                    ),
                    value: allowFullPickup,
                    onChanged: onToggleAllowFullPickup,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: IdSpace.s3),
        ],
        if (visiblePickupSlots.isEmpty)
          Text(
            l10n.newOrderNoSlotsAvailable,
            style: t.body.copyWith(color: c.textMuted),
          )
        else
          _GroupedSlotSelector(
            keyPrefix: 'new-order-pickup-slot',
            slots: visiblePickupSlots,
            selected: selectedPickup,
            allowSelectingFull: allowFullPickup,
            onSelect: onSelectPickup,
          ),
        if (selectedPickup != null && selectedPickup!.isFull) ...[
          const SizedBox(height: IdSpace.s3),
          IdCard(
            padding: const EdgeInsets.all(IdSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.newOrderCapacityReasonLabel,
                  style: t.labelSm.copyWith(color: c.text),
                ),
                const SizedBox(height: IdSpace.s1),
                TextField(
                  key: const ValueKey<String>(
                    'new-order-capacity-reason-input',
                  ),
                  controller: capacityReasonController,
                  maxLines: 2,
                  maxLength: overrideReasonMaxLength,
                  onChanged: (_) => onCapacityReasonChanged(),
                  decoration: InputDecoration(
                    hintText: l10n.newOrderCapacityReasonHint,
                    helperText: l10n.newOrderOverrideReasonHelper,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: IdSpace.s5),
        Text(l10n.newOrderDeliverySlotHeading, style: t.title),
        const SizedBox(height: IdSpace.s2),
        if (selectedPickup == null)
          Text(
            l10n.newOrderPickPickupFirst,
            style: t.body.copyWith(color: c.textMuted),
          )
        else if (loadingDelivery)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: IdSpace.s4),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (deliveryFailure != null)
          ErrorState(
            body: deliveryFailure!.userMessage(l10n),
            onRetry: onRetryDelivery,
          )
        else if (visibleDeliverySlots.isEmpty)
          Text(
            l10n.newOrderNoSlotsAvailable,
            style: t.body.copyWith(color: c.textMuted),
          )
        else
          _GroupedSlotSelector(
            keyPrefix: 'new-order-delivery-slot',
            slots: visibleDeliverySlots,
            selected: selectedDelivery,
            allowSelectingFull: false,
            onSelect: onSelectDelivery,
          ),
      ],
    );
  }
}

class _GroupedSlotSelector extends StatelessWidget {
  const _GroupedSlotSelector({
    required this.keyPrefix,
    required this.slots,
    required this.selected,
    required this.allowSelectingFull,
    required this.onSelect,
  });

  final String keyPrefix;
  final List<ScheduleSlotOption> slots;
  final ScheduleSlotOption? selected;
  final bool allowSelectingFull;
  final ValueChanged<ScheduleSlotOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final byDate = <String, List<ScheduleSlotOption>>{};
    for (final s in slots) {
      byDate.putIfAbsent(s.date, () => <ScheduleSlotOption>[]).add(s);
    }
    final dates = byDate.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < dates.length; i++) ...[
          if (i > 0) const SizedBox(height: IdSpace.s3),
          Text(
            formatCalendarDate(dates[i]),
            style: t.labelSm.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s1),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            children: [
              for (final s in byDate[dates[i]]!)
                _SlotOptionButton(
                  buttonKey: ValueKey<String>('$keyPrefix-${s.key}'),
                  slot: s,
                  isSelected: selected == s,
                  enabled: s.available || (s.isFull && allowSelectingFull),
                  fullBadgeLabel: l10n.newOrderSlotFullBadge,
                  onTap: () => onSelect(s),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SlotOptionButton extends StatelessWidget {
  const _SlotOptionButton({
    required this.buttonKey,
    required this.slot,
    required this.isSelected,
    required this.enabled,
    required this.fullBadgeLabel,
    required this.onTap,
  });

  final Key buttonKey;
  final ScheduleSlotOption slot;
  final bool isSelected;
  final bool enabled;
  final String fullBadgeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      child: Material(
        color: isSelected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.md),
          side: BorderSide(color: isSelected ? c.primary : c.borderStrong),
        ),
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(IdRadius.md),
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IdSpace.s3,
                vertical: IdSpace.s2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    slot.label,
                    style: t.body.copyWith(
                      color: enabled ? c.text : c.textMuted,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                  if (slot.isFull) ...[
                    const SizedBox(width: IdSpace.s2),
                    StatusChip(label: fullBadgeLabel, tone: StatusTone.warning),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Step 5: Final review, payment method, pickup/care notes, and `DUES_OUTSTANDING` override.
class NewOrderReviewStep extends StatelessWidget {
  const NewOrderReviewStep({
    super.key,
    required this.customer,
    required this.address,
    required this.pickupSlot,
    required this.deliverySlot,
    required this.express,
    required this.quote,
    required this.paymentMethod,
    required this.instructionsController,
    required this.careNoteController,
    required this.duesWarningMessage,
    required this.ignoreDues,
    required this.duesReasonController,
    required this.submitting,
    required this.onSelectPaymentMethod,
    required this.onToggleIgnoreDues,
    required this.onDuesReasonChanged,
  });

  final SelectedOrderCustomer customer;
  final AddressDto address;
  final ScheduleSlotOption pickupSlot;
  final ScheduleSlotOption deliverySlot;
  final bool express;
  final QuoteDto quote;
  final PaymentMethod paymentMethod;
  final TextEditingController instructionsController;
  final TextEditingController careNoteController;
  final String? duesWarningMessage;
  final bool ignoreDues;
  final TextEditingController duesReasonController;
  final bool submitting;
  final ValueChanged<PaymentMethod> onSelectPaymentMethod;
  final ValueChanged<bool> onToggleIgnoreDues;
  final VoidCallback onDuesReasonChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final displayName = (customer.name?.trim().isNotEmpty ?? false)
        ? customer.name!.trim()
        : l10n.commonUnnamedCustomer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (duesWarningMessage != null) ...[
          IdCard(
            key: const ValueKey<String>('new-order-dues-warning-card'),
            padding: const EdgeInsets.all(IdSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.newOrderDuesWarningTitle,
                  style: t.title.copyWith(color: c.warning),
                ),
                const SizedBox(height: IdSpace.s2),
                _InlineNotice(
                  tone: StatusTone.warning,
                  message: duesWarningMessage!,
                ),
                const SizedBox(height: IdSpace.s2),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.newOrderDuesOverrideToggle,
                          style: t.body.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Switch(
                        key: const ValueKey<String>(
                          'new-order-dues-override-switch',
                        ),
                        value: ignoreDues,
                        onChanged: submitting ? null : onToggleIgnoreDues,
                      ),
                    ],
                  ),
                ),
                if (ignoreDues) ...[
                  const SizedBox(height: IdSpace.s2),
                  Text(
                    l10n.newOrderDuesReasonLabel,
                    style: t.labelSm.copyWith(color: c.text),
                  ),
                  const SizedBox(height: IdSpace.s1),
                  TextField(
                    key: const ValueKey<String>(
                      'new-order-dues-reason-input',
                    ),
                    controller: duesReasonController,
                    enabled: !submitting,
                    maxLines: 2,
                    maxLength: overrideReasonMaxLength,
                    onChanged: (_) => onDuesReasonChanged(),
                    decoration: InputDecoration(
                      hintText: l10n.newOrderDuesReasonHint,
                      helperText: l10n.deliveryReasonHelper,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s4),
        ],
        IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.newOrderReviewCustomerHeading,
                style: t.labelSm.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s1),
              Text(displayName, style: t.title),
              Text(
                formatPhone(customer.phone, l10n),
                style: t.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s2),
              Text(address.formatted, style: t.body),
            ],
          ),
        ),
        const SizedBox(height: IdSpace.s3),
        IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: IdSpace.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.newOrderReviewScheduleHeading,
                    style: t.labelSm.copyWith(color: c.textMuted),
                  ),
                  if (express) const ExpressBadge(),
                ],
              ),
              const SizedBox(height: IdSpace.s2),
              Text(
                l10n.ordersRowPickupSchedule(
                  formatCalendarDate(pickupSlot.date),
                  pickupSlot.label,
                ),
                style: t.body,
              ),
              const SizedBox(height: IdSpace.s1),
              Text(
                l10n.ordersRowDeliverySchedule(
                  formatCalendarDate(deliverySlot.date),
                  deliverySlot.label,
                ),
                style: t.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: IdSpace.s3),
        NewOrderQuoteBreakdownCard(
          quote: quote,
          quoting: false,
          quoteFailure: null,
          expressRequested: express,
        ),
        const SizedBox(height: IdSpace.s4),
        Text(l10n.newOrderPaymentHeading, style: t.title),
        const SizedBox(height: IdSpace.s2),
        _PaymentMethodOption(
          tileKey: const ValueKey<String>('new-order-payment-COD'),
          title: l10n.newOrderPaymentCodTitle,
          hint: l10n.newOrderPaymentCodHint,
          selected: paymentMethod == PaymentMethod.cod,
          enabled: !submitting,
          onTap: () => onSelectPaymentMethod(PaymentMethod.cod),
        ),
        const SizedBox(height: IdSpace.s2),
        _PaymentMethodOption(
          tileKey: const ValueKey<String>('new-order-payment-ONLINE'),
          title: l10n.newOrderPaymentOnlineTitle,
          hint: l10n.newOrderPaymentOnlineHint,
          selected: paymentMethod == PaymentMethod.online,
          enabled: !submitting,
          onTap: () => onSelectPaymentMethod(PaymentMethod.online),
        ),
        const SizedBox(height: IdSpace.s4),
        Text(
          l10n.newOrderInstructionsLabel,
          style: t.labelSm.copyWith(color: c.text),
        ),
        const SizedBox(height: IdSpace.s1),
        TextField(
          key: const ValueKey<String>('new-order-instructions-input'),
          controller: instructionsController,
          enabled: !submitting,
          maxLines: 2,
          maxLength: orderNotesMaxLength,
          decoration: InputDecoration(hintText: l10n.newOrderInstructionsHint),
        ),
        const SizedBox(height: IdSpace.s3),
        Text(
          l10n.newOrderCareNoteLabel,
          style: t.labelSm.copyWith(color: c.text),
        ),
        const SizedBox(height: IdSpace.s1),
        TextField(
          key: const ValueKey<String>('new-order-care-note-input'),
          controller: careNoteController,
          enabled: !submitting,
          maxLines: 2,
          maxLength: orderNotesMaxLength,
          decoration: InputDecoration(hintText: l10n.newOrderCareNoteHint),
        ),
      ],
    );
  }
}

class _PaymentMethodOption extends StatelessWidget {
  const _PaymentMethodOption({
    required this.tileKey,
    required this.title,
    required this.hint,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Key tileKey;
  final String title;
  final String hint;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.lg),
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          key: tileKey,
          borderRadius: BorderRadius.circular(IdRadius.lg),
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.all(IdSpace.s3),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: IdSize.iconMd,
                    color: selected ? c.primary : c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: t.title),
                        Text(hint, style: t.caption.copyWith(color: c.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.tone, required this.message});

  final StatusTone tone;
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, icon) = switch (tone) {
      StatusTone.success => (c.successSoft, c.success, Icons.check_circle),
      StatusTone.warning => (c.warningSoft, c.warning, Icons.warning_amber),
      StatusTone.danger => (c.dangerSoft, c.danger, Icons.error_outline),
      StatusTone.info => (c.primarySoft, c.onPrimarySoft, Icons.info_outline),
      StatusTone.accent => (c.surfaceSoft, c.accent, Icons.info_outline),
      StatusTone.neutral => (c.surfaceSoft, c.textMuted, Icons.hourglass_top),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(IdSpace.s3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: IdSize.iconMd, color: fg),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Text(
                message,
                style: context.text.caption.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
