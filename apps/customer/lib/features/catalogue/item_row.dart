import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/item_photo.dart';
import '../../design/widgets/item_stepper.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';
import 'catalogue.dart';

/// Puts one more of [itemId] in the basket, and says so when a limit stops it.
void addToBasket(BuildContext context, WidgetRef ref, String itemId) {
  final result = ref.read(basketProvider.notifier).add(itemId);
  final message = switch (result) {
    AddResult.added => null,
    AddResult.itemLimit => context.l10n.itemRowItemLimit(
      BasketController.maxPerItem,
    ),
    AddResult.basketFull => context.l10n.itemRowBasketFull(
      BasketController.maxLines,
    ),
  };
  if (message != null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// A price-list row: thumbnail, name, price, unit and the add/stepper control.
class ItemRow extends ConsumerWidget {
  const ItemRow({super.key, required this.item, this.categoryName});

  final CatalogItemDto item;

  /// Shown after the unit in search results, where the same garment appears under several services.
  final String? categoryName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final quantity = ref.watch(
      basketProvider.select((b) => b.quantityOf(item.id)),
    );
    final hasOffer =
        item.offerPricePaise != null && item.offerPricePaise! < item.pricePaise;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.name, style: t.title),
        const SizedBox(height: IdSpace.s1),
        // "₹25 per piece" on one line: one less line per row, so more items fit on screen.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: IdSpace.s1,
          children: [
            Text.rich(
              TextSpan(
                text: rupees(item.effectivePricePaise),
                style: t.label,
                children: [
                  // The old price in words, not a thin strike: "₹15 · was ₹20" stays readable at caption size.
                  if (hasOffer)
                    TextSpan(
                      text: context.l10n.itemRowWas(rupees(item.pricePaise)),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                ],
              ),
              semanticsLabel: '${hasOffer ? context.l10n.itemRowWasSemantics(rupees(item.effectivePricePaise), rupees(item.pricePaise)) : rupees(item.effectivePricePaise)}, ${unitLabel(item.unit)}', // l10n-ignore: joins two existing strings
            ),
            ExcludeSemantics(child: Text(unitLabel(item.unit), style: t.caption.copyWith(color: c.textMuted))),
          ],
        ),
        if (categoryName != null)
          Text(
            categoryName!,
            style: t.caption.copyWith(color: c.textMuted),
          ),
      ],
    );
    final stepper = ItemStepper(
      name: item.name,
      quantity: quantity,
      canAdd: quantity < BasketController.maxPerItem,
      onAdd: () => addToBasket(context, ref, item.id),
      onRemove: () => ref.read(basketProvider.notifier).remove(item.id),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: IdSpace.s4),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                const SizedBox(height: IdSpace.s3),
                stepper,
              ],
            );
          }
          return Row(
            children: [
              ItemPhoto(name: item.name, url: item.imageUrl),
              const SizedBox(width: IdSpace.s3),
              Expanded(child: details),
              const SizedBox(width: IdSpace.s3),
              stepper,
            ],
          );
        },
      ),
    );
  }
}
