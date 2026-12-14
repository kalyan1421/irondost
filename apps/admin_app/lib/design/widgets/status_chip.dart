import 'package:flutter/material.dart';

import '../theme.dart';

/// Semantic tones for status chips across orders, payments, issues, and operational items.
enum StatusTone { info, accent, success, warning, danger, neutral }

/// Compact status pill coloured by [StatusTone]; grows with text scale and wraps rather than overflowing.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, defaultIcon) = switch (tone) {
      StatusTone.info => (c.primarySoft, c.onPrimarySoft, null),
      StatusTone.accent => (
        c.surfaceSoft,
        c.accent,
        Icons.local_shipping_outlined,
      ),
      StatusTone.success => (c.successSoft, c.success, Icons.check),
      StatusTone.warning => (
        c.warningSoft,
        c.warning,
        Icons.warning_amber_rounded,
      ),
      StatusTone.danger => (c.dangerSoft, c.danger, Icons.error_outline),
      StatusTone.neutral => (c.surfaceSoft, c.textMuted, null),
    };
    final effectiveIcon = icon ?? defaultIcon;
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s3,
        vertical: IdSpace.s1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IdRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (effectiveIcon != null) ...[
            Icon(effectiveIcon, size: IdSize.iconSm, color: fg),
            const SizedBox(width: IdSpace.s1),
          ],
          Flexible(
            child: Text(
              label,
              style: context.text.labelSm.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
