import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/l10n.dart';
import '../theme.dart';

/// "Express": marks a next-day order on its card and its detail screen.
class ExpressBadge extends StatelessWidget {
  const ExpressBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: context.l10n.orderExpressBadgeSemantics,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: c.warningSoft,
          borderRadius: BorderRadius.circular(IdRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.zap, size: IdSize.iconSm, color: c.warning),
            const SizedBox(width: IdSpace.s1),
            Flexible(
              child: Text(
                context.l10n.orderExpressBadge,
                style: context.text.labelSm.copyWith(color: c.warning),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
