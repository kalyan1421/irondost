import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../theme.dart';
import '../../l10n/l10n.dart';

/// Independently actionable, keyboard-focusable legal links for signed-out screens.
class PolicyLinks extends StatelessWidget {
  const PolicyLinks({super.key});
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        context.l10n.policyLinksAgree,
        style: context.text.caption.copyWith(color: context.colors.textMuted),
        textAlign: TextAlign.center,
      ),
      Wrap(
        alignment: WrapAlignment.center,
        // The links carry no side padding of their own, so the gap between them is set here.
        spacing: IdSpace.s5,
        children: [
          TextButton(
            onPressed: () => context.push(Routes.legal('terms')),
            child: Text(context.l10n.policyLinksTerms),
          ),
          TextButton(
            onPressed: () => context.push(Routes.legal('privacy')),
            child: Text(context.l10n.policyLinksPrivacy),
          ),
        ],
      ),
    ],
  );
}
