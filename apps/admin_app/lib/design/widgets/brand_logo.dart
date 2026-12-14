import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme.dart';

/// Theme-aware IronDost brand wordmark (`irondost-logo.png` in light mode, `irondost-logo-reverse.png` in dark mode).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 36});

  final double height;

  @override
  Widget build(BuildContext context) {
    final asset = context.isDark
        ? 'assets/brand/irondost-logo-reverse.png'
        : 'assets/brand/irondost-logo.png';
    return Image.asset(
      asset,
      height: height,
      semanticLabel: context.l10n.appTitle,
    );
  }
}
