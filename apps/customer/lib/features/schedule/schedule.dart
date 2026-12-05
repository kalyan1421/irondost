import '../analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_enums.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';
import '../catalogue/catalogue.dart';
import 'express.dart';

/// Pickup and delivery windows from the API. Which are open (not past, far enough ahead, at least the turnaround of the
/// slowest service after pickup) is the server's call: the app only shows `available`.
abstract class ScheduleRepository {
  Future<List<SlotOptionDto>> pickupSlots();

  /// Delivery windows after a pickup, for a basket holding [categoryIds] (none: the default turnaround). With [express],
  /// the windows of an Express order (the Express hours after pickup).
  Future<List<SlotOptionDto>> deliverySlots(String pickupDate, TimeSlot pickupSlot, {List<String> categoryIds = const [], bool express = false});

  /// Delivery windows for moving order [orderId] to a new pickup: they follow the order's own turnaround.
  Future<List<SlotOptionDto>> orderDeliverySlots(String orderId, String pickupDate, TimeSlot pickupSlot);
}

class ApiScheduleRepository implements ScheduleRepository {
  ApiScheduleRepository(this._api);
  final IronDostApi _api;

  @override
  Future<List<SlotOptionDto>> pickupSlots() => _guard(() => _api.schedule.schedulingControllerPickupSlots());

  @override
  Future<List<SlotOptionDto>> deliverySlots(String pickupDate, TimeSlot pickupSlot, {List<String> categoryIds = const [], bool express = false}) =>
      _guard(() => _api.schedule.schedulingControllerDeliverySlots(
            pickupDate: pickupDate,
            pickupSlot: pickupSlot,
            categoryIds: categoryIds.isEmpty ? null : categoryIds.join(','),
            // Sent only for Express, so a standard booking asks exactly what it did before.
            express: express ? true : null,
          ));

  @override
  Future<List<SlotOptionDto>> orderDeliverySlots(String orderId, String pickupDate, TimeSlot pickupSlot) =>
      _guard(() => _api.orders.ordersControllerDeliverySlots(id: orderId, pickupDate: pickupDate, pickupSlot: pickupSlot));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e, st) {
      // Anything, not only Dio: a body the generated client cannot parse must still reach the UI as an ApiFailure.
      Error.throwWithStackTrace(ApiFailure.from(e), st);
    }
  }
}

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) => ApiScheduleRepository(ref.watch(apiProvider)));

/// A window, as the API names it: an IST calendar date and a slot.
typedef SlotKey = ({String date, TimeSlot slot});

SlotKey slotKey(SlotOptionDto o) => (date: o.date, slot: o.slot);

final pickupSlotsProvider = FutureProvider.autoDispose<List<SlotOptionDto>>((ref) => ref.watch(scheduleRepositoryProvider).pickupSlots());

/// Which delivery windows to ask for: after [pickup], for a basket of [categories] (sorted ids, comma-separated), as
/// [express] or standard, or, when [orderId] is set, for moving that order (its own turnaround).
typedef DeliveryQuery = ({SlotKey pickup, String categories, String? orderId, bool express});

final deliverySlotsProvider = FutureProvider.autoDispose.family<List<SlotOptionDto>, DeliveryQuery>((ref, q) {
  final repo = ref.watch(scheduleRepositoryProvider);
  if (q.orderId case final id?) return repo.orderDeliverySlots(id, q.pickup.date, q.pickup.slot);
  return repo.deliverySlots(q.pickup.date, q.pickup.slot, categoryIds: q.categories.isEmpty ? const [] : q.categories.split(','), express: q.express);
});

/// The categories the basket's items belong to, sorted (so the same basket asks for the same windows).
final basketCategoryIdsProvider = Provider<List<String>>((ref) {
  final lines = ref.watch(basketProvider.select((b) => b.lines));
  final items = ref.watch(catalogItemsProvider);
  return ({for (final id in lines.keys) ?items[id]?.categoryId}.toList()..sort());
});

/// How long the basket takes: the slowest of its services, in hours. Null for an empty basket or before the price list loads.
final basketTurnaroundHoursProvider = Provider<int?>((ref) {
  final ids = ref.watch(basketCategoryIdsProvider).toSet();
  final services = ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
  final hours = [for (final c in services) if (ids.contains(c.id)) c.turnaroundHours.toInt()];
  return hours.isEmpty ? null : hours.reduce((a, b) => a > b ? a : b);
});

/// "about 20 hours", "about 48 hours".
String aboutHours(int hours) => appStrings.scheduleAboutHours(hours);

/// "Ironing takes about 20 hours, laundry 48 hours, dry cleaning 72 hours. Delivery times start after the slowest service
/// in your basket." from the services on offer, fastest first. Null when there is nothing to compare.
String? turnaroundNote(List<CatalogCategoryDto> services) {
  final byHours = [...services]..sort((a, b) => a.turnaroundHours.compareTo(b.turnaroundHours));
  if (byHours.isEmpty) return null;
  if (byHours.every((c) => c.turnaroundHours == byHours.first.turnaroundHours)) {
    return appStrings.scheduleEverythingTakes(aboutHours(byHours.first.turnaroundHours.toInt()));
  }
  final parts = [
    for (final (i, c) in byHours.indexed)
      i == 0
          ? appStrings.scheduleServiceTakes(c.name, aboutHours(c.turnaroundHours.toInt()))
          : appStrings.scheduleServiceHours(c.name.toLowerCase(), c.turnaroundHours.toInt()),
  ];
  return appStrings.scheduleTurnaroundSummary(parts.join(', '));
}

