import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';

/// The customer's 4-digit delivery code, when the server sends it (from "ready" until "out for delivery"). The
/// partner types it in to finish the delivery, so it is shown big, digit by digit.
String? deliveryCodeOf(OrderDto order) {
  final code = order.deliveryCode?.trim() ?? '';
  return code.isEmpty ? null : code;
}

/// "4 8 2 1": read one digit at a time by screen readers.
String spokenDigits(String code) => code.split('').join(' ');

/// Order detail: "Delivery code 4821 · Share it with the partner at the door."
class DeliveryCodeCard extends StatelessWidget {
  const DeliveryCodeCard({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.deliveryCodeSemantics(spokenDigits(code)),
      excludeSemantics: true,
      child: IdCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: context.foamTile, borderRadius: BorderRadius.circular(IdRadius.tile)),
              child: Icon(LucideIcons.keyRound, size: IdSize.iconMd, color: c.primary),
            ),
            const SizedBox(width: IdSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.deliveryCodeTitle, style: t.title),
                  const SizedBox(height: IdSpace.s1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      code,
                      key: const ValueKey('delivery-code-digits'),
                      style: t.display.copyWith(
                        // The customer reads this out at the door: accent reads at 6:1 or more in both themes.
                        color: c.primary,
                        letterSpacing: 8,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s1),
                  Text(l10n.deliveryCodeHint, style: t.body.copyWith(color: c.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Home active-order card: one line, "Delivery code 4821 · share it at the door".
class DeliveryCodeLine extends StatelessWidget {
  const DeliveryCodeLine({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Semantics(
      label: l10n.deliveryCodeSemantics(spokenDigits(code)),
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(LucideIcons.keyRound, size: IdSize.iconSm, color: c.primary),
          const SizedBox(width: IdSpace.s2),
          Expanded(
            child: Text(
              l10n.deliveryCodeCompact(code),
              key: const ValueKey('delivery-code-line'),
              style: context.text.label.copyWith(color: c.primary, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
