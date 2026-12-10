import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/env.dart';
import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import 'photo_picker.dart';

/// Backend upload bucket purpose accepted by `POST /v1/admin/uploads/images`.
enum AdminImagePurpose {
  catalog('catalog'),
  promotion('promotion'),
  banner('banner');

  const AdminImagePurpose(this.wireValue);

  final String wireValue;
}

const Set<String> _allowedExtensions = <String>{
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'avif',
};

/// Resolves relative `/uploads/...` image URLs against [AppEnv.apiBaseUrl] for display.
String resolveAdminImageUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.startsWith('/')) {
    final base = AppEnv.apiBaseUrl.endsWith('/')
        ? AppEnv.apiBaseUrl.substring(0, AppEnv.apiBaseUrl.length - 1)
        : AppEnv.apiBaseUrl;
    return '$base$trimmed';
  }
  return trimmed;
}

/// Shared single-image picker, multipart uploader (`POST /v1/admin/uploads/images`), preview,
/// and optional `https://` link input used across Catalogue, Promotions, Banners, and Campaigns.
///
/// Uses [dioProvider] directly for multipart `FormData` upload (the one allowed generated-client
/// exception because the generated Retrofit method requires a `dart:io File` and exposes no
/// progress or cancellation).
class AdminImageUploadField extends ConsumerStatefulWidget {
  const AdminImageUploadField({
    super.key,
    required this.keyPrefix,
    required this.purpose,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onUploadingChanged,
    this.helperText,
    this.errorText,
    this.aspectRatio = 16 / 9,
  });

  final String keyPrefix;
  final AdminImagePurpose purpose;
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final ValueChanged<bool>? onUploadingChanged;
  final String? helperText;
  final String? errorText;
  final double aspectRatio;

  @override
  ConsumerState<AdminImageUploadField> createState() =>
      _AdminImageUploadFieldState();
}

