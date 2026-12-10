import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

class _PatchBannerDto extends UpdateBannerDto {
  const _PatchBannerDto(this._payload);

  final Map<String, Object?> _payload;

  @override
  Map<String, Object?> toJson() => _payload;
}

/// Repository for `/v1/admin/banners`, strictly using the generated OpenAPI client.
class BannersRepository {
  const BannersRepository(this._api);

  final IronDostAdminApi _api;

  Future<List<BannerDto>> fetchBanners() async {
    final list = await _api.openapi.adminBannersControllerList();
    return List<BannerDto>.of(list)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  Future<BannerDto> createBanner(CreateBannerDto body) {
    return _api.openapi.adminBannersControllerCreate(body: body);
  }

  Future<BannerDto> updateBanner({
    required String id,
    required String imageUrl,
    required String? title,
    required String? linkUrl,
    required int sortOrder,
    required bool isActive,
  }) {
    return _api.openapi.adminBannersControllerUpdate(
      id: id,
      body: _PatchBannerDto(<String, Object?>{
        'imageUrl': imageUrl,
        'title': title,
        'linkUrl': linkUrl,
        'sortOrder': sortOrder,
        'isActive': isActive,
      }),
    );
  }

  /// Sends only `{"isActive": ...}` so `sortOrder` is never reset to 0 on toggle.
  Future<BannerDto> toggleBannerActive({
    required String id,
    required bool isActive,
  }) {
    return _api.openapi.adminBannersControllerUpdate(
      id: id,
      body: _PatchBannerDto(<String, Object?>{'isActive': isActive}),
    );
  }

  Future<void> deleteBanner(String id) {
    return _api.openapi.adminBannersControllerRemove(id: id);
  }
}

final bannersRepositoryProvider = Provider<BannersRepository>((ref) {
  return BannersRepository(ref.watch(adminApiProvider));
});
