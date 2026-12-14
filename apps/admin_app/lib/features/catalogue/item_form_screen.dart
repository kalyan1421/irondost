import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import 'catalogue_repository.dart';

/// Full-screen Add / Edit Catalogue Item form (`/more/catalogue`).
class ItemFormScreen extends ConsumerStatefulWidget {
  const ItemFormScreen({
    super.key,
    required this.categories,
    this.initialCategoryId,
    this.existing,
    this.nextSortOrder = 0,
  });

  final List<CatalogCategoryDto> categories;
  final String? initialCategoryId;
  final CatalogItemDto? existing;
  final int nextSortOrder;

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen> {
  late String? _categoryId;
  late ItemUnit _unit;
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _offerPriceController;
  late final TextEditingController _sortController;
  late String _imageUrl;
  late bool _isActive;

  bool _submitted = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _categoryId =
        existing?.categoryId ??
        widget.initialCategoryId ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : null);
    _unit = existing?.unit == ItemUnit.$unknown
        ? ItemUnit.piece
        : (existing?.unit ?? ItemUnit.piece);
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _priceController = TextEditingController(
      text: existing != null ? formatPaiseForInput(existing.pricePaise) : '',
    );
    _offerPriceController = TextEditingController(
      text: existing?.offerPricePaise != null
          ? formatPaiseForInput(existing!.offerPricePaise!)
          : '',
    );
    _sortController = TextEditingController(
      text: (existing?.sortOrder.toInt() ?? widget.nextSortOrder).toString(),
    );
    _imageUrl = existing?.imageUrl ?? '';
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _offerPriceController.dispose();
    _sortController.dispose();
    super.dispose();
  }

  String? _categoryError(AppLocalizations l10n) {
    if (_categoryId == null || _categoryId!.isEmpty) {
      return l10n.catalogueItemCategoryError;
    }
    return null;
  }

  String? _nameError(AppLocalizations l10n) {
    final trimmed = _nameController.text.trim();
    if (trimmed.length < 2 || trimmed.length > 80) {
      return l10n.catalogueItemNameError;
    }
    return null;
  }

  String? _descriptionError(AppLocalizations l10n) {
    if (_descriptionController.text.trim().length > 300) {
      return l10n.catalogueItemDescriptionError;
    }
    return null;
  }

  String? _priceError(AppLocalizations l10n) {
    final paise = parseRupeesToPaise(_priceController.text);
    if (paise == null || paise < 1) {
      return l10n.catalogueItemPriceError;
    }
    return null;
  }

  String? _offerPriceError(AppLocalizations l10n) {
    final raw = _offerPriceController.text.trim();
    if (raw.isEmpty) return null;
    final offerPaise = parseRupeesToPaise(raw);
    final regularPaise = parseRupeesToPaise(_priceController.text);
    if (offerPaise == null || offerPaise < 1) {
      return l10n.catalogueItemOfferPriceError;
    }
    if (regularPaise != null && offerPaise >= regularPaise) {
      return l10n.catalogueItemOfferPriceError;
    }
    return null;
  }

  String? _imageError(AppLocalizations l10n) {
    final trimmed = _imageUrl.trim();
    if (trimmed.isNotEmpty && !isValidAdminImageUrl(trimmed)) {
      return l10n.storefrontImageInvalidUrlError;
    }
    return null;
  }

  String? _sortError(AppLocalizations l10n) {
    final parsed = parseWholeNumber(_sortController.text);
    if (parsed == null || parsed < 0) {
      return l10n.catalogueCategorySortError;
    }
    return null;
  }

  String _unitLabel(ItemUnit unit, AppLocalizations l10n) {
    return switch (unit) {
      ItemUnit.piece || ItemUnit.$unknown => l10n.catalogueUnitPieceLabel,
      ItemUnit.pair => l10n.catalogueUnitPairLabel,
      ItemUnit.valueSet => l10n.catalogueUnitSetLabel,
      ItemUnit.kg => l10n.catalogueUnitKgLabel,
    };
  }

  Future<void> _handleSave() async {
    final l10n = context.l10n;
    setState(() => _submitted = true);

    if (_isUploadingImage ||
        _categoryError(l10n) != null ||
        _nameError(l10n) != null ||
        _descriptionError(l10n) != null ||
        _priceError(l10n) != null ||
        _offerPriceError(l10n) != null ||
        _imageError(l10n) != null ||
        _sortError(l10n) != null) {
      return;
    }

    final categoryId = _categoryId!;
    final name = _nameController.text.trim();
    final descriptionText = _descriptionController.text.trim();
    final description = descriptionText.isEmpty ? null : descriptionText;
    final pricePaise = parseRupeesToPaise(_priceController.text)!;
    final offerRaw = _offerPriceController.text.trim();
    final offerPricePaise = offerRaw.isEmpty
        ? null
        : parseRupeesToPaise(offerRaw);
    final image = _imageUrl.trim().isEmpty ? null : _imageUrl.trim();
    final sortOrder = parseWholeNumber(_sortController.text)!;
    final effectivePrice = formatRupees(offerPricePaise ?? pricePaise);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.catalogueConfirmSaveItemTitle),
        content: Text(l10n.catalogueConfirmSaveItemBody(name, effectivePrice)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('catalogue-confirm-action-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.catalogueConfirmUpdateButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(catalogueRepositoryProvider);
      if (widget.existing == null) {
        await repo.createItem(
          CreateItemDto(
            categoryId: categoryId,
            name: name,
            description: description,
            unit: _unit,
            pricePaise: pricePaise,
            offerPricePaise: offerPricePaise,
            imageUrl: image,
            sortOrder: sortOrder,
            isActive: _isActive,
          ),
        );
      } else {
        await repo.updateItem(
          id: widget.existing!.id,
          categoryId: categoryId,
          name: name,
          description: description,
          unit: _unit,
          pricePaise: pricePaise,
          offerPricePaise: offerPricePaise,
          imageUrl: image,
          sortOrder: sortOrder,
          isActive: _isActive,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.text;
    final isEdit = widget.existing != null;
    const units = <ItemUnit>[
      ItemUnit.piece,
      ItemUnit.pair,
      ItemUnit.valueSet,
      ItemUnit.kg,
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          isEdit ? l10n.catalogueItemEditTitle : l10n.catalogueItemNewTitle,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s3,
          IdSpace.s4,
          IdSpace.s8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IdCard(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    key: const ValueKey<String>('item-category-dropdown'),
                    initialValue: _categoryId,
                    items: [
                      for (final cat in widget.categories)
                        DropdownMenuItem<String>(
                          value: cat.id,
                          child: Text(cat.name),
                        ),
                    ],
                    onChanged: (next) => setState(() => _categoryId = next),
                    decoration: InputDecoration(
                      labelText: l10n.catalogueItemCategoryLabel,
                      errorText: _submitted ? _categoryError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('item-name-input'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueItemNameLabel,
                      hintText: l10n.catalogueItemNameHint,
                      errorText: _submitted ? _nameError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('item-description-input'),
                    controller: _descriptionController,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueItemDescriptionLabel,
                      hintText: l10n.catalogueItemDescriptionHint,
                      errorText: _submitted ? _descriptionError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  Text(l10n.catalogueItemUnitHeading, style: t.label),
                  const SizedBox(height: IdSpace.s2),
                  Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s2,
                    children: [
                      for (final unit in units)
                        ChoiceChip(
                          key: ValueKey<String>('item-unit-${unit.toJson()}'),
                          label: Text(_unitLabel(unit, l10n)),
                          selected: _unit == unit,
                          onSelected: (_) => setState(() => _unit = unit),
                        ),
                    ],
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('item-price-input'),
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueItemPriceLabel,
                      hintText: l10n.catalogueItemPriceHint,
                      prefixText: '₹ ',
                      errorText: _submitted ? _priceError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('item-offer-price-input'),
                    controller: _offerPriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueItemOfferPriceLabel,
                      hintText: l10n.catalogueItemOfferPriceHint,
                      helperText: l10n.catalogueItemOfferPriceHelper,
                      prefixText: '₹ ',
                      errorText: _submitted ? _offerPriceError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  AdminImageUploadField(
                    keyPrefix: 'item-image',
                    purpose: AdminImagePurpose.catalog,
                    label: l10n.catalogueItemImageLabel,
                    value: _imageUrl,
                    aspectRatio: 1,
                    errorText: _submitted ? _imageError(l10n) : null,
                    onUploadingChanged: (uploading) =>
                        setState(() => _isUploadingImage = uploading),
                    onChanged: (url) => setState(() => _imageUrl = url),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('item-sort-input'),
                    controller: _sortController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueCategorySortLabel,
                      helperText: l10n.catalogueCategorySortHelper,
                      errorText: _submitted ? _sortError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  SwitchListTile(
                    key: const ValueKey<String>('item-active-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.catalogueItemActiveTitle),
                    subtitle: Text(l10n.catalogueItemActiveSubtitle),
                    value: _isActive,
                    onChanged: (next) => setState(() => _isActive = next),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s5),
            FilledButton(
              key: const ValueKey<String>('item-save-button'),
              onPressed: _isSaving || _isUploadingImage
                  ? null
                  : () => unawaited(_handleSave()),
              child: Text(l10n.catalogueItemSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
