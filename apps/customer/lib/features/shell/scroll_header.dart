import 'package:flutter/material.dart';

import '../../design/theme.dart';

/// Watches the page's main list and tells [builder] whether content has scrolled under the header.
///
/// The tab screens (Home, Profile) draw a transparent header over a soft backdrop. At rest it stays clear; once the list
/// scrolls, [scrolledHeaderColor] and [scrolledHeaderShape] give it the page background and a hairline, so content
/// never slides under the address or the title with nothing between them.
class ScrollHeaderScope extends StatefulWidget {
  const ScrollHeaderScope({super.key, required this.builder});

  final Widget Function(BuildContext context, bool scrolled) builder;

  @override
  State<ScrollHeaderScope> createState() => _ScrollHeaderScopeState();
}

class _ScrollHeaderScopeState extends State<ScrollHeaderScope> {
  bool _scrolled = false;

  bool _onScroll(ScrollNotification n) {
    // Only the page's own vertical list counts, not a carousel or a nested list inside it.
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final scrolled = n.metrics.pixels > n.metrics.minScrollExtent;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.builder(context, _scrolled),
      );
}

/// The header's fill: clear at rest, the page background once content is underneath.
Color scrolledHeaderColor(BuildContext context, bool scrolled) =>
    scrolled ? context.colors.bg : Colors.transparent;

/// The hairline under a scrolled header; none at rest.
ShapeBorder? scrolledHeaderShape(BuildContext context, bool scrolled) =>
    scrolled ? Border(bottom: BorderSide(color: context.colors.border)) : null;
