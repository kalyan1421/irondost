import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/care_note.dart';
import '../../design/widgets/policy_links.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

/// The first screen rises in, top to bottom, once, so the eye follows the order it reads in: who we are, what we do,
/// how it works, then the buttons. Reduce motion shows it all at once.
class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  static const _parts = 8;
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final List<Animation<double>> _rise = [
    for (var i = 0; i < _parts; i++)
      CurvedAnimation(
        parent: _enter,
        curve: Interval(i * 0.05, i * 0.05 + 0.4, curve: Curves.easeOutQuart),
      ),
  ];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
    } else {
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  Widget _part(int i, Widget child) {
    final a = _rise[i];
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ground = context.plainPage;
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
                        _part(0, const Align(alignment: Alignment.centerLeft, child: BrandLogo(height: 32))),
                        const SizedBox(height: IdSpace.s12),
                        _part(
                          1,
                          Semantics(
                            header: true,
                            child: Text(context.l10n.welcomeHeadline, style: context.text.display),
                          ),
                        ),
                        const SizedBox(height: IdSpace.s4),
                        _part(
                          2,
                          Text(
                            context.l10n.welcomeBody,
                            style: context.text.bodyLg.copyWith(color: context.colors.textMuted),
                          ),
                        ),
                        const SizedBox(height: IdSpace.s6),
                        _part(3, _WelcomeArt(enter: _enter)),
                        const SizedBox(height: IdSpace.s5),
                        _part(4, _WelcomeSteps(enter: _enter)),
                        const SizedBox(height: IdSpace.s5),
                        // Prices are open to everyone, no account needed (App Review guideline 5.1.1(v)).
                        _part(
                          5,
                          IdButton.outline(
                            label: context.l10n.welcomeSeePrices,
                            expand: true,
                            onPressed: () {
                              IdHaptics.select();
                              context.push(Routes.book);
                            },
                          ),
                        ),
                        const SizedBox(height: IdSpace.s5),
                        _part(
                          6,
                          CareNote(
                            icon: LucideIcons.clock,
                            title: context.l10n.welcomeCareTitle,
                            body: context.l10n.welcomeCareBody,
                          ),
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
              padding: const EdgeInsets.fromLTRB(IdSpace.s5, IdSpace.s3, IdSpace.s5, IdSpace.s4),
              child: _part(
                7,
                Column(
                  children: [
                    IdButton(
                      label: context.l10n.welcomeGetStarted,
                      expand: true,
                      onPressed: () {
                        IdHaptics.tap();
                        context.push(Routes.login);
                      },
                    ),
                    const SizedBox(height: IdSpace.s3),
                    const PolicyLinks(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two services the home screen leads with, as the same bundled 3D artwork, so the first screen already looks like
/// the app. Each garment settles in on its own beat, the suit first, then the folded stack. Decorative: the headline
/// and the steps carry the meaning.
class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt({required this.enter});

  final Animation<double> enter;

  static const _assets = ['assets/services/dry-cleaning-3d.png', 'assets/services/wash-and-fold-3d.png'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: IdSpace.s5, horizontal: IdSpace.s4),
        decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(IdRadius.xl)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final (i, asset) in _assets.indexed)
              Flexible(
                child: _Settle(
                  animation: CurvedAnimation(
                    parent: enter,
                    curve: Interval(0.22 + i * 0.1, 0.62 + i * 0.1, curve: Curves.easeOutQuart),
                  ),
                  child: Image.asset(asset, height: 104, fit: BoxFit.contain, cacheHeight: 312),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rises a few points and grows from 90% to full size while fading in. No bounce: it lands and stays.
class _Settle extends StatelessWidget {
  const _Settle({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween(begin: const Offset(0, 0.18), end: Offset.zero).animate(animation),
      child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(animation), child: child),
    ),
  );
}

/// How it works in three glances, before anyone signs in: the same three step titles as the How it works page, so the
/// promise here and the detail there say the same thing. A line fills from pickup to delivery and each step lights up
/// as it is reached, so the order is shown, not just listed. Read as one line by screen readers.
class _WelcomeSteps extends StatelessWidget {
  const _WelcomeSteps({required this.enter});

  final Animation<double> enter;

  static const double _dot = 48;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final steps = [
      (LucideIcons.house, l.howItWorksPickupTitle),
      (LucideIcons.sparkles, l.howItWorksWorkTitle),
      (LucideIcons.packageCheck, l.howItWorksBackTitle),
    ];
    final progress = CurvedAnimation(
      parent: enter,
      curve: const Interval(0.4, 0.95, curve: Curves.easeOutCubic),
    );
    return MergeSemantics(
      key: const ValueKey('welcome-steps'),
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          final p = progress.value;
          return Stack(
            children: [
              // The track runs between the first and last dot centres: each step takes a third of the width.
              Positioned(
                top: _dot / 2 - 1,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  child: FractionallySizedBox(
                    widthFactor: 2 / 3,
                    child: Stack(
                      children: [
                        Container(height: 2, color: c.border),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: p,
                          child: Container(height: 2, color: c.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, (icon, title)) in steps.indexed)
                    Expanded(
                      child: Column(
                        children: [
                          ExcludeSemantics(
                            child: _StepDot(
                              key: ValueKey('welcome-step-$i'),
                              icon: icon,
                              // Lights over the last stretch of line before the dot: steps sit at 0, ½ and 1.
                              lit: ((p - i / 2) / 0.15 + 1).clamp(0.0, 1.0),
                              size: _dot,
                            ),
                          ),
                          const SizedBox(height: IdSpace.s2),
                          Text(title, textAlign: TextAlign.center, style: context.text.label),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A step marker that goes from an outline to the solid brand colour as it is reached ([lit] 0 to 1).
class _StepDot extends StatelessWidget {
  const _StepDot({super.key, required this.icon, required this.lit, required this.size});

  final IconData icon;

  /// 0 is an outline, 1 the solid brand colour.
  final double lit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.lerp(c.surface, c.primarySoft, lit),
        shape: BoxShape.circle,
        border: Border.all(color: Color.lerp(c.border, c.primary, lit)!, width: 1.5),
      ),
      child: Icon(icon, size: 22, color: Color.lerp(c.textMuted, c.primary, lit)),
    );
  }
}
