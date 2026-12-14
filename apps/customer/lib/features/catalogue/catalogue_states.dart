import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';

/// Placeholders that follow the item list without announcing dummy controls. The blocks are solid surface-soft,
/// so they show up on any ground. On Choose items the rows sit on a surface card, as the loaded price list does
/// (the tinted page would swallow them); search lists plain rows on its white page. A soft band sweeps across the
/// blocks while prices load, and they stay still when the phone asks for reduced motion.
class CatalogueLoading extends StatefulWidget {
  const CatalogueLoading({super.key, this.showTabs = true});

  /// Choose items: placeholder service chips above the rows, and the rows on a card.
  final bool showTabs;

  @override
  State<CatalogueLoading> createState() => _CatalogueLoadingState();
}

class _CatalogueLoadingState extends State<CatalogueLoading>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 1400);
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: _period,
  );

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }

    // Recolours only the blocks a row paints (srcATop), so the card and dividers around them keep their colours.
    Widget shimmer(Widget blocks) => still
        ? blocks
        : AnimatedBuilder(
            animation: _shimmer,
            child: blocks,
            builder: (context, child) => ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                colors: [c.surfaceSoft, c.border, c.surfaceSoft],
                stops: const [0.35, 0.5, 0.65],
                transform: _Slide(_shimmer.value),
              ).createShader(bounds),
              child: child,
            ),
          );

    Widget block(double width, double height, {double radius = IdRadius.sm}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: c.surfaceSoft,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    final rows = Column(
      children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: IdSpace.s4),
            child: shimmer(
              Row(
                children: [
                  block(IdSize.thumb, IdSize.thumb),
                  const SizedBox(width: IdSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: .75,
                          child: block(double.infinity, IdSpace.s4),
                        ),
                        const SizedBox(height: IdSpace.s2),
                        block(IdSize.thumb, IdSpace.s3),
                      ],
                    ),
                  ),
                  const SizedBox(width: IdSpace.s3),
                  block(IdSize.thumb, IdSize.touchTarget),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    return Semantics(
      label: context.l10n.catalogueStatesLoading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s5),
          children: [
            if (widget.showTabs) ...[
              shimmer(
                Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: IdSpace.s2),
                      Expanded(
                        child: block(
                          double.infinity,
                          IdSize.touchTarget,
                          radius: IdRadius.full,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: IdSpace.s6),
              IdCard(
                key: const Key('catalogue-skeleton-card'),
                padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
                child: rows,
              ),
            ] else
              rows,
          ],
        ),
      ),
    );
  }
}

/// Moves the shimmer band from one width off the left edge to one width off the right.
class _Slide extends GradientTransform {
  const _Slide(this.t);
  final double t;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2 - 1), 0, 0);
}

class CatalogueFailure extends StatelessWidget {
  const CatalogueFailure({
    super.key,
    required this.failure,
    required this.onRetry,
  });
  final ApiFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListStateView(
    icon: failure.isConnectivity
        ? LucideIcons.wifiOff
        : LucideIcons.circleAlert,
    tone: StateTone.danger,
    announce: true,
    title: context.l10n.catalogueStatesCouldNotLoad,
    body: failure.isConnectivity
        ? context.l10n.catalogueStatesOfflineBody
        : context.l10n.catalogueStatesErrorBody,
    action: IdButton.tonal(
      label: context.l10n.commonTryAgain,
      icon: LucideIcons.refreshCw,
      onPressed: onRetry,
    ),
  );
}

class CatalogueEmpty extends StatelessWidget {
  const CatalogueEmpty({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListStateView(
    icon: LucideIcons.shirt,
    title: context.l10n.catalogueStatesEmptyTitle,
    body: context.l10n.catalogueStatesEmptyBody,
    action: IdButton.tonal(
      label: context.l10n.catalogueStatesCheckAgain,
      icon: LucideIcons.refreshCw,
      onPressed: onRetry,
    ),
  );
}
