import 'package:flutter/material.dart';

import '../theme.dart';

/// Centered empty state that scrolls cleanly on narrow or large-text screens.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: c.surfaceSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: c.textMuted),
              ),
            ),
            const SizedBox(height: IdSpace.s4),
            Semantics(
              header: true,
              child: Text(
                title,
                style: t.titleLg,
                textAlign: TextAlign.center,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: IdSpace.s2),
              Text(
                body!,
                style: t.body.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: IdSpace.s5),
              action!,
            ],
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.maxHeight.isFinite) {
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s5,
              vertical: IdSpace.s6,
            ),
            child: content,
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: IdSpace.s5,
            vertical: IdSpace.s6,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight > IdSpace.s12
                  ? constraints.maxHeight - IdSpace.s12
                  : 0,
            ),
            child: content,
          ),
        );
      },
    );
  }
}
