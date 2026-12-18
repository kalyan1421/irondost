import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import '../../l10n/l10n.dart';
import '../haptics.dart';

/// Neutral quantity control; all actions have a full 48 dp touch target.
class ItemStepper extends StatelessWidget {
  const ItemStepper({
    super.key,
    required this.name,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
    this.canAdd = true,
    this.showAddWhenEmpty = true,
  });
  final String name;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final bool canAdd;
  final bool showAddWhenEmpty;

  /// Add and the − n + control take the same width, so a row never reflows (the item name re-wrapping) when the
  /// first piece is added: two 48 dp touch targets and room for a three-digit count.
  static const double width = 2 * IdSize.touchTarget + IdSpace.s8;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    if (quantity == 0 && showAddWhenEmpty) {
      return SizedBox(width: width, child: Semantics(
        button: true,
        label: l10n.itemStepperAddName(name),
        excludeSemantics: true,
        child: Material(
          color: c.surface,
          shape: StadiumBorder(side: BorderSide(color: c.primary, width: 1.5)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: canAdd
                ? () {
                    IdHaptics.tap();
                    onAdd();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IdSpace.s4,
                vertical: IdSpace.s3,
              ),
              child: Text(
                l10n.commonAdd,
                textAlign: TextAlign.center,
                style: context.text.label.copyWith(color: c.primary),
              ),
            ),
          ),
        ),
      ));
    }
    return SizedBox(width: width, child: Semantics(
      container: true,
      label: l10n.itemStepperInBasket(name, quantity),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.primarySoft,
          borderRadius: BorderRadius.circular(IdRadius.full),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _StepButton(
              icon: LucideIcons.minus,
              label: l10n.itemStepperRemoveOne(name),
              onTap: quantity > 0
                  ? () {
                      IdHaptics.select();
                      onRemove();
                    }
                  : null,
            ),
            Flexible(child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: IdSpace.s5),
                // The count slides in, so a tap visibly lands on the number it changed.
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutQuart,
                  switchOutCurve: Curves.easeInQuart,
                  // Passes the box's minimum width through, so the digit centres exactly as a plain Text did.
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.center,
                    fit: StackFit.passthrough,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.45), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    '$quantity',
                    key: ValueKey(quantity),
                    textAlign: TextAlign.center,
                    style: context.text.label.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            )),
            _StepButton(
              icon: LucideIcons.plus,
              label: l10n.itemStepperAddOne(name),
              onTap: canAdd
                  ? () {
                      IdHaptics.tap();
                      onAdd();
                    }
                  : null,
              filled: true,
            ),
          ],
        ),
      ),
    ));
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// The add button is a solid blue dot; remove is a white one.
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    final bg = filled
        ? (enabled ? c.primary : c.primary.withValues(alpha: 0.38))
        : c.surface;
    final fg = filled ? c.onPrimary : (enabled ? c.text : c.textMuted);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: IdSize.touchTarget / 2,
        child: SizedBox.square(
          dimension: IdSize.touchTarget,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: IdSize.iconSm, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
