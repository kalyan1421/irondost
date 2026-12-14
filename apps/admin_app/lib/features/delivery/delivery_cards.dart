import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'delivery_rules.dart';

/// Delivery code card: 4-digit code input, "Customer has no code" toggle + required reason, or Locked state.
class DeliveryCodeSectionCard extends StatelessWidget {
  const DeliveryCodeSectionCard({
    super.key,
    required this.isLocked,
    required this.noCode,
    required this.codeController,
    required this.noCodeReasonController,
    required this.enabled,
    required this.onToggleNoCode,
    required this.onInputChanged,
  });

  final bool isLocked;
  final bool noCode;
  final TextEditingController codeController;
  final TextEditingController noCodeReasonController;
  final bool enabled;
  final ValueChanged<bool> onToggleNoCode;
  final VoidCallback onInputChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final showNoCodeReason = isLocked || noCode;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(l10n.deliveryCodeSectionTitle, style: t.title),
                ),
              ),
              if (isLocked)
                StatusChip(
                  label: l10n.deliveryCodeLockedTitle,
                  tone: StatusTone.danger,
                  icon: Icons.lock_outline,
                ),
            ],
          ),
          if (isLocked) ...[
            const SizedBox(height: IdSpace.s3),
            Semantics(
              liveRegion: true,
              child: Container(
                key: const ValueKey<String>('delivery-code-locked-banner'),
                padding: const EdgeInsets.all(IdSpace.s3),
                decoration: BoxDecoration(
                  color: c.dangerSoft,
                  borderRadius: BorderRadius.circular(IdRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: IdSize.iconMd,
                      color: c.danger,
                    ),
                    const SizedBox(width: IdSpace.s2),
                    Expanded(
                      child: Text(
                        l10n.deliveryCodeLockedBody,
                        style: t.caption.copyWith(
                          color: c.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              l10n.deliveryCodeHelp,
              style: t.caption.copyWith(color: c.textMuted),
            ),
            if (!noCode) ...[
              const SizedBox(height: IdSpace.s3),
              Text(l10n.deliveryCodeLabel, style: t.labelSm),
              const SizedBox(height: IdSpace.s2),
              TextField(
                key: const ValueKey<String>('delivery-code-input'),
                controller: codeController,
                enabled: enabled,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                autocorrect: false,
                enableSuggestions: false,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                style: t.display.copyWith(
                  fontFamily: IdFont.mono,
                  letterSpacing: 10,
                ),
                onChanged: (_) => onInputChanged(),
                decoration: const InputDecoration(hintText: '0000'),
              ),
            ],
            const SizedBox(height: IdSpace.s2),
            Semantics(
              toggled: noCode,
              child: InkWell(
                key: const ValueKey<String>('delivery-no-code-toggle'),
                borderRadius: BorderRadius.circular(IdRadius.md),
                onTap: enabled ? () => onToggleNoCode(!noCode) : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: IdSpace.s1),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(l10n.deliveryNoCodeToggle, style: t.body),
                        ),
                        Switch(
                          value: noCode,
                          onChanged: enabled ? onToggleNoCode : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (showNoCodeReason) ...[
            const SizedBox(height: IdSpace.s3),
            Text(l10n.deliveryNoCodeReasonLabel, style: t.labelSm),
            const SizedBox(height: IdSpace.s2),
            TextField(
              key: const ValueKey<String>('delivery-no-code-reason-input'),
              controller: noCodeReasonController,
              enabled: enabled,
              maxLines: 2,
              maxLength: deliveryReasonMaxLength,
              textInputAction: TextInputAction.done,
              onChanged: (_) => onInputChanged(),
              decoration: InputDecoration(
                hintText: l10n.deliveryNoCodeReasonHint,
                helperText: l10n.deliveryReasonHelper,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Payment collection card when `amountDuePaise > 0`, or paid-in-full summary when nothing is owed.
class DeliveryPaymentSectionCard extends StatelessWidget {
  const DeliveryPaymentSectionCard({
    super.key,
    required this.amountDuePaise,
    required this.choice,
    required this.upiReferenceController,
    required this.upiReferenceError,
    required this.duesReasonController,
    required this.enabled,
    required this.onSelectChoice,
    required this.onInputChanged,
  });

  final num amountDuePaise;
  final DeliveryPaymentChoice? choice;
  final TextEditingController upiReferenceController;
  final String? upiReferenceError;
  final TextEditingController duesReasonController;
  final bool enabled;
  final ValueChanged<DeliveryPaymentChoice> onSelectChoice;
  final VoidCallback onInputChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (amountDuePaise <= 0) {
      return IdCard(
        padding: const EdgeInsets.all(IdSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.deliveryPaymentSectionTitle, style: t.title),
            ),
            const SizedBox(height: IdSpace.s2),
            Container(
              padding: const EdgeInsets.all(IdSpace.s3),
              decoration: BoxDecoration(
                color: c.successSoft,
                borderRadius: BorderRadius.circular(IdRadius.md),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: IdSize.iconMd,
                    color: c.success,
                  ),
                  const SizedBox(width: IdSpace.s2),
                  Expanded(
                    child: Text(
                      l10n.deliveryNothingDueBody,
                      style: t.body.copyWith(
                        color: c.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final formattedDue = formatRupees(amountDuePaise);

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.deliveryPaymentSectionTitle, style: t.title),
          ),
          const SizedBox(height: IdSpace.s3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(IdSpace.s4),
            decoration: BoxDecoration(
              color: c.offerSoft,
              borderRadius: BorderRadius.circular(IdRadius.lg),
            ),
            child: Column(
              children: [
                Text(
                  l10n.deliveryAmountDueLabel,
                  style: t.labelSm.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s1),
                Text(formattedDue, style: t.display),
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          _PaymentOptionTile(
            tileKey: const ValueKey<String>('delivery-pay-cash'),
            title: l10n.deliveryPayCashOption,
            subtitle: l10n.deliveryPayCashSubtitle(formattedDue),
            icon: Icons.payments_outlined,
            selected: choice == DeliveryPaymentChoice.cash,
            enabled: enabled,
            onTap: () => onSelectChoice(DeliveryPaymentChoice.cash),
          ),
          const SizedBox(height: IdSpace.s2),
          _PaymentOptionTile(
            tileKey: const ValueKey<String>('delivery-pay-upi'),
            title: l10n.deliveryPayUpiOption,
            subtitle: l10n.deliveryPayUpiSubtitle(formattedDue),
            icon: Icons.qr_code_2_outlined,
            selected: choice == DeliveryPaymentChoice.upi,
            enabled: enabled,
            onTap: () => onSelectChoice(DeliveryPaymentChoice.upi),
          ),
          const SizedBox(height: IdSpace.s2),
          _PaymentOptionTile(
            tileKey: const ValueKey<String>('delivery-pay-unpaid'),
            title: l10n.deliveryPayUnpaidOption,
            subtitle: l10n.deliveryPayUnpaidSubtitle(formattedDue),
            icon: Icons.account_balance_wallet_outlined,
            selected: choice == DeliveryPaymentChoice.unpaid,
            enabled: enabled,
            onTap: () => onSelectChoice(DeliveryPaymentChoice.unpaid),
          ),
          if (choice == DeliveryPaymentChoice.upi) ...[
            const SizedBox(height: IdSpace.s4),
            Text(l10n.deliveryUpiReferenceLabel, style: t.labelSm),
            const SizedBox(height: IdSpace.s2),
            TextField(
              key: const ValueKey<String>('delivery-upi-reference-input'),
              controller: upiReferenceController,
              enabled: enabled,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: upiReferenceMaxLength,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              style: t.body.copyWith(fontFamily: IdFont.mono),
              onChanged: (_) => onInputChanged(),
              decoration: InputDecoration(
                hintText: l10n.deliveryUpiReferenceHint,
                helperText: l10n.deliveryUpiReferenceHelper,
                errorText: upiReferenceError,
              ),
            ),
          ],
          if (choice == DeliveryPaymentChoice.unpaid) ...[
            const SizedBox(height: IdSpace.s4),
            Container(
              padding: const EdgeInsets.all(IdSpace.s3),
              decoration: BoxDecoration(
                color: c.warningSoft,
                borderRadius: BorderRadius.circular(IdRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.deliveryDuesWarningTitle(formattedDue),
                    style: t.label.copyWith(color: c.warning),
                  ),
                  const SizedBox(height: IdSpace.s1),
                  Text(
                    l10n.deliveryDuesWarningBody,
                    style: t.caption.copyWith(color: c.warning),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(l10n.deliveryDuesReasonLabel, style: t.labelSm),
            const SizedBox(height: IdSpace.s2),
            TextField(
              key: const ValueKey<String>('delivery-dues-reason-input'),
              controller: duesReasonController,
              enabled: enabled,
              maxLines: 2,
              maxLength: deliveryReasonMaxLength,
              textInputAction: TextInputAction.done,
              onChanged: (_) => onInputChanged(),
              decoration: InputDecoration(
                hintText: l10n.deliveryDuesReasonHint,
                helperText: l10n.deliveryReasonHelper,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  const _PaymentOptionTile({
    required this.tileKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Key tileKey;
  final String title;
  final String subtitle;
  final IconData icon;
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
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.md),
          side: BorderSide(
            color: selected ? c.primary : c.borderStrong,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          key: tileKey,
          borderRadius: BorderRadius.circular(IdRadius.md),
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.buttonHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IdSpace.s3,
                vertical: IdSpace.s3,
              ),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: IdSize.iconMd,
                    color: selected ? c.primary : c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s3),
                  Icon(
                    icon,
                    size: IdSize.iconMd,
                    color: selected ? c.onPrimarySoft : c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: t.title.copyWith(
                            color: selected ? c.onPrimarySoft : c.text,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: t.caption.copyWith(
                            color: selected ? c.onPrimarySoft : c.textMuted,
                          ),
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
