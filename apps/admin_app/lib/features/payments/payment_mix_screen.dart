import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'payments_models.dart';
import 'payments_providers.dart';

/// Payment mix screen (`/more/payments/mix`): how money arrived over an IST date range.
class PaymentMixScreen extends ConsumerStatefulWidget {
  const PaymentMixScreen({super.key});

  @override
  ConsumerState<PaymentMixScreen> createState() => _PaymentMixScreenState();
}

class _PaymentMixScreenState extends ConsumerState<PaymentMixScreen> {
  PaymentDateRange? _range;
  String? _rangeError;

  static const List<int> _presetDays = <int>[7, 30, 90, 180];

  PaymentDateRange _effectiveRange(String todayIso) {
    return _range ?? presetDateRange(todayIso, 30);
  }

  static DateTime _parseIso(String iso) {
    return DateTime.tryParse('${iso}T12:00:00Z') ??
        DateTime.utc(2026, 12, 10, 12);
  }

  static String _toIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void _selectPreset(String todayIso, int days) {
    setState(() {
      _range = presetDateRange(todayIso, days);
      _rangeError = null;
    });
  }

  Future<void> _pickCustomDate({
    required bool isFrom,
    required PaymentDateRange current,
    required String todayIso,
  }) async {
    final initial = _parseIso(isFrom ? current.from : current.to);
    final last = _parseIso(todayIso);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(last) ? last : initial,
      firstDate: DateTime.utc(2024, 1, 1),
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    final iso = _toIso(picked);
    final nextFrom = isFrom ? iso : current.from;
    final nextTo = isFrom ? current.to : iso;
    final error = validateMixDateRange(nextFrom, nextTo, context.l10n);
    setState(() {
      if (error == null) {
        _range = PaymentDateRange(from: nextFrom, to: nextTo);
        _rangeError = null;
      } else {
        _rangeError = error;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final todayIso = istToday(ref.watch(istClockProvider)());
    final activeRange = _effectiveRange(todayIso);
    final asyncMix = ref.watch(paymentMixProvider(activeRange));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.paymentMixTitle),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(paymentMixProvider(activeRange).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s6,
          ),
          children: [
            Text(
              l10n.paymentMixSubtitle,
              style: t.caption.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s3),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, days) in _presetDays.indexed) ...[
                    if (i > 0) const SizedBox(width: IdSpace.s2),
                    _PresetPill(
                      pillKey: ValueKey<String>('mix-preset-$days'),
                      label: l10n.paymentsPresetLastDays('$days'),
                      selected: activeRange == presetDateRange(todayIso, days),
                      onTap: () => _selectPreset(todayIso, days),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('mix-date-from'),
                    onPressed: () => unawaited(
                      _pickCustomDate(
                        isFrom: true,
                        current: activeRange,
                        todayIso: todayIso,
                      ),
                    ),
                    icon: const Icon(
                      Icons.calendar_today_outlined,
                      size: IdSize.iconSm,
                    ),
                    label: Text(formatCalendarDate(activeRange.from)),
                  ),
                ),
                const SizedBox(width: IdSpace.s2),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('mix-date-to'),
                    onPressed: () => unawaited(
                      _pickCustomDate(
                        isFrom: false,
                        current: activeRange,
                        todayIso: todayIso,
                      ),
                    ),
                    icon: const Icon(Icons.event_outlined, size: IdSize.iconSm),
                    label: Text(formatCalendarDate(activeRange.to)),
                  ),
                ),
              ],
            ),
            if (_rangeError != null) ...[
              const SizedBox(height: IdSpace.s2),
              Text(
                _rangeError!,
                style: t.caption.copyWith(
                  color: c.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: IdSpace.s4),
            switch (asyncMix) {
              AsyncData<PaymentMixDto>(:final value) => _MixReportBody(
                mix: value,
              ),
              AsyncError<PaymentMixDto>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => ref.invalidate(paymentMixProvider(activeRange)),
              ),
              _ => const Padding(
                padding: EdgeInsets.symmetric(vertical: IdSpace.s8),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.pillKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key pillKey;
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
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.primary : c.borderStrong),
        ),
        child: InkWell(
          key: pillKey,
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
              child: Center(
                child: Text(
                  label,
                  style: t.labelSm.copyWith(
                    color: selected ? c.onPrimarySoft : c.text,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MixReportBody extends StatelessWidget {
  const _MixReportBody({required this.mix});

  final PaymentMixDto mix;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    var maxAmount = 1;
    var receivedPaise = 0;
    var receivedCount = 0;
    for (final b in mix.buckets) {
      final paise = b.amountPaise.toInt();
      if (paise > maxAmount) maxAmount = paise;
      if (b.bucket != PaymentMixBucket.waived) {
        receivedPaise += paise;
        receivedCount += b.count.toInt();
      }
    }

    final paymentsText = receivedCount == 1
        ? l10n.paymentsCountPaymentSingular('$receivedCount')
        : l10n.paymentsCountPaymentPlural('$receivedCount');

    final avgDays = mix.avgDaysToCollect;

    Color barColor(PaymentMixBucket bucket) {
      return switch (bucket) {
        PaymentMixBucket.onlineBeforeArrival => c.primary,
        PaymentMixBucket.upiAtDoor => c.accent,
        PaymentMixBucket.upiShop => c.ocean,
        PaymentMixBucket.cash => c.success,
        PaymentMixBucket.waived || PaymentMixBucket.$unknown => c.textMuted,
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.paymentMixRangeSummary(
            formatCalendarDate(mix.from),
            formatCalendarDate(mix.to),
          ),
          style: t.caption.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: IdSpace.s3),
        IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.paymentMixMoneyReceived,
                style: t.labelSm.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s1),
              Text(formatRupees(receivedPaise), style: t.headline),
              const SizedBox(height: IdSpace.s1),
              Text(
                l10n.paymentMixPaymentsCountSub(paymentsText),
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: IdSpace.s3),
        IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.paymentMixAvgDaysLabel,
                style: t.labelSm.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s1),
              Text(
                avgDays == null ? '–' : avgDays.toStringAsFixed(1),
                style: t.headline,
              ),
              const SizedBox(height: IdSpace.s1),
              Text(
                avgDays == null
                    ? l10n.paymentMixAvgDaysNoneSub
                    : l10n.paymentMixAvgDaysSub,
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: IdSpace.s3),
        IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.paymentMixHowPaidTitle, style: t.title),
              const SizedBox(height: IdSpace.s1),
              Text(
                l10n.paymentMixHowPaidSubtitle,
                style: t.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s4),
              for (final (i, b) in mix.buckets.indexed) ...[
                if (i > 0) const SizedBox(height: IdSpace.s4),
                Builder(
                  builder: (context) {
                    final meta = paymentMixBucketMeta(b.bucket, l10n);
                    final countInt = b.count.toInt();
                    final ordersText = countInt == 1
                        ? l10n.paymentMixOrdersCountSingular('$countInt')
                        : l10n.paymentMixOrdersCountPlural('$countInt');
                    final fraction = (b.amountPaise.toDouble() / maxAmount)
                        .clamp(0.0, 1.0);
                    return Column(
                      key: ValueKey<String>('mix-bucket-${b.bucket.json}'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(child: Text(meta.label, style: t.title)),
                            const SizedBox(width: IdSpace.s2),
                            Text(
                              formatRupees(b.amountPaise),
                              style: t.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: IdSpace.s2),
                            Text(
                              ordersText,
                              style: t.caption.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: IdSpace.s2),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(IdRadius.full),
                          child: Container(
                            height: 8,
                            color: c.surfaceSoft,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: fraction,
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: barColor(b.bucket),
                                  borderRadius: BorderRadius.circular(
                                    IdRadius.full,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: IdSpace.s1),
                        Text(
                          meta.hint,
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
