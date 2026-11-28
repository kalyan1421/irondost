import 'package:flutter/widgets.dart';

import '../theme.dart';

/// The space a scrolling body leaves at its end when a sticky footer (a Total bar, a cart bar, a Continue button)
/// is pinned below it, so the last card scrolls fully clear of the footer instead of stopping against its edge.
///
/// Inside a `Scaffold` the body's bottom padding is the footer's height when the footer overlaps the body
/// (`extendBody`), and the safe area otherwise; either way the inset is that plus [IdSpace.s5].
abstract final class FooterInset {
  /// The bottom padding for a scroll view above a sticky footer.
  static double of(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + IdSpace.s5;

  /// A scroll view's padding: [horizontal] at the sides, [top] above, and [of] below.
  static EdgeInsets padding(
    BuildContext context, {
    double top = IdSpace.s5,
    double horizontal = IdSpace.s5,
  }) => EdgeInsets.fromLTRB(horizontal, top, horizontal, of(context));
}
