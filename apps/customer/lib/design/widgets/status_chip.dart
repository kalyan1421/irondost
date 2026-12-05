import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'id_pill.dart';
import '../../core/order_missed.dart';
import '../../core/order_status.dart';
import '../../data/api/exports.dart';
import '../theme.dart';

/// An order's status in the customer's words, coloured by tone. Never pass free text.
class StatusChip extends StatelessWidget {
  StatusChip(OrderStatus status, {super.key})
      : label = status.customerLabel,
        tone = status.tone;

  /// The whole order's state: a pickup whose window has passed reads "Missed pickup", in the warning tone.
  StatusChip.order(OrderDto order, {super.key, DateTime? now})
      : label = orderStatusLabel(order, now: now),
        tone = orderStatusTone(order, now: now);

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, icon) = switch (tone) {
      StatusTone.info => (c.primarySoft, c.onPrimarySoft, null),
      StatusTone.accent => (c.surfaceSoft, c.accent, LucideIcons.truck),
      StatusTone.success => (c.successSoft, c.success, LucideIcons.check),
      StatusTone.warning => (c.warningSoft, c.warning, LucideIcons.circleAlert),
      StatusTone.neutral => (c.surfaceSoft, c.textMuted, null),
    };
    return IdPill(label: label, background: bg, foreground: fg, icon: icon);
  }
}
