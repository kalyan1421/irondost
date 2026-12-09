import 'package:flutter/material.dart';

import '../theme.dart';

/// Card surface decoration: soft shadow in light mode and a hairline border in dark mode.
BoxDecoration idCardDecoration(BuildContext context, {Color? color}) {
  final c = context.colors;
  return BoxDecoration(
    color: color ?? c.surface,
    borderRadius: BorderRadius.circular(IdRadius.card),
    border: context.isDark ? Border.all(color: c.border) : null,
    boxShadow: context.shadows.soft,
  );
}

/// Content card surface from the IronDost design system.
class IdCard extends StatelessWidget {
  const IdCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: IdSpace.s4),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(IdRadius.card);
    return DecoratedBox(
      decoration: idCardDecoration(context),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: _inset(padding), child: child),
        ),
      ),
    );
  }
}

EdgeInsetsGeometry _inset(EdgeInsetsGeometry padding) {
  if (padding == EdgeInsets.zero) return padding;
  final p = padding.resolve(TextDirection.ltr);
  return p.left == 0 && p.right == 0
      ? p.copyWith(left: IdSpace.s4, right: IdSpace.s4)
      : padding;
}

/// Grouped list of [IdListRow]s separated by dividers inside a card.
class IdListGroup extends StatelessWidget {
  const IdListGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IdCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(IdRadius.card),
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const Divider(),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Settings/navigation row: leading icon tile, label, optional trailing value/widget, and chevron when tappable.
class IdListRow extends StatelessWidget {
  const IdListRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final fg = destructive ? c.danger : c.text;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s4,
              vertical: IdSpace.s3,
            ),
            child: Builder(
              builder: (context) {
                final labelText = Text(
                  label,
                  style: t.bodyLg.copyWith(
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
                );
                final valueText = value == null
                    ? null
                    : Text(
                        value!,
                        style: t.body.copyWith(color: c.textMuted),
                        textAlign: TextAlign.end,
                      );
                final stacked =
                    valueText != null &&
                    MediaQuery.textScalerOf(context).scale(1) > 1.3;
                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: destructive ? c.dangerSoft : c.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        size: IdSize.iconMd - 2,
                        color: destructive ? c.danger : c.primary,
                      ),
                    ),
                    const SizedBox(width: IdSpace.s3),
                    Expanded(
                      child: stacked
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [labelText, valueText],
                            )
                          : labelText,
                    ),
                    if (valueText != null && !stacked) ...[
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                        ),
                        child: valueText,
                      ),
                      const SizedBox(width: IdSpace.s2),
                    ],
                    if (trailing != null) ...[
                      const SizedBox(width: IdSpace.s2),
                      trailing!,
                    ],
                    if (onTap != null && showChevron && !destructive)
                      Icon(
                        Icons.chevron_right,
                        size: IdSize.iconMd,
                        color: c.textMuted,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
