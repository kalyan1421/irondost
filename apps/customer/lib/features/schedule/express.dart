import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../catalogue/catalogue.dart';
import '../startup/startup.dart';
import 'schedule.dart';

/// Express (next day) as the business offers it now: due back [hours] after pickup, for [percent] of the items total, at
/// least [minFeePaise]. The server works out the charge; these numbers are only for the switch's words.
class ExpressOffer {
  const ExpressOffer({required this.hours, required this.percent, required this.minFeePaise});

  final int hours;
  final int percent;
  final int minFeePaise;
}

/// The Express offer for the basket, or null when there is none: Express is switched off, the basket is empty, or a service
/// in it cannot be done Express (dry cleaning, home items). Old behaviour, with no switch, whenever this is null.
final expressOfferProvider = Provider<ExpressOffer?>((ref) {
  final config = ref.watch(startupProvider).value?.config;
  if (config == null || !config.expressEnabled) return null;
  final ids = ref.watch(basketCategoryIdsProvider);
  if (ids.isEmpty) return null;
  final services = {for (final c in ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[]) c.id: c};
  if (!ids.every((id) => services[id]?.expressAllowed ?? false)) return null;
  return ExpressOffer(
    hours: config.expressTurnaroundHours.toInt(),
    percent: config.expressSurchargePercent.toInt(),
    minFeePaise: config.expressMinFeePaise.toInt(),
  );
});

/// Whether the customer turned Express on. It only counts while there is an offer, see [isExpressProvider].
final expressChoiceProvider = NotifierProvider<ExpressChoiceController, bool>(ExpressChoiceController.new);

class ExpressChoiceController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Turns Express on or off. The delivery goes back to the earliest one the new turnaround allows.
  void set(bool on) {
    if (on == state) return;
    state = on;
    ref.read(scheduleChoiceProvider.notifier).resetDelivery();
  }

  /// After an order is placed, or when the server says the basket cannot be Express after all.
  void clear() => state = false;
}

/// The booking is Express: the customer turned it on and the basket allows it. A basket that stops allowing it (dry
/// cleaning added) simply books as standard; the switch hides.
final isExpressProvider = Provider<bool>((ref) => ref.watch(expressChoiceProvider) && ref.watch(expressOfferProvider) != null);
