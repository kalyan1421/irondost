import '../../core/quantities.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import 'laundry.dart';

/// The price list as the API serves it: categories with their items.
final catalogProvider = FutureProvider<List<CatalogCategoryDto>>((ref) => ref.watch(apiProvider).catalog.catalogControllerList());

/// What the customer can book, in display order: active categories holding at least one active item.
final servicesProvider = Provider<AsyncValue<List<CatalogCategoryDto>>>((ref) => ref.watch(catalogProvider).whenData(bookable));

/// Every bookable item by id, for pricing basket lines. Empty until the price list loads.
final catalogItemsProvider = Provider<Map<String, CatalogItemDto>>((ref) {
  final services = ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
  return {
    for (final category in services)
      for (final item in category.items) item.id: item,
  };
});

/// Active categories with their active items, both sorted by the admin's order, except that dry cleaning always comes
/// first (Kalyan, 17 Dec 2026): it leads Home and is the first tab, and the one booking opens on.
List<CatalogCategoryDto> bookable(List<CatalogCategoryDto> all) {
  final categories = <CatalogCategoryDto>[];
  for (final c in all.where((c) => c.isActive)) {
    final items = c.items.where((i) => i.isActive).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (items.isEmpty) continue;
    categories.add(
      CatalogCategoryDto(
        id: c.id,
        name: c.name,
        slug: c.slug,
        imageUrl: c.imageUrl,
        sortOrder: c.sortOrder,
        isActive: c.isActive,
        turnaroundHours: c.turnaroundHours,
        customTurnaroundHours: c.customTurnaroundHours,
        expressAllowed: c.expressAllowed,
        items: items,
      ),
    );
  }
  int rank(CatalogCategoryDto c) => mentionsDryCleaning('${c.slug} ${c.name}') ? 0 : 1;
  return categories..sort((a, b) {
    final byService = rank(a).compareTo(rank(b));
    return byService != 0 ? byService : a.sortOrder.compareTo(b.sortOrder);
  });
}

/// "per piece", "per pair", "per set", "per kg".
String unitLabel(ItemUnit unit) => unitRateLabel(unit);

/// "Back in about 48 h": how long a service takes, for its header in the price list.
String backInLabel(CatalogCategoryDto category) => appStrings.catalogueBackIn(category.turnaroundHours.toInt());
