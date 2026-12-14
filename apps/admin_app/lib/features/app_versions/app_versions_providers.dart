import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/export.dart';
import 'app_versions_repository.dart';

typedef AppVersionQuery = ({ClientApp app, DevicePlatform platform});

/// Loads and upserts the [AppVersionDto] for a single `(app, platform)` pair.
class AppVersionNotifier extends AsyncNotifier<AppVersionDto?> {
  AppVersionNotifier(this.query);

  final AppVersionQuery query;

  @override
  Future<AppVersionDto?> build() {
    return ref
        .watch(appVersionsRepositoryProvider)
        .fetchAppVersion(app: query.app, platform: query.platform);
  }

  Future<void> refresh() async {
    try {
      final fresh = await ref
          .read(appVersionsRepositoryProvider)
          .fetchAppVersion(app: query.app, platform: query.platform);
      if (!ref.mounted) return;
      state = AsyncData<AppVersionDto?>(fresh);
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) return;
      if (!state.hasValue) {
        state = AsyncError<AppVersionDto?>(error, stackTrace);
      }
      rethrow;
    }
  }

  Future<AppVersionDto> save(UpsertAppVersionDto body) async {
    final saved = await ref
        .read(appVersionsRepositoryProvider)
        .upsertAppVersion(body);
    if (ref.mounted) {
      state = AsyncData<AppVersionDto?>(saved);
    }
    return saved;
  }
}

final appVersionProvider = AsyncNotifierProvider.autoDispose
    .family<AppVersionNotifier, AppVersionDto?, AppVersionQuery>(
      AppVersionNotifier.new,
    );
