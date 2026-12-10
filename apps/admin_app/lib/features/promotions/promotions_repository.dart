import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

class _PatchPromotionDto extends UpdatePromotionDto {
  const _PatchPromotionDto(this._payload);

  final Map<String, Object?> _payload;

  @override
  Map<String, Object?> toJson() => _payload;
}

/// Repository for `/v1/admin/promotions`, strictly using the generated OpenAPI client.
class PromotionsRepository {
  const PromotionsRepository(this._api);

  final IronDostAdminApi _api;

  Future<List<PromotionDto>> fetchPromotions({bool includeRewards = false}) {
    return _api.openapi.adminPromotionsControllerList(
      includeRewards: includeRewards,
    );
  }

  Future<PromotionDto> createPromotion(CreatePromotionDto body) {
    return _api.openapi.adminPromotionsControllerCreate(body: body);
  }

  Future<PromotionDto> updatePromotion({
    required String id,
    required String code,
    required String title,
    required String? description,
    required DiscountType discountType,
    required int discountValue,
    required int minOrderPaise,
    required int? maxDiscountPaise,
    required int? perCustomerLimit,
    required int? maxRedemptions,
    required DateTime validFromUtc,
    required DateTime validToUtc,
    required String? imageUrl,
    required bool isActive,
  }) {
    return _api.openapi.adminPromotionsControllerUpdate(
      id: id,
      body: _PatchPromotionDto(<String, Object?>{
        'code': code,
        'title': title,
        'description': description,
        'discountType': discountType.toJson(),
        'discountValue': discountValue,
        'minOrderPaise': minOrderPaise,
        'maxDiscountPaise': maxDiscountPaise,
        'perCustomerLimit': perCustomerLimit,
        'maxRedemptions': maxRedemptions,
        'validFrom': validFromUtc.toUtc().toIso8601String(),
        'validTo': validToUtc.toUtc().toIso8601String(),
        'imageUrl': imageUrl,
        'isActive': isActive,
      }),
    );
  }

  /// Sends only `{"isActive": ...}` so system referral promotions can be switched on/off.
  Future<PromotionDto> togglePromotionActive({
    required String id,
    required bool isActive,
  }) {
    return _api.openapi.adminPromotionsControllerUpdate(
      id: id,
      body: _PatchPromotionDto(<String, Object?>{'isActive': isActive}),
    );
  }

  Future<DeleteResultDto> deletePromotion(String id) {
    return _api.openapi.adminPromotionsControllerRemove(id: id);
  }
}

final promotionsRepositoryProvider = Provider<PromotionsRepository>((ref) {
  return PromotionsRepository(ref.watch(adminApiProvider));
});
