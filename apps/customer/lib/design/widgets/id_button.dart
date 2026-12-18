import 'package:flutter/material.dart';

import '../theme.dart';
import '../../l10n/l10n.dart';

enum IdButtonVariant { primary, tonal, outline, text, danger }

/// The design system's Button. One `primary` per screen; `danger` only behind a confirmation.
///
/// While [loading], the label becomes a spinner, the width is kept and taps are ignored.
/// A null [onPressed] renders the disabled state.
class IdButton extends StatelessWidget {
  const IdButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = IdButtonVariant.primary,
    this.icon,
    this.leading,
    this.iconAtEnd = false,
    this.loading = false,
    this.expand = false,
  });

  const IdButton.tonal({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.iconAtEnd = false,
    this.loading = false,
    this.expand = false,
  }) : variant = IdButtonVariant.tonal;
  const IdButton.outline({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.iconAtEnd = false,
    this.loading = false,
    this.expand = false,
  }) : variant = IdButtonVariant.outline;
  const IdButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.iconAtEnd = false,
    this.loading = false,
    this.expand = false,
  }) : variant = IdButtonVariant.text;
  const IdButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.iconAtEnd = false,
    this.loading = false,
    this.expand = false,
  }) : variant = IdButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final IdButtonVariant variant;
  final IconData? icon;

  /// A small brand mark before the label, for marks an [IconData] cannot draw (the Google G). Ignored when [icon] is set.
  final Widget? leading;

  /// Puts the icon after the label (a chevron on a forward action).
  final bool iconAtEnd;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onTap = loading ? null : onPressed;

    final content = loading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: null),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null && !iconAtEnd) ...[
                Icon(icon, size: IdSize.iconMd),
                const SizedBox(width: IdSpace.s2),
              ] else if (leading != null) ...[
                SizedBox.square(dimension: IdSize.iconMd, child: leading),
                const SizedBox(width: IdSpace.s2),
              ],
              // Wraps rather than truncating when text is large: a cut-off button label is a button nobody can read.
              Flexible(
                child: Text(label, textAlign: TextAlign.center, softWrap: true),
              ),
              if (icon != null && iconAtEnd) ...[
                const SizedBox(width: IdSpace.s2),
                Icon(icon, size: IdSize.iconMd),
              ],
            ],
          );

    final Widget button = switch (variant) {
      IdButtonVariant.primary => FilledButton(
        style: loading
            ? FilledButton.styleFrom(
                disabledBackgroundColor: c.primary,
                disabledForegroundColor: c.onPrimary,
              )
            : null,
        onPressed: onTap,
        child: _Spinnered(loading, c.onPrimary, content),
      ),
      IdButtonVariant.tonal => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: c.primarySoft,
          foregroundColor: c.onPrimarySoft,
          disabledBackgroundColor: c.primarySoft.withValues(alpha: 0.38),
          disabledForegroundColor: c.onPrimarySoft.withValues(alpha: 0.38),
        ),
        child: _Spinnered(loading, c.onPrimarySoft, content),
      ),
      IdButtonVariant.outline => OutlinedButton(
        onPressed: onTap,
        child: _Spinnered(loading, c.text, content),
      ),
      IdButtonVariant.text => TextButton(
        onPressed: onTap,
        child: _Spinnered(loading, c.primary, content),
      ),
      IdButtonVariant.danger => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: c.dangerSoft,
          foregroundColor: c.danger,
          disabledBackgroundColor: c.dangerSoft.withValues(alpha: 0.38),
        ),
        child: _Spinnered(loading, c.danger, content),
      ),
    };

    final semantic = Semantics(
      button: true,
      enabled: onPressed != null && !loading,
      label: loading ? context.l10n.idButtonLoading(label) : null,
      excludeSemantics: loading,
      child: KeyedSubtree(
        key: ValueKey((variant, label)),
        child: _PressScale(enabled: onTap != null, child: button),
      ),
    );
    return expand
        ? SizedBox(width: double.infinity, child: semantic)
        : semantic;
  }
}

/// Gives the loading spinner the button's foreground colour.
class _Spinnered extends StatelessWidget {
  const _Spinnered(this.loading, this.color, this.child);
  final bool loading;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => loading
      ? ProgressIndicatorTheme(
          data: ProgressIndicatorThemeData(color: color),
          child: child,
        )
      : child;
}

/// Buttons react to the finger: a quick 3% dip while pressed and back on release, on top of the ripple. Off when the
/// button is disabled or the phone asks for less motion. A [Listener], so it never takes the tap from the button.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final still = !widget.enabled || MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: still ? null : (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !still ? 0.97 : 1,
        duration: Duration(milliseconds: _down ? 90 : 160),
        curve: Curves.easeOutQuart,
        child: widget.child,
      ),
    );
  }
}
