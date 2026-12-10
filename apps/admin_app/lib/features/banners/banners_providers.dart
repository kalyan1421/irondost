import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'banners_repository.dart';

final bannersListProvider =
    AsyncNotifierProvider.autoDispose<BannersListNotifier, List<BannerDto>>(
      BannersListNotifier.new,
    );

class BannersListNotifier extends AsyncNotifier<List<BannerDto>> {
  @override
  Future<List<BannerDto>> build() async {
    return ref.watch(bannersRepositoryProvider).fetchBanners();
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref.read(bannersRepositoryProvider).fetchBanners();
      if (ref.mounted) {
        state = AsyncData<List<BannerDto>>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<List<BannerDto>>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<List<BannerDto>>();
    final next = await AsyncValue.guard(
      () => ref.read(bannersRepositoryProvider).fetchBanners(),
    );
    if (ref.mounted) {
      state = next;
    }
  }
}
