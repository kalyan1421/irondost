import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/l10n.dart';
import '../theme.dart';
import 'id_pill.dart';

/// "Express": marks a next-day order on its card and its detail screen.
class ExpressBadge extends StatelessWidget {
  const ExpressBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: context.l10n.orderExpressBadgeSemantics,
      excludeSemantics: true,
      child: IdPill(
        label: context.l10n.orderExpressBadge,
        background: c.warningSoft,
        foreground: c.warning,
        icon: LucideIcons.zap,
      ),
    );
  }
}
