import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import '../promotions/promotions_models.dart';
import 'banners_repository.dart';

/// Full-screen Add / Edit Banner form (`/more/banners`).
class BannerFormScreen extends ConsumerStatefulWidget {
  const BannerFormScreen({super.key, this.existing, this.nextSortOrder = 0});

  final BannerDto? existing;
  final int nextSortOrder;

  @override
  ConsumerState<BannerFormScreen> createState() => _BannerFormScreenState();
}

class _BannerFormScreenState extends ConsumerState<BannerFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _linkController;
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
    _titleController = TextEditingController(text: existing?.title ?? '');
    _linkController = TextEditingController(text: existing?.linkUrl ?? '');
    _sortController = TextEditingController(
      text: (existing?.sortOrder.toInt() ?? widget.nextSortOrder).toString(),
    );
    _imageUrl = existing?.imageUrl ?? '';
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _linkController.dispose();
    _sortController.dispose();
    super.dispose();
  }

  String? _imageError(AppLocalizations l10n) {
    final trimmed = _imageUrl.trim();
    if (trimmed.isEmpty) {
      return l10n.storefrontImageRequiredError;
    }
    if (!isValidAdminImageUrl(trimmed)) {
      return l10n.storefrontImageInvalidUrlError;
    }
    return null;
  }

  String? _titleError(AppLocalizations l10n) {
    if (_titleController.text.trim().length > 120) {
      return l10n.bannerTitleError;
    }
    return null;
  }

  String? _linkError(AppLocalizations l10n) {
    if (!isValidOptionalBannerLink(_linkController.text)) {
      return l10n.bannerLinkError;
    }
    return null;
  }

  String? _sortError(AppLocalizations l10n) {
    final parsed = parseWholeNumber(_sortController.text);
    if (parsed == null || parsed < 0) {
      return l10n.bannerSortError;
    }
    return null;
  }

  Future<void> _handleSave() async {
    final l10n = context.l10n;
    setState(() => _submitted = true);

    if (_isUploadingImage ||
        _imageError(l10n) != null ||
        _titleError(l10n) != null ||
        _linkError(l10n) != null ||
        _sortError(l10n) != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bannerConfirmSaveTitle),
        content: Text(l10n.bannerConfirmSaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('banners-confirm-action-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.bannerConfirmActionButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final imageUrl = _imageUrl.trim();
    final titleText = _titleController.text.trim();
    final title = titleText.isEmpty ? null : titleText;
    final linkText = _linkController.text.trim();
    final linkUrl = linkText.isEmpty ? null : linkText;
    final sortOrder = parseWholeNumber(_sortController.text)!;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(bannersRepositoryProvider);
      if (widget.existing == null) {
        await repo.createBanner(
          CreateBannerDto(
            imageUrl: imageUrl,
            title: title,
            linkUrl: linkUrl,
            sortOrder: sortOrder,
            isActive: _isActive,
          ),
        );
      } else {
        await repo.updateBanner(
          id: widget.existing!.id,
          imageUrl: imageUrl,
          title: title,
          linkUrl: linkUrl,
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
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(isEdit ? l10n.bannerEditTitle : l10n.bannerNewTitle),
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
                  AdminImageUploadField(
                    keyPrefix: 'banner-image',
                    purpose: AdminImagePurpose.banner,
                    label: l10n.bannerImageLabel,
                    value: _imageUrl,
                    aspectRatio: 16 / 9,
                    errorText: _submitted ? _imageError(l10n) : null,
                    onUploadingChanged: (uploading) =>
                        setState(() => _isUploadingImage = uploading),
                    onChanged: (url) => setState(() => _imageUrl = url),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('banner-title-input'),
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.bannerTitleLabel,
                      hintText: l10n.bannerTitleHint,
                      errorText: _submitted ? _titleError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('banner-link-input'),
                    controller: _linkController,
                    autocorrect: false,
                    keyboardType: TextInputType.url,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.bannerLinkLabel,
                      hintText: l10n.bannerLinkHint,
                      helperText: l10n.bannerLinkHelper,
                      errorText: _submitted ? _linkError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('banner-sort-input'),
                    controller: _sortController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.bannerSortLabel,
                      helperText: l10n.bannerSortHelper,
                      errorText: _submitted ? _sortError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  SwitchListTile(
                    key: const ValueKey<String>('banner-active-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.bannerActiveTitle),
                    subtitle: Text(l10n.bannerActiveSubtitle),
                    value: _isActive,
                    onChanged: (next) => setState(() => _isActive = next),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s5),
            FilledButton(
              key: const ValueKey<String>('banner-save-button'),
              onPressed: _isSaving || _isUploadingImage
                  ? null
                  : () => unawaited(_handleSave()),
              child: Text(l10n.bannerSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
