import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'promotions_repository.dart';

final promotionsListProvider = AsyncNotifierProvider.autoDispose
    .family<PromotionsListNotifier, List<PromotionDto>, bool>(
      PromotionsListNotifier.new,
    );

class PromotionsListNotifier extends AsyncNotifier<List<PromotionDto>> {
  PromotionsListNotifier(this.includeRewards);

  final bool includeRewards;

  @override
  Future<List<PromotionDto>> build() async {
    return ref
        .watch(promotionsRepositoryProvider)
        .fetchPromotions(includeRewards: includeRewards);
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(promotionsRepositoryProvider)
          .fetchPromotions(includeRewards: includeRewards);
      if (ref.mounted) {
        state = AsyncData<List<PromotionDto>>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<List<PromotionDto>>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<List<PromotionDto>>();
    final next = await AsyncValue.guard(
      () => ref
          .read(promotionsRepositoryProvider)
          .fetchPromotions(includeRewards: includeRewards),
    );
    if (ref.mounted) {
      state = next;
    }
  }
}
