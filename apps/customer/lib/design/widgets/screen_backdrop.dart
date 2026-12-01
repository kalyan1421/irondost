import 'package:flutter/material.dart';

import '../theme.dart';

/// The soft sky-to-white ground behind the four tab screens. Dark theme keeps the plain app background.
class ScreenBackdrop extends StatelessWidget {
  const ScreenBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.bg,
        gradient: dark
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  context.colors.backdropTop,
                  context.colors.backdropMid,
                  context.colors.backdropBottom,
                ],
                stops: [0, 0.4, 1],
              ),
      ),
      child: child,
    );
  }
}
