import 'package:flutter/material.dart';

import '../theme.dart';

/// A small rounded label that is only as wide as its words: order status, payment, refund, Express.
///
/// At least 28 dp tall; it grows with the text size and wraps rather than overflowing when space is short.
class IdPill extends StatelessWidget {
  const IdPill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3, vertical: IdSpace.s1),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(IdRadius.full)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: IdSize.iconSm, color: foreground), const SizedBox(width: IdSpace.s1)],
            Flexible(child: Text(label, style: context.text.labelSm.copyWith(color: foreground))),
          ],
        ),
      );
}
