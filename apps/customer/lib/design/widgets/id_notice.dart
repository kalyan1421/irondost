import 'package:flutter/material.dart';

import '../theme.dart';
import 'id_button.dart';

/// A one-line notice: an icon, a sentence and an optional action such as "Try again".
///
/// With [background] it draws its own tinted box; without it, it sits inside a card. With large text the action moves
/// under the sentence, so a long label (Telugu at 200%) never squeezes the sentence or overflows a small phone.
class IdNotice extends StatelessWidget {
  const IdNotice({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.text,
    this.background,
    this.actionLabel,
    this.onAction,
    this.announce = true,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final Color? background;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Screen readers read it out when it appears (a failure the customer did not ask for).
  final bool announce;

  @override
  Widget build(BuildContext context) {
    final action = actionLabel == null ? null : IdButton.text(label: actionLabel!, onPressed: onAction);
    final stacked = action != null && MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final sentence = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: IdSize.iconMd, color: iconColor),
        const SizedBox(width: IdSpace.s3),
        Expanded(child: Text(text, style: context.text.body)),
        if (action != null && !stacked) ...[const SizedBox(width: IdSpace.s2), action],
      ],
    );
    final content = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [sentence, const SizedBox(height: IdSpace.s2), Align(alignment: AlignmentDirectional.centerEnd, child: action)],
          )
        : sentence;
    final body = Semantics(liveRegion: announce, child: content);
    final bg = background;
    if (bg == null) return body;
    return Container(
      // Even padding on every side, so an action never sits on the right edge.
      padding: const EdgeInsets.all(IdSpace.s3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(IdRadius.md)),
      child: body,
    );
  }
}
