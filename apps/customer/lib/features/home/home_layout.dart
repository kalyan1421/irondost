import 'package:flutter/material.dart';

import '../../design/theme.dart';

/// The one gap between Home sections. Each section puts it above itself, and only when it shows, so a section with
/// nothing to show leaves no hole behind.
const double homeSectionGap = IdSpace.s6;

/// A titled Home section: the section gap, the one section-title style, then its content.
///
/// The title row is a full touch target tall (it may carry a link), so the gaps around it are trimmed to match: the
/// title text still sits about a section gap below the block above, and about 12 above its content.
class HomeSection extends StatelessWidget {
  const HomeSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: IdSpace.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionTitle(title, trailing: trailing),
        const SizedBox(height: IdSpace.s1),
        child,
      ],
    ),
  );
}

/// The one Home section-title style: full-strength title text, an optional link on the right.
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: context.text.titleLg),
          ),
        ),
        if (trailing != null) Flexible(child: trailing!),
      ],
    ),
  );
}
