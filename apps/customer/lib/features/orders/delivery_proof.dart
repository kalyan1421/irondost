import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'care_note_view.dart';

/// "Delivery photo · 7:42 PM" (the day too when it was not today).
String deliveryPhotoHeadline(OrderDeliveryDto delivery, {DateTime? now}) {
  final at = delivery.photos.first.takenAt;
  final when = istDateTimeLabel(at);
  final time = isTodayIst(at, now: now) ? when.split(', ').last : when;
  return appStrings.deliveryPhotoHeadline(delivery.photos.length, time);
}

/// The photo the delivery partner took at the handover, on a delivered order ([OrderDto.delivery]). Each photo opens
/// full size on tap. Nothing for orders delivered by staff or before photos were required.
class DeliveryProof extends StatelessWidget {
  const DeliveryProof({super.key, required this.delivery});

  final OrderDeliveryDto delivery;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final photos = delivery.photos;
    return IdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(LucideIcons.camera, size: IdSize.iconMd, color: c.success),
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              Expanded(child: Semantics(header: true, child: Text(deliveryPhotoHeadline(delivery), style: t.title))),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Text(context.l10n.deliveryPhotoHint, style: t.body.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s3),
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: IdSpace.s2),
              itemBuilder: (_, i) =>
                  PhotoThumbnail(url: photos[i].url, label: context.l10n.deliveryPhotoLabel(i + 1, photos.length)),
            ),
          ),
        ],
      ),
    );
  }
}
