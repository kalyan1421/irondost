import '../../core/quantities.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_notice.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../referral/referral.dart';
import 'quote.dart';

/// The server's bill for a basket: items, discount, travel charge and what to pay. Dimmed while a new
/// quote loads, a skeleton before the first one.
class QuoteBill extends StatelessWidget {
  const QuoteBill({
    super.key,
    required this.quote,
    required this.loading,
    required this.pieces,
    this.referralCode,
    this.referralRejection,
  });

  final QuoteDto? quote;
  final bool loading;
  final int pieces;

  /// The friend's code sent with the quote, if any: the bill says whether it applied.
  final String? referralCode;

  /// Why a friend's code was dropped earlier in this visit, if it was.
  final QuoteDtoReferralError? referralRejection;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final q = quote;
    final figures = [const FontFeature.tabularFigures()];

    Widget row(
      String label,
      String value, {
      Color? color,
      FontWeight? weight,
    }) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: t.bodyLg.copyWith(color: color, fontWeight: weight),
          ),
        ),
        const SizedBox(width: IdSpace.s3),
        Text(
          value,
          style: t.bodyLg.copyWith(
            color: color,
            fontWeight: weight,
            fontFeatures: figures,
          ),
        ),
      ],
    );

    if (q == null) {
      // First price still on its way.
      return IdCard(
        child: Semantics(
          label: context.l10n.quoteBillWorkingOut,
          child: ExcludeSemantics(
            child: Column(
              children: [
                for (final w in [140.0, 120.0, 160.0]) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: w,
                      height: 16,
                      decoration: BoxDecoration(
                        color: c.surfaceSoft,
                        borderRadius: BorderRadius.circular(IdRadius.sm),
                      ),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return AnimatedOpacity(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      opacity: loading ? 0.5 : 1,
      child: IdCard(
        child: Semantics(
          label: context.l10n.quoteBillSemantics(rupees(q.totalPaise)),
          child: Column(
            children: [
              row(q.lines.every((l) => l.unit == ItemUnit.piece) ? context.l10n.quoteBillItemsCount(pieces) : context.l10n.quoteBillItems, rupees(q.subtotalPaise)),
              if (q.lines.any((l) => l.unit != ItemUnit.piece)) Text(quantitySummary(q.lines.map((l) => (l.unit, l.quantity))), style: t.caption),
              if (q.discountPaise > 0) ...[
                const SizedBox(height: 10),
                row(
                  q.referralApplied ? context.l10n.quoteBillFriendCodeApplied : (q.promoCode ?? context.l10n.quoteBillDiscount),
                  '−${rupees(q.discountPaise)}',
                  color: c.success,
                  weight: FontWeight.w600,
                ),
              ],
              const SizedBox(height: 10),
              row(
                context.l10n.quoteBillTravelCharge,
                travelChargeLabel(q.deliveryFeePaise),
                color: c.textMuted,
              ),
              if (q.expressFeePaise > 0) ...[
                const SizedBox(height: 10),
                row(context.l10n.quoteBillExpressCharge, rupees(q.expressFeePaise), color: c.textMuted),
              ],
              const SizedBox(height: IdSpace.s3),
              Container(
                padding: const EdgeInsets.only(top: IdSpace.s3),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderStrong)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: Text(context.l10n.quoteBillToPay, style: t.titleLg)),
                    Text(
                      rupees(q.totalPaise),
                      style: t.titleLg.copyWith(fontFeatures: figures),
                    ),
                  ],
                ),
              ),
              if (referralNote(q, referralCode, rejection: referralRejection) case final note?) ...[
                const SizedBox(height: IdSpace.s3),
                Semantics(
                  liveRegion: true,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(note, style: t.caption.copyWith(color: c.textMuted)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A line under the bill about the friend's code when it did not take ₹50 off: why not (also for a code dropped as
/// [rejection]), or what it needs. Null when no code was sent, it applied, or any promo code was typed (the server
/// then drops the friend's code).
String? referralNote(QuoteDto q, String? referralCode, {QuoteDtoReferralError? rejection}) {
  if (q.promoCode != null || promoErrorText(q.promoError) != null) return null;
  if (referralCode == null) return referralErrorText(rejection);
  if (q.referralApplied) return null;
  if (referralErrorText(q.referralError) case final error?) return error;
  return appStrings.quoteBillReferralNote;
}

/// The total could not be worked out (no connection, say), with Try again. Shown on the basket and at checkout.
class QuoteFailureCard extends StatelessWidget {
  const QuoteFailureCard({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => IdCard(
        child: IdNotice(
          icon: LucideIcons.circleAlert,
          iconColor: context.colors.danger,
          text: context.l10n.basketScreenQuoteFailed,
          actionLabel: context.l10n.commonTryAgain,
          onAction: onRetry,
        ),
      );
}
