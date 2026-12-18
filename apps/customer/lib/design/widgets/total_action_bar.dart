import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';

/// The one sticky action at the bottom of a booking screen: a single floating button that carries the total on its
/// left and what happens next on its right (the cart bar of quick-commerce apps). There is no white band across the
/// screen, so nothing above it looks cut off; give the screen's Scaffold `extendBody: true` so its list scrolls on
/// behind the button and can still reach its end (FooterInset pads by the bar's height).
///
/// [above] is anything that must sit just above the button, such as a dues notice.
class TotalActionBar extends StatelessWidget {
  const TotalActionBar({
    super.key,
    required this.total,
    required this.caption,
    required this.label,
    required this.onPressed,
    required this.semanticsLabel,
    this.muted = false,
    this.above,
    this.buttonKey,
    this.progress,
    this.liveRegion = false,
    this.overTabBar = false,
  });

  /// The amount, already formatted ("₹570").
  final String total;

  /// The small line under the amount ("9 items", "Total").
  final String caption;

  /// What the button does ("Continue to checkout").
  final String label;

  /// Null shows the disabled state.
  final VoidCallback? onPressed;

  /// Read out for the amount part, such as "Total ₹570".
  final String semanticsLabel;

  /// The amount is greyed while a new price is on its way.
  final bool muted;

  final Widget? above;
  final Key? buttonKey;

  /// A thin line along the bottom of the button, 0 to 1, such as the way to free pickup. Null shows none.
  final double? progress;

  /// Screen readers announce the amount when it changes, as clothes are added on the price list.
  final bool liveRegion;

  /// Sitting right on the floating tab bar (Basket): a tighter gap and no shadow of its own, so the button and the
  /// tab bar read as one footer rather than two heavy pills.
  final bool overTabBar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final enabled = onPressed != null;
    final fg = enabled ? c.onPrimary : c.onPrimarySoft.withValues(alpha: 0.6);
    final amount = Semantics(
      label: semanticsLabel,
      liveRegion: liveRegion,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            total,
            style: t.title.copyWith(
              color: muted ? fg.withValues(alpha: 0.6) : fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(caption, style: t.caption.copyWith(color: fg.withValues(alpha: 0.8))),
        ],
      ),
    );
    final button = FilledButton(
      key: buttonKey,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        // Room under the text for the progress line, when there is one.
        padding: EdgeInsets.fromLTRB(IdSpace.s5, IdSpace.s2, IdSpace.s5, progress == null ? IdSpace.s2 : IdSpace.s3),
        disabledBackgroundColor: c.primarySoft,
      ),
      // With large text the amount and the label no longer fit side by side: the label goes under the amount.
      child: MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                amount,
                const SizedBox(height: IdSpace.s1),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        softWrap: true,
                        style: t.label.copyWith(color: fg, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, size: IdSize.iconMd, color: fg),
                  ],
                ),
              ],
            )
          : LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  // Natural width, but a long caption ("₹160 more for free travel") wraps past just over half the button
                  // rather than pushing the label off it.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55),
                    child: amount,
                  ),
                  const SizedBox(width: IdSpace.s4),
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.end,
                      softWrap: true,
                      style: t.label.copyWith(color: fg, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: IdSpace.s1),
                  Icon(LucideIcons.chevronRight, size: IdSize.iconMd, color: fg),
                ],
              ),
            ),
    );
    return DecoratedBox(
      // A short fade into the page colour, so list text passing behind the button never clashes with it.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.backdropBottom.withValues(alpha: 0), c.backdropBottom.withValues(alpha: 0.92)],
          stops: const [0, 0.35],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(IdSpace.s5, IdSpace.s4, IdSpace.s5, overTabBar ? IdSpace.s1 : IdSpace.s3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (above != null) ...[above!, const SizedBox(height: IdSpace.s2)],
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(IdRadius.md),
                  boxShadow: enabled && !overTabBar ? context.shadows.raised : const [],
                ),
                child: progress == null
                    ? button
                    : Stack(
                        children: [
                          button,
                          Positioned(
                            left: IdSpace.s5,
                            right: IdSpace.s5,
                            bottom: IdSpace.s1,
                            // The shortfall is already in the amount's label; the line itself is decoration.
                            child: ExcludeSemantics(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(IdRadius.full),
                                child: LinearProgressIndicator(
                                  value: progress!.clamp(0, 1),
                                  minHeight: 3,
                                  color: fg,
                                  backgroundColor: fg.withValues(alpha: 0.25),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
