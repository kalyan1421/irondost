import 'package:flutter/material.dart';

import '../theme.dart';

/// Heading above a grouped card or list section, with optional trailing widget.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(
      IdSpace.s1,
      IdSpace.s4,
      IdSpace.s1,
      IdSpace.s2,
    ),
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: t.labelSm.copyWith(color: c.textMuted),
      ),
    );
    return Padding(
      padding: padding,
      child: trailing == null
          ? heading
          : Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: IdSpace.s2),
                trailing!,
              ],
            ),
    );
  }
}
