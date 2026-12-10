import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'campaigns_repository.dart';

/// Debounce window for re-counting audience while typing PIN codes or inactive days.
final campaignAudienceDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 250),
);

final campaignsHistoryProvider =
    AsyncNotifierProvider.autoDispose<
      CampaignsHistoryNotifier,
      List<CampaignDto>
    >(CampaignsHistoryNotifier.new);

class CampaignsHistoryNotifier extends AsyncNotifier<List<CampaignDto>> {
  @override
  Future<List<CampaignDto>> build() async {
    return ref.watch(campaignsRepositoryProvider).fetchHistory();
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref.read(campaignsRepositoryProvider).fetchHistory();
      if (ref.mounted) {
        state = AsyncData<List<CampaignDto>>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<List<CampaignDto>>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<List<CampaignDto>>();
    final next = await AsyncValue.guard(
      () => ref.read(campaignsRepositoryProvider).fetchHistory(),
    );
    if (ref.mounted) {
      state = next;
    }
  }
}
