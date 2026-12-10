import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'catalogue_repository.dart';

final catalogueListProvider =
    AsyncNotifierProvider.autoDispose<
      CatalogueListNotifier,
      List<CatalogCategoryDto>
    >(CatalogueListNotifier.new);

class CatalogueListNotifier extends AsyncNotifier<List<CatalogCategoryDto>> {
  @override
  Future<List<CatalogCategoryDto>> build() async {
    return ref.watch(catalogueRepositoryProvider).fetchCategories();
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(catalogueRepositoryProvider)
          .fetchCategories();
      if (ref.mounted) {
        state = AsyncData<List<CatalogCategoryDto>>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<List<CatalogCategoryDto>>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<List<CatalogCategoryDto>>();
    final next = await AsyncValue.guard(
      () => ref.read(catalogueRepositoryProvider).fetchCategories(),
    );
    if (ref.mounted) {
      state = next;
    }
  }
}

final catalogueDefaultTurnaroundProvider = FutureProvider.autoDispose<int?>((
  ref,
) {
  return ref.watch(catalogueRepositoryProvider).fetchDefaultTurnaroundHours();
});
