import 'package:flutter/material.dart';

import '../theme.dart';
import 'service_art.dart';

/// An item's photo from the price list, falling back to its [ServiceArt] drawing while loading, on error, or when the
/// item has no photo yet.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.name,
    this.url,
    this.size = IdSize.thumb,
  });

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fallback = Center(
      child: ServiceArtImage(ServiceArt.match(name), size: size * 0.8),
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
            : Image.network(
                trimmed,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : fallback,
              ),
      ),
    );
  }
}
