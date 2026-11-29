import '../data/api/export.dart';
import '../l10n/l10n.dart';

String unitRateLabel(ItemUnit unit) => switch (unit) {
  ItemUnit.piece => appStrings.quantitiesPerPiece, ItemUnit.pair => appStrings.quantitiesPerPair,
  ItemUnit.valueSet => appStrings.quantitiesPerSet, ItemUnit.kg => appStrings.quantitiesPerKg,
  ItemUnit.$unknown => appStrings.quantitiesPerUnit,
};

String quantitySummary(Iterable<(ItemUnit, num)> lines) {
  final counts = <ItemUnit, num>{};
  for (final (unit, quantity) in lines) { counts[unit] = (counts[unit] ?? 0) + quantity; }
  return counts.entries.map((entry) {
    final n = entry.value; final text = n == n.toInt() ? '${n.toInt()}' : '$n';
    // The plural form follows whole counts; a fraction (never expected outside kg) takes the "other" form.
    final count = n == n.toInt() ? n.toInt() : 0;
    final s = appStrings;
    return switch (entry.key) {
      ItemUnit.piece => s.quantitiesItems(count, text), ItemUnit.pair => s.quantitiesPairs(count, text),
      ItemUnit.valueSet => s.quantitiesSets(count, text), ItemUnit.kg => s.quantitiesKg(text),
      ItemUnit.$unknown => s.quantitiesUnits(text),
    };
  }).join(' · ');
}
