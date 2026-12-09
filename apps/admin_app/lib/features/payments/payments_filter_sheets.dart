import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../data/api/export.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'payments_models.dart';

/// Picker sheet for ledger Type (`LedgerKind?`). Returns a thunk so `null` ("All types") is distinguishable from dismissal.
Future<LedgerKind? Function()?> showPaymentsKindSheet(
  BuildContext context, {
  required LedgerKind? current,
}) {
  final l10n = context.l10n;
  final options = <({String keyName, LedgerKind? value, String label})>[
    (
      keyName: 'payments-kind-option-ALL',
      value: null,
      label: l10n.paymentsFilterAllTypes,
    ),
    (
      keyName: 'payments-kind-option-PAYMENT',
      value: LedgerKind.payment,
      label: l10n.paymentsKindPayments,
    ),
    (
      keyName: 'payments-kind-option-REFUND',
      value: LedgerKind.refund,
      label: l10n.paymentsKindRefunds,
    ),
  ];

  return showModalBottomSheet<LedgerKind? Function()>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.paymentsFilterType, style: sheetContext.text.titleLg),
            const SizedBox(height: IdSpace.s3),
            IdListGroup(
              children: [
                for (final option in options)
                  _OptionRow(
                    rowKey: ValueKey<String>(option.keyName),
                    label: option.label,
                    selected: current == option.value,
                    onTap: () =>
                        Navigator.of(sheetContext).pop(() => option.value),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Picker sheet for ledger Status (`LedgerStatusFilter?`).
Future<LedgerStatusFilter? Function()?> showPaymentsStatusSheet(
  BuildContext context, {
  required LedgerStatusFilter? current,
}) {
  final l10n = context.l10n;
  const statuses = <LedgerStatusFilter>[
    LedgerStatusFilter.problem,
    LedgerStatusFilter.pending,
    LedgerStatusFilter.failed,
    LedgerStatusFilter.captured,
    LedgerStatusFilter.processed,
    LedgerStatusFilter.created,
  ];

  return showModalBottomSheet<LedgerStatusFilter? Function()>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.paymentsFilterStatus, style: sheetContext.text.titleLg),
            const SizedBox(height: IdSpace.s3),
            IdListGroup(
              children: [
                _OptionRow(
                  rowKey: const ValueKey<String>('payments-status-option-ALL'),
                  label: l10n.paymentsFilterAllStatuses,
                  selected: current == null,
                  onTap: () => Navigator.of(sheetContext).pop(() => null),
                ),
                for (final status in statuses)
                  _OptionRow(
                    rowKey: ValueKey<String>(
                      'payments-status-option-${status.toJson()}',
                    ),
                    label: ledgerStatusFilterLabel(status, l10n),
                    selected: current == status,
                    onTap: () => Navigator.of(sheetContext).pop(() => status),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Picker sheet for ledger Method (`LedgerMethod?`).
Future<LedgerMethod? Function()?> showPaymentsMethodSheet(
  BuildContext context, {
  required LedgerMethod? current,
}) {
  final l10n = context.l10n;
  const methods = <LedgerMethod>[
    LedgerMethod.razorpay,
    LedgerMethod.cash,
    LedgerMethod.upiShop,
    LedgerMethod.bankTransfer,
  ];

  return showModalBottomSheet<LedgerMethod? Function()>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.paymentsFilterMethod, style: sheetContext.text.titleLg),
            const SizedBox(height: IdSpace.s3),
            IdListGroup(
              children: [
                _OptionRow(
                  rowKey: const ValueKey<String>('payments-method-option-ALL'),
                  label: l10n.paymentsFilterAllMethods,
                  selected: current == null,
                  onTap: () => Navigator.of(sheetContext).pop(() => null),
                ),
                for (final method in methods)
                  _OptionRow(
                    rowKey: ValueKey<String>(
                      'payments-method-option-${method.toJson()}',
                    ),
                    label: ledgerMethodLabel(method, l10n),
                    selected: current == method,
                    onTap: () => Navigator.of(sheetContext).pop(() => method),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Date range picker sheet for the Payments ledger (`from` and `to` IST `YYYY-MM-DD`).
Future<({String from, String to})?> showPaymentsDateSheet(
  BuildContext context, {
  required String initialFrom,
  required String initialTo,
  required String todayIso,
}) {
  return showModalBottomSheet<({String from, String to})>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PaymentsDateSheet(
      initialFrom: initialFrom,
      initialTo: initialTo,
      todayIso: todayIso,
    ),
  );
}

class _PaymentsDateSheet extends StatefulWidget {
  const _PaymentsDateSheet({
    required this.initialFrom,
    required this.initialTo,
    required this.todayIso,
  });

  final String initialFrom;
  final String initialTo;
  final String todayIso;

  @override
  State<_PaymentsDateSheet> createState() => _PaymentsDateSheetState();
}

class _PaymentsDateSheetState extends State<_PaymentsDateSheet> {
  late String _from;
  late String _to;

  @override
  void initState() {
    super.initState();
    _from = widget.initialFrom;
    _to = widget.initialTo;
  }

  static DateTime _parseIso(String iso, String fallbackIso) {
    return DateTime.tryParse('${iso}T12:00:00Z') ??
        DateTime.tryParse('${fallbackIso}T12:00:00Z') ??
        DateTime.utc(2026, 12, 10, 12);
  }

  static String _toIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final current = isFrom ? _from : _to;
    final initial = _parseIso(
      current.isNotEmpty ? current : widget.todayIso,
      widget.todayIso,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.utc(2024, 1, 1),
      lastDate: DateTime.utc(2030, 12, 31),
    );
    if (picked == null || !mounted) return;
    final iso = _toIso(picked);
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

  void _applyPreset(int days) {
    final preset = presetDateRange(widget.todayIso, days);
    setState(() {
      _from = preset.from;
      _to = preset.to;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.text;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.paymentsFilterDates, style: t.titleLg),
            const SizedBox(height: IdSpace.s3),
            Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              children: [
                for (final days in const <int>[7, 30, 90])
                  OutlinedButton(
                    key: ValueKey<String>('payments-dates-preset-$days'),
                    onPressed: () => _applyPreset(days),
                    child: Text(l10n.paymentsPresetLastDays('$days')),
                  ),
              ],
            ),
            const SizedBox(height: IdSpace.s3),
            IdListGroup(
              children: [
                IdListRow(
                  key: const ValueKey<String>('payments-dates-from'),
                  icon: Icons.calendar_today_outlined,
                  label: l10n.ordersDateFromLabel,
                  value: _from.isEmpty
                      ? l10n.ordersDateNotSet
                      : formatCalendarDate(_from),
                  onTap: () => unawaited(_pickDate(isFrom: true)),
                ),
                IdListRow(
                  key: const ValueKey<String>('payments-dates-to'),
                  icon: Icons.event_outlined,
                  label: l10n.ordersDateToLabel,
                  value: _to.isEmpty
                      ? l10n.ordersDateNotSet
                      : formatCalendarDate(_to),
                  onTap: () => unawaited(_pickDate(isFrom: false)),
                ),
              ],
            ),
            const SizedBox(height: IdSpace.s4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey<String>('payments-dates-clear'),
                    onPressed: () =>
                        Navigator.of(context).pop((from: '', to: '')),
                    child: Text(l10n.ordersDateClearButton),
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('payments-dates-apply'),
                    onPressed: () =>
                        Navigator.of(context).pop((from: _from, to: _to)),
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

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.rowKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key rowKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IdListRow(
      key: rowKey,
      icon: selected ? Icons.radio_button_checked : Icons.radio_button_off,
      label: label,
      showChevron: false,
      trailing: selected
          ? Icon(Icons.check, size: IdSize.iconMd, color: c.primary)
          : null,
      onTap: onTap,
    );
  }
}
