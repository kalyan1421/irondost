import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import 'care_note_view.dart';

/// "14 pieces", "1 piece".
String intakePieces(num count) => appStrings.intakeReceiptPieces(count.toInt());

/// "Counted at pickup · 14 pieces · 7:42 PM" (the day too when it was not today).
String intakeHeadline(OrderIntakeDto intake, {DateTime? now}) {
  final when = istDateTimeLabel(intake.recordedAt);
  final time = isTodayIst(intake.recordedAt, now: now) ? when.split(', ').last : when;
  return appStrings.intakeReceiptHeadline(intakePieces(intake.count), time);
}

/// What the partner counted when they collected the clothes, with the photos they took. Shown once the count is
/// recorded ([OrderDto.intake]); a count that differs from the booking goes through the price-change flow, not here.
class IntakeReceipt extends StatelessWidget {
  const IntakeReceipt({super.key, required this.intake});

  final OrderIntakeDto intake;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final note = intake.note?.trim() ?? '';
    final photos = intake.photoUrls;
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
                  child: Icon(LucideIcons.clipboardCheck, size: IdSize.iconMd, color: c.success),
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              Expanded(child: Semantics(header: true, child: Text(intakeHeadline(intake), style: t.title))),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s2),
            Text(note, style: t.body.copyWith(color: c.textMuted)),
          ],
          if (photos.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: IdSpace.s2),
                itemBuilder: (_, i) => PhotoThumbnail(url: photos[i], label: context.l10n.intakeReceiptPhotoLabel(i + 1, photos.length)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
