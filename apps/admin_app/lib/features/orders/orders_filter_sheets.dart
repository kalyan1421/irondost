import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import 'orders_filter.dart';

/// Opens a bottom sheet to choose `Late orders` (`All timings`, `Pickup overdue`, `Return overdue`).
Future<Overdue? Function()?> showOrdersOverdueSheet(
  BuildContext context, {
  required Overdue? current,
}) {
  final l10n = context.l10n;
  return showModalBottomSheet<Overdue? Function()>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      final options = <(String key, String label, Overdue? value)>[
        ('none', l10n.ordersFilterLateAll, null),
        ('pickup', l10n.ordersFilterPickupOverdue, Overdue.pickup),
        ('delivery', l10n.ordersFilterReturnOverdue, Overdue.delivery),
      ];
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            0,
            IdSpace.s4,
            IdSpace.s5,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
                child: Text(
                  l10n.ordersFilterLateOrders,
                  style: sheetContext.text.titleLg,
                ),
              ),
              for (final (slug, label, value) in options)
                _SheetOptionTile(
                  tileKey: ValueKey<String>('orders-overdue-option-$slug'),
                  label: label,
                  selected: current == value,
                  onTap: () => Navigator.of(sheetContext).pop(() => value),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Opens a bottom sheet to filter by a single [OrderStatus] (or clear back to tab statuses).
Future<OrderStatus? Function()?> showOrdersSingleStatusSheet(
  BuildContext context, {
  required OrderStatus? current,
}) {
  final l10n = context.l10n;
  return showModalBottomSheet<OrderStatus? Function()>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            0,
            IdSpace.s4,
            IdSpace.s5,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
                child: Text(
                  l10n.ordersFilterStatus,
                  style: sheetContext.text.titleLg,
                ),
              ),
              _SheetOptionTile(
                tileKey: const ValueKey<String>('orders-status-option-any'),
                label: l10n.ordersFilterAllStatuses,
                selected: current == null,
                onTap: () => Navigator.of(sheetContext).pop(() => null),
              ),
              for (final status in allOrderStatuses)
                _SheetOptionTile(
                  tileKey: ValueKey<String>(
                    'orders-status-option-${status.toJson()}',
                  ),
                  label: orderStatusPresentation(status, l10n).$1,
                  selected: current == status,
                  onTap: () => Navigator.of(sheetContext).pop(() => status),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Opens a bottom sheet to choose date filter type (`Pickup`, `Delivery`, `Order placed`) and `From` / `To` dates.
Future<({OrdersDateType type, String from, String to})?> showOrdersDateSheet(
  BuildContext context, {
  required OrdersDateType initialType,
  required String initialFrom,
  required String initialTo,
  required String todayIso,
}) {
  return showModalBottomSheet<({OrdersDateType type, String from, String to})>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _OrdersDateFilterSheet(
      initialType: initialType,
      initialFrom: initialFrom,
      initialTo: initialTo,
      todayIso: todayIso,
    ),
  );
}

class _OrdersDateFilterSheet extends StatefulWidget {
  const _OrdersDateFilterSheet({
    required this.initialType,
    required this.initialFrom,
    required this.initialTo,
    required this.todayIso,
  });

  final OrdersDateType initialType;
  final String initialFrom;
  final String initialTo;
  final String todayIso;

  @override
  State<_OrdersDateFilterSheet> createState() => _OrdersDateFilterSheetState();
}

class _OrdersDateFilterSheetState extends State<_OrdersDateFilterSheet> {
  late OrdersDateType _type = widget.initialType;
  late String _from = widget.initialFrom;
  late String _to = widget.initialTo;

  static String _formatIso(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  DateTime _parseOrToday(String iso) {
    return DateTime.tryParse(iso) ??
        DateTime.tryParse(widget.todayIso) ??
        DateTime(2026, 12, 10);
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = _parseOrToday(isFrom ? _from : _to);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked == null || !mounted) return;
    final iso = _formatIso(picked);
    setState(() {
      if (isFrom) {
        _from = iso;
        if (_to.isNotEmpty && _to.compareTo(_from) < 0) {
          _to = _from;
        }
      } else {
        _to = iso;
        if (_from.isNotEmpty && _from.compareTo(_to) > 0) {
          _from = _to;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s5 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
              child: Text(l10n.ordersFilterDates, style: t.titleLg),
            ),
            const SizedBox(height: IdSpace.s2),
            Text(
              l10n.ordersDateTypeLabel,
              style: t.labelSm.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s2),
            Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              children: [
                for (final dt in OrdersDateType.values)
                  ChoiceChip(
                    key: ValueKey<String>('orders-date-type-${dt.key}'),
                    label: Text(dt.label(l10n)),
                    selected: _type == dt,
                    onSelected: (_) => setState(() => _type = dt),
                  ),
              ],
            ),
            const SizedBox(height: IdSpace.s4),
            OutlinedButton.icon(
              key: const ValueKey<String>('orders-date-from-button'),
              onPressed: () => unawaited(_pickDate(isFrom: true)),
              icon: const Icon(Icons.event_outlined, size: IdSize.iconMd),
              label: Text(
                '${l10n.ordersDateFromLabel}: ${_from.isEmpty ? l10n.ordersDateNotSet : formatCalendarDate(_from)}',
              ),
            ),
            const SizedBox(height: IdSpace.s2),
            OutlinedButton.icon(
              key: const ValueKey<String>('orders-date-to-button'),
              onPressed: () => unawaited(_pickDate(isFrom: false)),
              icon: const Icon(Icons.event_outlined, size: IdSize.iconMd),
              label: Text(
                '${l10n.ordersDateToLabel}: ${_to.isEmpty ? l10n.ordersDateNotSet : formatCalendarDate(_to)}',
              ),
            ),
            const SizedBox(height: IdSpace.s4),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    key: const ValueKey<String>('orders-date-clear-button'),
                    onPressed: () => Navigator.of(context).pop((
                      type: _type,
                      from: '',
                      to: '',
                    )),
                    child: Text(l10n.ordersDateClearButton),
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('orders-date-apply-button'),
                    onPressed: () => Navigator.of(context).pop((
                      type: _type,
                      from: _from,
                      to: _to,
                    )),
                    child: Text(l10n.ordersDateApplyButton),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  const _SheetOptionTile({
    required this.tileKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key tileKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        key: tileKey,
        borderRadius: BorderRadius.circular(IdRadius.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s3,
              vertical: IdSpace.s3,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: t.bodyLg.copyWith(
                      color: selected ? c.primary : c.text,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check, size: IdSize.iconMd, color: c.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
