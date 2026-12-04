import '../data/api/exports.dart';
import '../l10n/l10n.dart';

String unitRateLabel(ItemUnit unit) => switch (unit) {
  ItemUnit.piece => appStrings.quantitiesPerPiece, ItemUnit.pair => appStrings.quantitiesPerPair,
  ItemUnit.set2 => appStrings.quantitiesPerSet, ItemUnit.kg => appStrings.quantitiesPerKg,
  _ => appStrings.quantitiesPerUnit,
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
      ItemUnit.set2 => s.quantitiesSets(count, text), ItemUnit.kg => s.quantitiesKg(text),
      _ => s.quantitiesUnits(text),
    };
  }).join(' · ');
}
