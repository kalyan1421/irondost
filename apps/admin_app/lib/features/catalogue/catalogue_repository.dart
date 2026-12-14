import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

class _PatchCategoryDto extends UpdateCategoryDto {
  const _PatchCategoryDto(this._payload);

  final Map<String, Object?> _payload;

  @override
  Map<String, Object?> toJson() => _payload;
}

class _PatchItemDto extends UpdateItemDto {
  const _PatchItemDto(this._payload);

  final Map<String, Object?> _payload;

  @override
  Map<String, Object?> toJson() => _payload;
}

/// Repository for `/v1/admin/catalog` categories and items, strictly using the generated OpenAPI client.
class CatalogueRepository {
  const CatalogueRepository(this._api);

  final IronDostAdminApi _api;

  Future<List<CatalogCategoryDto>> fetchCategories() async {
    final raw = await _api.openapi.adminCatalogControllerList();
    final sortedCategories = List<CatalogCategoryDto>.of(raw)
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
      });

    return <CatalogCategoryDto>[
      for (final category in sortedCategories)
        CatalogCategoryDto(
          id: category.id,
          name: category.name,
          slug: category.slug,
          imageUrl: category.imageUrl,
          sortOrder: category.sortOrder,
          isActive: category.isActive,
          turnaroundHours: category.turnaroundHours,
          customTurnaroundHours: category.customTurnaroundHours,
          expressAllowed: category.expressAllowed,
          items: (List<CatalogItemDto>.of(category.items)
            ..sort((a, b) {
              final byOrder = a.sortOrder.compareTo(b.sortOrder);
              return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
            })),
        ),
    ];
  }

  Future<int?> fetchDefaultTurnaroundHours() async {
    try {
      final settings = await _api.openapi.adminControllerGetSettings();
      return settings.minTurnaroundHours.toInt();
    } on Object {
      return null;
    }
  }

  Future<CatalogCategoryDto> createCategory(CreateCategoryDto body) {
    return _api.openapi.adminCatalogControllerCreateCategory(body: body);
  }

  Future<CatalogCategoryDto> updateCategory({
    required String id,
    required String name,
    required String slug,
    required String? imageUrl,
    required int sortOrder,
    required bool isActive,
    required int? turnaroundHours,
    required bool expressAllowed,
  }) {
    return _api.openapi.adminCatalogControllerUpdateCategory(
      id: id,
      body: _PatchCategoryDto(<String, Object?>{
        'name': name,
        'slug': slug,
        'imageUrl': imageUrl,
        'sortOrder': sortOrder,
        'isActive': isActive,
        'turnaroundHours': turnaroundHours,
        'expressAllowed': expressAllowed,
      }),
    );
  }

  Future<void> deleteCategory(String id) {
    return _api.openapi.adminCatalogControllerDeleteCategory(id: id);
  }

  Future<CatalogItemDto> createItem(CreateItemDto body) {
    return _api.openapi.adminCatalogControllerCreateItem(body: body);
  }

  Future<CatalogItemDto> updateItem({
    required String id,
    required String categoryId,
    required String name,
    required String? description,
    required ItemUnit unit,
    required int pricePaise,
    required int? offerPricePaise,
    required String? imageUrl,
    required int sortOrder,
    required bool isActive,
  }) {
    return _api.openapi.adminCatalogControllerUpdateItem(
      id: id,
      body: _PatchItemDto(<String, Object?>{
        'categoryId': categoryId,
        'name': name,
        'description': description,
        'unit': unit.toJson(),
        'pricePaise': pricePaise,
        'offerPricePaise': offerPricePaise,
        'imageUrl': imageUrl,
        'sortOrder': sortOrder,
        'isActive': isActive,
      }),
    );
  }

  /// Toggles only `isActive` on an item without clobbering `unit` or `sortOrder`.
  Future<CatalogItemDto> toggleItemActive({
    required String id,
    required bool isActive,
  }) {
    return _api.openapi.adminCatalogControllerUpdateItem(
      id: id,
      body: _PatchItemDto(<String, Object?>{'isActive': isActive}),
    );
  }

  Future<DeleteResultDto> deleteItem(String id) {
    return _api.openapi.adminCatalogControllerDeleteItem(id: id);
  }
}

final catalogueRepositoryProvider = Provider<CatalogueRepository>((ref) {
  return CatalogueRepository(ref.watch(adminApiProvider));
});