/// What the customer has tapped so far. Anything not chosen (or no longer open) falls back to the
/// earliest open window, see [scheduleProvider].
class ScheduleChoice {
  const ScheduleChoice({this.pickupDate, this.pickup, this.delivery});

  /// The date tab being viewed.
  final String? pickupDate;
  final SlotKey? pickup;
  final SlotKey? delivery;
}

final scheduleChoiceProvider = NotifierProvider<ScheduleChoiceController, ScheduleChoice>(ScheduleChoiceController.new);

/// What the picker widgets call when the customer taps. Booking and rescheduling each keep their own state behind it.
abstract interface class SchedulePicks {
  void pickDate(String date);
  void pickPickup(SlotOptionDto option);
  void pickDelivery(SlotOptionDto option);
}

abstract class _PicksController extends Notifier<ScheduleChoice> implements SchedulePicks {
  /// Another day: the earliest open window that day is used until one is tapped.
  @override
  void pickDate(String date) => state = ScheduleChoice(pickupDate: date);

  /// Another pickup window; delivery goes back to the earliest after it.
  @override
  void pickPickup(SlotOptionDto option) => state = ScheduleChoice(pickupDate: option.date, pickup: slotKey(option));

  @override
  void pickDelivery(SlotOptionDto option) => state = ScheduleChoice(pickupDate: state.pickupDate, pickup: state.pickup, delivery: slotKey(option));
}

class ScheduleChoiceController extends _PicksController {
  @override
  ScheduleChoice build() => const ScheduleChoice();

  @override
  void pickPickup(SlotOptionDto option) {
    super.pickPickup(option);
    ref.read(analyticsProvider).log(Funnel.slotPicked, {'slot': option.slot.toJson(), 'date': option.date});
  }

  /// After an order is placed.
  void clear() => state = const ScheduleChoice();

  /// Starts a booking on [option] (Repeat last order) without counting it as a tap.
  void preselect(SlotOptionDto option) => state = ScheduleChoice(pickupDate: option.date, pickup: slotKey(option));

  /// Express was turned on or off: the delivery goes back to the earliest the new turnaround allows.
  void resetDelivery() => state = ScheduleChoice(pickupDate: state.pickupDate, pickup: state.pickup);
}

/// The order whose time is being changed, and the windows it has now. A record, so the same order gives the same provider.
typedef RescheduleStart = ({String orderId, SlotKey pickup, SlotKey delivery});

/// Changing one order's time: the picker starts on the windows the order has now, and nothing the customer taps here
/// touches the booking in progress.
final rescheduleChoiceProvider = NotifierProvider.autoDispose.family<RescheduleChoiceController, ScheduleChoice, RescheduleStart>(
  RescheduleChoiceController.new,
);

class RescheduleChoiceController extends _PicksController {
  RescheduleChoiceController(this.start);
  final RescheduleStart start;

  @override
  ScheduleChoice build() => ScheduleChoice(pickupDate: start.pickup.date, pickup: start.pickup, delivery: start.delivery);

  // The delivery the order has is kept whenever it is still allowed after the pickup that was tapped; when it is not, the
  // earliest one that is takes its place (see [buildSchedule]). Going back to the order's own day selects its own window.

  @override
  void pickDate(String date) => state = ScheduleChoice(pickupDate: date, pickup: date == start.pickup.date ? start.pickup : null, delivery: start.delivery);

  @override
  void pickPickup(SlotOptionDto option) => state = ScheduleChoice(pickupDate: option.date, pickup: slotKey(option), delivery: start.delivery);
}

/// The pickup and delivery windows on offer, and which are selected.
class Schedule {
  const Schedule({required this.pickupSlots, required this.pickupDate, this.pickup, this.deliveryQuery, this.deliverySlots, this.delivery});

  final List<SlotOptionDto> pickupSlots;

  /// The date tab in view. Empty only when the API listed no windows at all.
  final String pickupDate;
  final SlotOptionDto? pickup;

  /// What [deliverySlots] was asked for (to retry it). Null until there is a pickup to deliver after.
  final DeliveryQuery? deliveryQuery;

  /// Null until there is a pickup to deliver after.
  final AsyncValue<List<SlotOptionDto>>? deliverySlots;
  final SlotOptionDto? delivery;

  bool get isEmpty => pickupSlots.isEmpty;

  /// The API's first day is today (IST).
  String? get today => pickupSlots.firstOrNull?.date;

  List<String> get pickupDates => _dates(pickupSlots);

  List<SlotOptionDto> get pickupWindows => [for (final s in pickupSlots) if (s.date == pickupDate) s];

