import 'dart:async';

import 'package:flutter/material.dart';

import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'photo_picker.dart';
import 'photo_upload_controller.dart';

/// Shared photo picker + immediate upload strip used by Pickup (`1–5`) and Delivery (`0–3`).
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({
    super.key,
    required this.controller,
    required this.title,
    required this.hint,
    this.extraHint,
    this.enabled = true,
  });

  final PhotoUploadController controller;
  final String title;
  final String hint;
  final String? extraHint;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.items;
        final maxPhotos = controller.maxPhotos;
        final atLimit =
            items.length >= maxPhotos ||
            controller.notice == PhotoNoticeKind.maxCount;

        final String? errorNotice = switch (controller.notice) {
          PhotoNoticeKind.tooLarge => l10n.photoTooLargeError,
          PhotoNoticeKind.pickFailed => l10n.photoPickFailedError,
          _ => null,
        };

        return IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: t.title),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: IdSpace.s2,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceSoft,
                      borderRadius: BorderRadius.circular(IdRadius.full),
                    ),
                    child: Text(
                      l10n.photoCountOfMax(
                        '${controller.uploadedKeys.length}',
                        '$maxPhotos',
                      ),
                      style: t.labelSm.copyWith(color: c.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: IdSpace.s1),
              Text(hint, style: t.caption.copyWith(color: c.textMuted)),
              if (extraHint != null) ...[
                const SizedBox(height: IdSpace.s1),
                Text(
                  extraHint!,
                  style: t.caption.copyWith(color: c.warning),
                ),
              ],
              if (items.isNotEmpty) ...[
                const SizedBox(height: IdSpace.s3),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 360 ? 2 : 3;
                    const spacing = IdSpace.s2;
                    final tileSize =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final (index, item) in items.indexed)
                          SizedBox(
                            width: tileSize,
                            height: tileSize,
                            child: _PhotoTile(
                              index: index,
                              item: item,
                              enabled: enabled,
                              onRetry: () => controller.retry(item.id),
                              onRemove: () => controller.remove(item.id),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
              if (errorNotice != null) ...[
                const SizedBox(height: IdSpace.s2),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    errorNotice,
                    style: t.caption.copyWith(
                      color: c.danger,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              if (atLimit) ...[
                const SizedBox(height: IdSpace.s2),
                Text(
                  l10n.photoMaxCountNotice('$maxPhotos'),
                  key: const ValueKey<String>('photo-limit-notice'),
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ],
              if (controller.remainingSlots > 0) ...[
                const SizedBox(height: IdSpace.s3),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stackButtons =
                        constraints.maxWidth < 310 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.25;
                    final cameraButton = OutlinedButton.icon(
                      key: const ValueKey<String>('photo-add-camera'),
                      onPressed: enabled
                          ? () => unawaited(
                              controller.pickAndUpload(PhotoPickSource.camera),
                            )
                          : null,
                      icon: const Icon(
                        Icons.photo_camera_outlined,
                        size: IdSize.iconMd,
                      ),
                      label: Text(l10n.photoTakeCamera),
                    );
                    final libraryButton = OutlinedButton.icon(
                      key: const ValueKey<String>('photo-add-library'),
                      onPressed: enabled
                          ? () => unawaited(
                              controller.pickAndUpload(PhotoPickSource.library),
                            )
                          : null,
                      icon: const Icon(
                        Icons.photo_library_outlined,
                        size: IdSize.iconMd,
                      ),
                      label: Text(l10n.photoChooseLibrary),
                    );
                    if (stackButtons) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          cameraButton,
                          const SizedBox(height: IdSpace.s2),
                          libraryButton,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: cameraButton),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(child: libraryButton),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.index,
    required this.item,
    required this.enabled,
    required this.onRetry,
    required this.onRemove,
  });

  final int index;
  final PhotoSlotItem item;
  final bool enabled;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final humanNumber = '${index + 1}';

    final Widget thumbnail;
    if (item.bytes != null) {
      thumbnail = Image.memory(
        item.bytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (item.remoteUrl != null && item.remoteUrl!.isNotEmpty) {
      thumbnail = Image.network(
        item.remoteUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => ColoredBox(
          color: c.surfaceSoft,
          child: Icon(
            Icons.image_outlined,
            size: IdSize.iconLg,
            color: c.textMuted,
          ),
        ),
      );
    } else {
      thumbnail = ColoredBox(
        color: c.surfaceSoft,
        child: Icon(
          Icons.image_outlined,
          size: IdSize.iconLg,
          color: c.textMuted,
        ),
      );
    }

    return ClipRRect(
      key: ValueKey<String>('photo-tile-$index'),
      borderRadius: BorderRadius.circular(IdRadius.md),
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.surfaceSoft),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: item.status == PhotoUploadStatus.uploaded ? 1.0 : 0.55,
              child: thumbnail,
            ),
            if (item.status == PhotoUploadStatus.uploading) ...[
              Positioned(
                left: IdSpace.s2,
                right: IdSpace.s2,
                bottom: IdSpace.s2,
                child: Semantics(
                  label: l10n.photoUploading,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(IdRadius.full),
                    child: LinearProgressIndicator(
                      key: ValueKey<String>('photo-progress-$index'),
                      minHeight: 6,
                      value: item.progress,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: _TileActionIconButton(
                  buttonKey: ValueKey<String>('photo-remove-$index'),
                  tooltip: l10n.photoRemoveTooltip(humanNumber),
                  icon: Icons.close,
                  backgroundColor: c.scrim,
                  foregroundColor: c.white,
                  onPressed: enabled ? onRemove : null,
                ),
              ),
            ] else if (item.status == PhotoUploadStatus.failed) ...[
              ColoredBox(
                color: c.dangerSoft.withValues(alpha: 0.92),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: IdSpace.s1,
                        ),
                        child: Text(
                          l10n.photoUploadFailed,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.caption.copyWith(
                            color: c.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      _TileActionIconButton(
                        buttonKey: ValueKey<String>('photo-retry-$index'),
                        tooltip: l10n.photoRetryTooltip(humanNumber),
                        icon: Icons.refresh,
                        backgroundColor: c.surface,
                        foregroundColor: c.danger,
                        onPressed: enabled ? onRetry : null,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: _TileActionIconButton(
                  buttonKey: ValueKey<String>('photo-remove-$index'),
                  tooltip: l10n.photoRemoveTooltip(humanNumber),
                  icon: Icons.close,
                  backgroundColor: c.surface,
                  foregroundColor: c.danger,
                  onPressed: enabled ? onRemove : null,
                ),
              ),
            ] else ...[
              Positioned(
                left: IdSpace.s2,
                bottom: IdSpace.s2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: c.success,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check, size: 14, color: c.white),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: _TileActionIconButton(
                  buttonKey: ValueKey<String>('photo-remove-$index'),
                  tooltip: l10n.photoRemoveTooltip(humanNumber),
                  icon: Icons.close,
                  backgroundColor: c.scrim,
                  foregroundColor: c.white,
                  onPressed: enabled ? onRemove : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Accessible icon button inside a photo tile with a full `>= 48 × 48` pt hit target.
class _TileActionIconButton extends StatelessWidget {
  const _TileActionIconButton({
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final Key buttonKey;
  final String tooltip;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      constraints: const BoxConstraints(
        minWidth: IdSize.touchTarget,
        minHeight: IdSize.touchTarget,
      ),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      icon: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: IdSize.iconSm, color: foregroundColor),
      ),
    );
  }
}
