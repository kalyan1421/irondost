import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import 'catalogue_providers.dart';
import 'catalogue_repository.dart';

/// Full-screen Add / Edit Category form (`/more/catalogue`).
class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({super.key, this.existing, this.nextSortOrder = 0});

  final CatalogCategoryDto? existing;
  final int nextSortOrder;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _turnaroundController;
  late final TextEditingController _sortController;

  late String _imageUrl;
  late bool _expressAllowed;
  late bool _isActive;
  bool _slugManuallyEdited = false;
  bool _submitted = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _slugController = TextEditingController(text: existing?.slug ?? '');
    _turnaroundController = TextEditingController(
      text: existing?.customTurnaroundHours?.toInt().toString() ?? '',
    );
    _sortController = TextEditingController(
      text: (existing?.sortOrder.toInt() ?? widget.nextSortOrder).toString(),
    );
    _imageUrl = existing?.imageUrl ?? '';
    _expressAllowed = existing?.expressAllowed ?? true;
    _isActive = existing?.isActive ?? true;
    _slugManuallyEdited = existing != null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _turnaroundController.dispose();
    _sortController.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    if (!_slugManuallyEdited) {
      _slugController.text = slugifyCategoryName(value);
    }
    if (_submitted) {
      setState(() {});
    }
  }

  String? _nameError(AppLocalizations l10n) {
    final trimmed = _nameController.text.trim();
    if (trimmed.length < 2 || trimmed.length > 60) {
      return l10n.catalogueCategoryNameError;
    }
    return null;
  }

  String? _slugError(AppLocalizations l10n) {
    final trimmed = _slugController.text.trim();
    if (!isValidCategorySlug(trimmed)) {
      return l10n.catalogueCategorySlugError;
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

  String? _turnaroundError(AppLocalizations l10n) {
    final trimmed = _turnaroundController.text.trim();
    if (trimmed.isEmpty) return null;
    final parsed = parseWholeNumber(trimmed);
    if (parsed == null || parsed < 1 || parsed > 720) {
      return l10n.catalogueCategoryTurnaroundError;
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

  Future<void> _handleSave() async {
    final l10n = context.l10n;
    setState(() => _submitted = true);

    if (_isUploadingImage ||
        _nameError(l10n) != null ||
        _slugError(l10n) != null ||
        _imageError(l10n) != null ||
        _turnaroundError(l10n) != null ||
        _sortError(l10n) != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.catalogueConfirmSaveCategoryTitle),
        content: Text(l10n.catalogueConfirmSaveCategoryBody),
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

    final name = _nameController.text.trim();
    final slug = _slugController.text.trim();
    final image = _imageUrl.trim().isEmpty ? null : _imageUrl.trim();
    final sortOrder = parseWholeNumber(_sortController.text)!;
    final turnaroundText = _turnaroundController.text.trim();
    final turnaroundHours = turnaroundText.isEmpty
        ? null
        : parseWholeNumber(turnaroundText);

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(catalogueRepositoryProvider);
      if (widget.existing == null) {
        await repo.createCategory(
          CreateCategoryDto(
            name: name,
            slug: slug,
            imageUrl: image,
            sortOrder: sortOrder,
            isActive: _isActive,
            turnaroundHours: turnaroundHours,
            expressAllowed: _expressAllowed,
          ),
        );
      } else {
        await repo.updateCategory(
          id: widget.existing!.id,
          name: name,
          slug: slug,
          imageUrl: image,
          sortOrder: sortOrder,
          isActive: _isActive,
          turnaroundHours: turnaroundHours,
          expressAllowed: _expressAllowed,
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
    final defaultTurnaround = ref
        .watch(catalogueDefaultTurnaroundProvider)
        .value;
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          isEdit
              ? l10n.catalogueCategoryEditTitle
              : l10n.catalogueCategoryNewTitle,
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
                  TextField(
                    key: const ValueKey<String>('category-name-input'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: _onNameChanged,
                    decoration: InputDecoration(
                      labelText: l10n.catalogueCategoryNameLabel,
                      hintText: l10n.catalogueCategoryNameHint,
                      errorText: _submitted ? _nameError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('category-slug-input'),
                    controller: _slugController,
                    autocorrect: false,
                    onChanged: (_) {
                      _slugManuallyEdited = true;
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueCategorySlugLabel,
                      hintText: l10n.catalogueCategorySlugHint,
                      helperText: l10n.catalogueCategorySlugHelper,
                      errorText: _submitted ? _slugError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  AdminImageUploadField(
                    keyPrefix: 'category-image',
                    purpose: AdminImagePurpose.catalog,
                    label: l10n.catalogueCategoryImageLabel,
                    value: _imageUrl,
                    aspectRatio: 1,
                    errorText: _submitted ? _imageError(l10n) : null,
                    onUploadingChanged: (uploading) =>
                        setState(() => _isUploadingImage = uploading),
                    onChanged: (url) => setState(() => _imageUrl = url),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('category-turnaround-input'),
                    controller: _turnaroundController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.catalogueCategoryTurnaroundLabel,
                      helperText: defaultTurnaround != null
                          ? l10n.catalogueCategoryTurnaroundDefaultHelper(
                              '$defaultTurnaround',
                            )
                          : l10n.catalogueCategoryTurnaroundFallbackHelper,
                      errorText: _submitted ? _turnaroundError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('category-sort-input'),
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
                    key: const ValueKey<String>('category-express-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.catalogueCategoryExpressTitle),
                    subtitle: Text(l10n.catalogueCategoryExpressSubtitle),
                    value: _expressAllowed,
                    onChanged: (next) => setState(() => _expressAllowed = next),
                  ),
                  SwitchListTile(
                    key: const ValueKey<String>('category-active-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.catalogueCategoryActiveTitle),
                    subtitle: Text(l10n.catalogueCategoryActiveSubtitle),
                    value: _isActive,
                    onChanged: (next) => setState(() => _isActive = next),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s5),
            FilledButton(
              key: const ValueKey<String>('category-save-button'),
              onPressed: _isSaving || _isUploadingImage
                  ? null
                  : () => unawaited(_handleSave()),
              child: Text(l10n.catalogueCategorySaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
