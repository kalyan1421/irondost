import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme.dart';

/// Recoverable error state with an icon, title, optional detail copy, and a Retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    this.title,
    this.body,
    required this.onRetry,
    this.retryLabel,
    this.icon = Icons.error_outline,
  });

  final String? title;
  final String? body;
  final VoidCallback onRetry;
  final String? retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l10n = context.l10n;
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
                  color: c.dangerSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: c.danger),
              ),
            ),
            const SizedBox(height: IdSpace.s4),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                title ?? l10n.errorDefaultTitle,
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
            const SizedBox(height: IdSpace.s5),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: c.primarySoft,
                foregroundColor: c.onPrimarySoft,
              ),
              icon: const Icon(Icons.refresh, size: IdSize.iconMd),
              label: Text(retryLabel ?? l10n.commonRetry),
            ),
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
