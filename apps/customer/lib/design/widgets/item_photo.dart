import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import 'service_art.dart';

/// An item's photo from the price list, cached on disk between launches. While the photo loads it shows a plain
/// surface-soft block: the [ServiceArt] drawing is only a guess from the name (Shorts would flash trousers art), so it
/// appears only when the item has no photo yet or the photo fails to load.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.name,
    this.url,
    this.size = IdSize.thumb,
  });

  static const _fadeDuration = Duration(milliseconds: 150);

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fallback = ColoredBox(
      color: c.primarySoft,
      child: SizedBox.expand(
        child: Center(
          child: ServiceArtImage(ServiceArt.match(name), size: size * 0.8),
        ),
      ),
    );
    final trimmed = url?.trim();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surfaceSoft,
          borderRadius: BorderRadius.circular(IdRadius.sm),
        ),
        child: trimmed == null || trimmed.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: trimmed,
                width: size,
                height: size,
                fit: BoxFit.cover,
                memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                fadeInDuration: _fadeDuration,
                fadeOutDuration: _fadeDuration,
                placeholderFadeInDuration: Duration.zero,
                placeholder: (_, _) => ColoredBox(
                  key: const Key('item-photo-loading'),
                  color: c.surfaceSoft,
                  child: const SizedBox.expand(),
                ),
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
