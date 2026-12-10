import 'package:flutter/material.dart';

import '../../core/storefront_input.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';

/// Live phone lock-screen push notification preview (`9:41`, `IronDost · now`, title, body, optional image).
class CampaignPhonePreview extends StatelessWidget {
  const CampaignPhonePreview({
    super.key,
    required this.title,
    required this.body,
    this.imageUrl,
  });

  final String title;
  final String body;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final trimmedTitle = title.trim();
    final trimmedBody = body.trim();
    final trimmedImage = imageUrl?.trim() ?? '';
    final showImage =
        trimmedImage.isNotEmpty && isValidAdminImageUrl(trimmedImage);

    return Container(
      key: const ValueKey<String>('campaign-phone-preview'),
      padding: const EdgeInsets.all(IdSpace.s4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[c.royalDeeper, c.ink],
        ),
        borderRadius: BorderRadius.circular(IdRadius.card),
        border: Border.all(color: c.borderStrong, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.campaignPreviewClock,
            textAlign: TextAlign.center,
            style: t.display.copyWith(
              color: c.white,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: IdSpace.s4),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.white,
              borderRadius: BorderRadius.circular(IdRadius.tile),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s3,
                    IdSpace.s3,
                    IdSpace.s3,
                    IdSpace.s1,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_outlined,
                        size: IdSize.iconSm,
                        color: c.royal,
                      ),
                      const SizedBox(width: IdSpace.s1),
                      Expanded(
                        child: Text(
                          l10n.campaignPreviewAppLine,
                          style: t.labelSm.copyWith(color: c.royal),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s3,
                    0,
                    IdSpace.s3,
                    IdSpace.s3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trimmedTitle.isEmpty
                            ? l10n.campaignPreviewPlaceholderTitle
                            : trimmedTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.title.copyWith(color: c.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trimmedBody.isEmpty
                            ? l10n.campaignPreviewPlaceholderBody
                            : trimmedBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption.copyWith(color: c.ink),
                      ),
                    ],
                  ),
                ),
                if (showImage)
                  AspectRatio(
                    aspectRatio: 2,
                    child: Image.network(
                      resolveAdminImageUrl(trimmedImage),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: c.mist,
                        child: Center(
                          child: Icon(
                            Icons.image_outlined,
                            color: c.royal,
                            size: IdSize.iconLg,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s5),
        ],
      ),
    );
  }
}
