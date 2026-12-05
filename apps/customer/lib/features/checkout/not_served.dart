import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';

/// "We do not pick up in <area> yet": shown on the basket and on checkout when the chosen address is outside the service area.
class NotServed extends StatelessWidget {
  const NotServed({super.key, required this.address});
  final AddressDto address;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.warningSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.mapPinOff, size: IdSize.iconMd, color: c.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.l10n.checkoutScreenNotServed(
                  address.area ?? address.city,
                ),
                style: t.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
