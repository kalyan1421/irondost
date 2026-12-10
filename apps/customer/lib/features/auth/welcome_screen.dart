import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/care_note.dart';
import '../../design/widgets/policy_links.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ground = context.colors.surface;
    return Scaffold(
      backgroundColor: ground,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ListView(
                      padding: const EdgeInsets.all(IdSpace.s5),
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: BrandLogo(height: 32),
                        ),
                        const SizedBox(height: IdSpace.s12),
                        Semantics(
                          header: true,
                          child: Text(
                            context.l10n.welcomeHeadline,
                            style: context.text.display,
                          ),
                        ),
                        const SizedBox(height: IdSpace.s4),
                        Text(
                          context.l10n.welcomeBody,
                          style: context.text.bodyLg.copyWith(
                            color: context.colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: IdSpace.s6),
                        const _WelcomeArt(),
                        const SizedBox(height: IdSpace.s4),
                        // Prices are open to everyone, no account needed (App Review guideline 5.1.1(v)).
                        IdButton.outline(
                          label: context.l10n.welcomeSeePrices,
                          expand: true,
                          onPressed: () => context.push(Routes.book),
                        ),
                        const SizedBox(height: IdSpace.s5),
                        CareNote(
                          icon: LucideIcons.clock,
                          title: context.l10n.welcomeCareTitle,
                          body: context.l10n.welcomeCareBody,
                        ),
                      ],
                    ),
                  ),
                  // Content scrolling under the buttons fades into the page instead of stopping on a hard line.
                  Positioned(
                    key: const ValueKey('welcome-fade'),
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: IdSpace.s6,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [ground.withValues(alpha: 0), ground],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // The terms line lives here only, next to the buttons it applies to.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s5,
                IdSpace.s3,
                IdSpace.s5,
                IdSpace.s4,
              ),
              child: Column(
                children: [
                  IdButton(
                    label: context.l10n.welcomeGetStarted,
                    expand: true,
                    onPressed: () => context.push(Routes.login),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  const PolicyLinks(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two services the home screen leads with, as the same bundled 3D artwork, so the first screen already looks like
/// the app. Decorative: the headline and the care note carry the meaning.
class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: IdSpace.s5, horizontal: IdSpace.s4),
        decoration: BoxDecoration(
          color: c.primarySoft,
          borderRadius: BorderRadius.circular(IdRadius.xl),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final asset in const ['assets/services/dry-cleaning-3d.png', 'assets/services/wash-and-fold-3d.png'])
              Flexible(child: Image.asset(asset, height: 104, fit: BoxFit.contain, cacheHeight: 312)),
          ],
        ),
      ),
    );
  }
}
