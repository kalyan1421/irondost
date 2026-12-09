import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import '../realtime/realtime.dart';
import 'today_repository.dart';

/// Debounce window for coalescing bursts of `order.updated` / `issue.updated` events on Today.
final todayRealtimeDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

final todayRepositoryProvider = Provider<TodayRepository>((ref) {
  return TodayRepository(
    api: ref.watch(adminApiProvider),
    clock: ref.watch(istClockProvider),
  );
});

final todayBoardProvider =
    AsyncNotifierProvider<TodayBoardNotifier, TodayBoardData>(
      TodayBoardNotifier.new,
    );

class TodayBoardNotifier extends AsyncNotifier<TodayBoardData> {
  Timer? _debounceTimer;

  @override
  Future<TodayBoardData> build() async {
    final repo = ref.watch(todayRepositoryProvider);
    final debounce = ref.watch(todayRealtimeDebounceProvider);

    ref.onDispose(() {
      _debounceTimer?.cancel();
      _debounceTimer = null;
    });

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      if (!next.hasValue) return;
      final event = next.requireValue;
      if (event is OrderUpdatedEvent || event is IssueUpdatedEvent) {
        _debounceTimer?.cancel();
        _debounceTimer = Timer(debounce, () {
          unawaited(refreshSilently());
        });
      }
    });

    return repo.fetchBoard();
  }

  /// Refreshes Today in the background without switching [state] to [AsyncLoading], preventing full-screen flicker.
  Future<void> refreshSilently() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref.read(todayRepositoryProvider).fetchBoard();
      if (ref.mounted) {
        state = AsyncData<TodayBoardData>(fresh);
      }
    } on Object {
      // Keep the existing board data on screen during a transient background failure.
    }
  }

  /// Pull-to-refresh handler: keeps current items visible while awaiting fresh data.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref.read(todayRepositoryProvider).fetchBoard();
      if (ref.mounted) {
        state = AsyncData<TodayBoardData>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<TodayBoardData>(error, stackTrace);
      }
    }
  }

  /// Explicit Retry from the error view.
  Future<void> retry() async {
    state = const AsyncLoading<TodayBoardData>();
    final next = await AsyncValue.guard(
      () => ref.read(todayRepositoryProvider).fetchBoard(),
    );
    if (ref.mounted) {
      state = next;
    }
  }
}
