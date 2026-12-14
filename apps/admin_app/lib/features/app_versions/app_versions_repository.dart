import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// Repository for `/v1/app-versions` (`GET` and `PUT`).
class AppVersionsRepository {
  const AppVersionsRepository(this._api);

  final IronDostAdminApi _api;

  /// Fetches the configured [AppVersionDto] for [app] and [platform], or `null` when nothing is configured yet.
  Future<AppVersionDto?> fetchAppVersion({
    required ClientApp app,
    required DevicePlatform platform,
  }) async {
    final Object? raw = await _api.openapi.appVersionsControllerGet(
      app: app,
      platform: platform,
    );
    if (raw is Map<Object?, Object?>) {
      final map = <String, Object?>{
        for (final entry in raw.entries)
          if (entry.key is String) entry.key as String: entry.value,
      };
      final minVer = map['minVersion'];
      if (minVer is String && minVer.trim().isNotEmpty) {
        return AppVersionDto.fromJson(map);
      }
    }
    return null;
  }

  Future<AppVersionDto> upsertAppVersion(UpsertAppVersionDto body) {
    return _api.openapi.appVersionsControllerUpsert(body: body);
  }
}

final Provider<AppVersionsRepository> appVersionsRepositoryProvider =
    Provider<AppVersionsRepository>((ref) {
      return AppVersionsRepository(ref.watch(adminApiProvider));
    });