  /// The earliest open pickup anywhere, for "Pick Sat, 7 – 11 AM".
  SlotOptionDto? get earliestPickup => pickupSlots.where((s) => s.available).firstOrNull;

  /// The picker skipped a closed today for the earliest open day: "Today's pickups have closed" (or are full), as a
  /// caption. Null when today has an open window, when today is the day in view (its own notice says it then), or when
  /// nothing is selected on the day in view (the notice under the windows explains that instead).
  String? get todayNote {
    final day = today;
    if (day == null || pickupDate == day || pickup == null) return null;
    if (pickupDate != earliestPickup?.date) return null;
    final windows = [for (final s in pickupSlots) if (s.date == day) s];
    if (windows.isEmpty || windows.any((s) => s.available)) return null;
    return windows.any((s) => s.isFull) ? appStrings.scheduleTodayFullOrClosed : appStrings.scheduleTodayClosed;
  }

  /// Both windows chosen: ready to continue.
  bool get isComplete => pickup != null && delivery != null;

  /// Whether [delivery] is simply the earliest the API allows.
  bool get deliveryIsEarliest {
    final first = deliverySlots?.value?.where((s) => s.available).firstOrNull;
    return delivery != null && first != null && slotKey(first) == slotKey(delivery!);
  }

  List<String> get deliveryDates => _dates(deliverySlots?.value ?? const []);

  static List<String> _dates(List<SlotOptionDto> slots) => [
        for (final date in <String>{for (final s in slots) s.date}) date,
      ];
}

/// The schedule as it stands: the customer's taps over the API's windows, with defaults filled in.
final scheduleProvider = Provider.autoDispose<AsyncValue<Schedule>>(
  (ref) => buildSchedule(
    ref,
    ref.watch(scheduleChoiceProvider),
    categories: ref.watch(basketCategoryIdsProvider),
    express: ref.watch(isExpressProvider),
  ),
);

/// The same for one order's time change.
final rescheduleScheduleProvider = Provider.autoDispose.family<AsyncValue<Schedule>, RescheduleStart>(
  (ref, start) => buildSchedule(ref, ref.watch(rescheduleChoiceProvider(start)), own: start.pickup, orderId: start.orderId),
);

/// [choice] laid over the API's windows: a window that is closed (or no longer allowed after the pickup) is not kept,
/// and whatever was not chosen falls back to the earliest open one. [own] is the pickup window an order being moved already
/// holds: the API counts that order in the window, so it may say "full" for the very window the customer has. It is theirs, so
/// it stays open to choose again (the API does not count a move that keeps the same pickup window). Delivery windows follow
/// the basket's [categories] (or the Express hours with [express]), or with [orderId] that order's own turnaround.
AsyncValue<Schedule> buildSchedule(
  Ref ref,
  ScheduleChoice choice, {
  SlotKey? own,
  List<String> categories = const [],
  String? orderId,
  bool express = false,
}) {
  final slots = ref.watch(pickupSlotsProvider);
  if (!slots.hasValue) {
    return slots.hasError ? AsyncError(slots.error!, slots.stackTrace ?? StackTrace.empty) : const AsyncLoading();
  }
  final all = [
    for (final s in slots.requireValue)
      if (own != null && s.isFull && slotKey(s) == own)
        SlotOptionDto(date: s.date, slot: s.slot, label: s.label, startsAt: s.startsAt, endsAt: s.endsAt, available: true, reason: noSlotUnavailableReason)
      else
        s,
  ];
  if (all.isEmpty) return const AsyncData(Schedule(pickupSlots: [], pickupDate: ''));

  // With no day tapped yet, open on the earliest day that has an open window: late in the evening every window today is
  // closed, and a picker that opens on a dead day leaves Continue disabled. A change of time arrives with the order's
  // own day already chosen, so it still opens there.
  final firstOpen = all.where((s) => s.available).firstOrNull?.date;
  final date = all.any((s) => s.date == choice.pickupDate) ? choice.pickupDate! : (firstOpen ?? all.first.date);
  final onDate = all.where((s) => s.date == date);
  SlotOptionDto? chosen() {
    for (final s in onDate) {
      if (s.available && choice.pickup != null && slotKey(s) == choice.pickup) return s;
    }
    return null;
  }

  final pickup = chosen() ?? onDate.where((s) => s.available).firstOrNull;
  if (pickup == null) return AsyncData(Schedule(pickupSlots: all, pickupDate: date));

  final DeliveryQuery query = (
    pickup: slotKey(pickup),
    categories: orderId == null ? categories.join(',') : '',
    orderId: orderId,
    express: orderId == null && express,
  );
  final deliverySlots = ref.watch(deliverySlotsProvider(query));
  SlotOptionDto? delivery;
  final options = deliverySlots.value;
  if (options != null) {
    for (final s in options) {
      if (s.available && choice.delivery != null && slotKey(s) == choice.delivery) delivery = s;
    }
    delivery ??= options.where((s) => s.available).firstOrNull;
  }
  return AsyncData(
    Schedule(pickupSlots: all, pickupDate: date, pickup: pickup, deliveryQuery: query, deliverySlots: deliverySlots, delivery: delivery),
  );
}
