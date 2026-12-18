import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../features/startup/startup.dart';
import '../../l10n/l10n.dart';
import 'total_action_bar.dart';

/// Pinned above the bottom edge once the basket has something in it: running total, a line under it and the button to
/// the basket. Rises into place; nothing is reserved for it when the basket is empty.
///
/// Below the free-pickup amount the line under the total says how much more makes pickup free, with a progress line
/// along the button, so the customer sees it while still choosing clothes rather than only on the basket.
class CartBar extends ConsumerWidget {
  const CartBar({
    super.key,
    required this.count,
    required this.totalPaise,
    required this.onReview,
    this.quantityLabel,
  });

  /// Pieces in the basket. Zero hides the bar.
  final int count;
  final String? quantityLabel;
  final num totalPaise;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countText = quantityLabel ?? context.l10n.cartBarItemCount(count);
    final config = ref.watch(startupProvider).value?.config;
    final freeAbove = config?.freeDeliveryAbovePaise;
    // As the basket's quote does: no hint when there is no travel charge to save.
    final short = config == null || config.deliveryFeePaise <= 0 || freeAbove == null || freeAbove <= 0
        ? 0
        : freeAbove - totalPaise;
    final caption = short > 0 ? context.l10n.cartBarFreePickupShortfall(rupees(short)) : countText;
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.bottomCenter,
      child: count == 0
          ? const SizedBox(width: double.infinity)
          : TotalActionBar(
              total: rupees(totalPaise),
              caption: caption,
              label: context.l10n.cartBarReviewBasket,
              onPressed: onReview,
              semanticsLabel: [countText, rupees(totalPaise), if (short > 0) caption].join(', '),
              progress: short > 0 ? totalPaise / freeAbove! : null,
              liveRegion: true,
            ),
    );
  }
}