class _AdminImageUploadFieldState extends ConsumerState<AdminImageUploadField> {
  final TextEditingController _linkController = TextEditingController();
  CancelToken? _cancelToken;
  Uint8List? _localBytes;
  String? _uploadedUrlForLocalBytes;
  bool _isUploading = false;
  double? _progress;
  bool _showLinkField = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _linkController.text = widget.value;
  }

  @override
  void didUpdateWidget(covariant AdminImageUploadField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      if (_linkController.text != widget.value) {
        _linkController.text = widget.value;
      }
      if (widget.value.trim().isEmpty ||
          (_uploadedUrlForLocalBytes != null &&
              widget.value != _uploadedUrlForLocalBytes)) {
        _localBytes = null;
        _uploadedUrlForLocalBytes = null;
      }
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _linkController.dispose();
    super.dispose();
  }

  void _setUploading(bool next, {double? progress}) {
    _isUploading = next;
    _progress = progress;
    widget.onUploadingChanged?.call(next);
  }

  static bool _isSupportedImage(String name, Uint8List bytes) {
    final dot = name.lastIndexOf('.');
    if (dot >= 0 && dot < name.length - 1) {
      final ext = name.substring(dot + 1).toLowerCase();
      if (_allowedExtensions.contains(ext)) {
        return true;
      }
    }
    // Check magic bytes if filename lacks an extension.
    if (bytes.length >= 4) {
      // JPEG: FF D8 FF
      if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
        return true;
      }
      // PNG: 89 50 4E 47
      if (bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47) {
        return true;
      }
      // GIF: 47 49 46 38
      if (bytes[0] == 0x47 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x38) {
        return true;
      }
      // RIFF....WEBP
      if (bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        return true;
      }
    }
    return false;
  }

  static String _sanitizeFilename(String raw) {
    final leaf = raw.split(RegExp(r'[/\\]')).last.trim();
    final safe = leaf.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return safe.isEmpty ? 'image.jpg' : safe;
  }

  Future<void> _pickAndUpload(PhotoPickSource source) async {
    final l10n = context.l10n;
    setState(() => _localError = null);

    List<PickedPhoto> chosen;
    try {
      chosen = await ref
          .read(photoPickerProvider)
          .pick(source: source, limit: 1);
    } on Object {
      if (!mounted) return;
      setState(() => _localError = l10n.photoPickFailedError);
      return;
    }

    if (!mounted || chosen.isEmpty) return;
    final photo = chosen.first;

    if (photo.bytes.isEmpty || photo.bytes.length > maxPhotoUploadBytes) {
      await deleteTempPhotoFile(photo.localTempPath);
      if (!mounted) return;
      setState(() => _localError = l10n.storefrontImageTooLargeError);
      return;
    }

    if (!_isSupportedImage(photo.name, photo.bytes)) {
      await deleteTempPhotoFile(photo.localTempPath);
      if (!mounted) return;
      setState(() => _localError = l10n.storefrontImageInvalidTypeError);
      return;
    }

    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _localBytes = photo.bytes;
      _uploadedUrlForLocalBytes = null;
      _setUploading(true, progress: 0.0);
    });

    final formData = FormData.fromMap(<String, Object?>{
      'file': MultipartFile.fromBytes(
        photo.bytes,
        filename: _sanitizeFilename(photo.name),
      ),
      'purpose': widget.purpose.wireValue,
    });

    try {
      final response = await ref
          .read(dioProvider)
          .post<Object?>(
            '/v1/admin/uploads/images',
            data: formData,
            cancelToken: token,
            onSendProgress: (sent, total) {
              if (!mounted || _cancelToken != token) return;
              final ratio = total > 0 ? (sent / total).clamp(0.0, 1.0) : null;
              setState(() => _progress = ratio);
            },
          );

      final raw = response.data;
      if (raw is! Map<Object?, Object?>) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
        );
      }
      final json = <String, Object?>{
        for (final entry in raw.entries)
          if (entry.key is String) entry.key as String: entry.value,
      };
      final uploaded = ImageUploadDto.fromJson(json);

      if (!mounted || _cancelToken != token) return;
      setState(() {
        _uploadedUrlForLocalBytes = uploaded.url;
        _showLinkField = false;
        _linkController.text = uploaded.url;
        _setUploading(false);
      });
      widget.onChanged(uploaded.url);
    } on Object catch (error) {
      if (!mounted || _cancelToken != token) return;
      if (error is DioException && error.type == DioExceptionType.cancel) {
        return;
      }
      final currentL10n = context.l10n;
      setState(() {
        _localBytes = null;
        _uploadedUrlForLocalBytes = null;
        _setUploading(false);
        _localError = ApiFailure.from(error).userMessage(currentL10n);
      });
    } finally {
      await deleteTempPhotoFile(photo.localTempPath);
    }
  }

  void _removeImage() {
    _cancelToken?.cancel();
    _cancelToken = null;
    setState(() {
      _localBytes = null;
      _uploadedUrlForLocalBytes = null;
      _localError = null;
      _linkController.clear();
      if (_isUploading) {
        _setUploading(false);
      }
    });
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final trimmedUrl = widget.value.trim();
    final hasValidRemoteUrl = isValidAdminImageUrl(trimmedUrl);
    final hasPreview = _localBytes != null || hasValidRemoteUrl;
    final effectiveError = _localError ?? widget.errorText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: t.label),
        const SizedBox(height: IdSpace.s2),
        if (hasPreview) ...[
          ClipRRect(
            key: ValueKey<String>('${widget.keyPrefix}-preview'),
            borderRadius: BorderRadius.circular(IdRadius.lg),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 200),
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surfaceSoft,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(IdRadius.lg),
              ),
              child: AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_localBytes != null)
                      Image.memory(_localBytes!, fit: BoxFit.cover)
                    else
                      Image.network(
                        resolveAdminImageUrl(trimmedUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: c.textMuted,
                            size: IdSize.iconLg,
                          ),
                        ),
                      ),
                    if (_isUploading)
                      ColoredBox(
                        color: c.scrim,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                value: _progress,
                                color: c.white,
                              ),
                              const SizedBox(height: IdSpace.s2),
                              Text(
                                l10n.storefrontImageUploading,
                                style: t.labelSm.copyWith(color: c.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: IdSpace.s2),
        ],
        Wrap(
          spacing: IdSpace.s2,
          runSpacing: IdSpace.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              key: ValueKey<String>('${widget.keyPrefix}-pick-library'),
              onPressed: _isUploading
                  ? null
                  : () => unawaited(_pickAndUpload(PhotoPickSource.library)),
              icon: const Icon(
                Icons.photo_library_outlined,
                size: IdSize.iconSm,
              ),
              label: Text(
                hasPreview
                    ? l10n.storefrontImageReplaceButton
                    : l10n.storefrontImageChooseButton,
              ),
            ),
            OutlinedButton.icon(
              key: ValueKey<String>('${widget.keyPrefix}-pick-camera'),
              onPressed: _isUploading
                  ? null
                  : () => unawaited(_pickAndUpload(PhotoPickSource.camera)),
              icon: const Icon(
                Icons.photo_camera_outlined,
                size: IdSize.iconSm,
              ),
              label: Text(l10n.storefrontImageCameraButton),
            ),
            if (hasPreview || trimmedUrl.isNotEmpty)
              TextButton.icon(
                key: ValueKey<String>('${widget.keyPrefix}-remove'),
                onPressed: _removeImage,
                style: TextButton.styleFrom(
                  foregroundColor: c.danger,
                  padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
                ),
                icon: const Icon(Icons.delete_outline, size: IdSize.iconSm),
                label: Text(l10n.storefrontImageRemoveButton),
              ),
            TextButton(
              key: ValueKey<String>('${widget.keyPrefix}-toggle-link'),
              onPressed: _isUploading
                  ? null
                  : () => setState(() => _showLinkField = !_showLinkField),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
              ),
              child: Text(
                _showLinkField
                    ? l10n.storefrontImageHideLinkToggle
                    : l10n.storefrontImagePasteLinkToggle,
              ),
            ),
          ],
        ),
        if (_showLinkField) ...[
          const SizedBox(height: IdSpace.s2),
          TextField(
            key: ValueKey<String>('${widget.keyPrefix}-link-input'),
            controller: _linkController,
            keyboardType: TextInputType.url,
            autocorrect: false,
            onChanged: (next) {
              setState(() {
                _localError = null;
                _localBytes = null;
                _uploadedUrlForLocalBytes = null;
              });
              widget.onChanged(next);
            },
            decoration: InputDecoration(
              labelText: l10n.storefrontImageLinkLabel,
              hintText: l10n.storefrontImageLinkHint,
            ),
          ),
        ],
        const SizedBox(height: IdSpace.s1),
        if (effectiveError != null)
          Text(effectiveError, style: t.caption.copyWith(color: c.danger))
        else
          Text(
            widget.helperText ?? l10n.storefrontImageHint,
            style: t.caption.copyWith(color: c.textMuted),
          ),
      ],
    );
  }
}
