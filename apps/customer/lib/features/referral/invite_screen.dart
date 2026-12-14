import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/money.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../offers/promo_code.dart';
import 'referral.dart';

/// Account → Invite friends: the customer's code, what it gives (₹50 to the friend, ₹50 back), Share and Copy, and the
/// reward codes earned so far.
class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referral = ref.watch(myReferralProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.inviteScreenTitle, style: context.text.titleLg)),
      body: switch (referral) {
        AsyncValue(:final value?) => _Invite(referral: value),
        AsyncValue(hasError: true, isLoading: false) => StateView(
            icon: LucideIcons.cloudOff,
            title: context.l10n.inviteScreenCouldNotLoad,
            body: context.l10n.commonCheckConnection,
            primary: IdButton(label: context.l10n.commonTryAgain, onPressed: () => ref.invalidate(myReferralProvider)),
          ),
        _ => Center(child: CircularProgressIndicator(semanticsLabel: context.l10n.inviteScreenLoading)),
      },
    );
  }
}

class _Invite extends ConsumerWidget {
  const _Invite({required this.referral});

  final MyReferralDto referral;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final r = referral;
    final give = rupees(r.friendDiscountPaise);
    final get = rupees(r.rewardPaise);
    final l = context.l10n;

    void copy() {
      Clipboard.setData(ClipboardData(text: r.code));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.inviteScreenCodeCopied(r.code))));
    }

    return ListView(
      padding: const EdgeInsets.all(IdSpace.s5),
      children: [
        Semantics(header: true, child: Text.rich(_withMoney(l.inviteScreenHeadline(give, get), [give, get], t.money(t.headline)), style: t.headline)),
        const SizedBox(height: IdSpace.s2),
        Text(
          l.inviteScreenExplainer(give, rupees(r.friendMinOrderPaise), get),
          style: t.bodyLg.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: IdSpace.s5),
        IdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.inviteScreenYourCode, style: t.labelSm.copyWith(color: c.textMuted)),
              const SizedBox(height: IdSpace.s2),
              PromoCodeChip(r.code, onTap: copy),
              const SizedBox(height: IdSpace.s4),
              IdButton(
                label: l.inviteScreenShare,
                icon: LucideIcons.share2,
                expand: true,
                onPressed: () => ref.read(referralSharerProvider)(r.shareText),
              ),
              const SizedBox(height: IdSpace.s2),
              IdButton.outline(label: l.inviteScreenCopyCode, icon: LucideIcons.copy, expand: true, onPressed: copy),
            ],
          ),
        ),
        if (r.joined > 0) ...[
          const SizedBox(height: IdSpace.s5),
          Text(
            l.inviteScreenStats(l.inviteScreenFriends(r.joined.toInt()), l.inviteScreenRewards(r.rewarded.toInt())),
            style: t.body,
          ),
        ],
        if (r.rewards.isNotEmpty) ...[
          const SizedBox(height: IdSpace.s5),
          Semantics(header: true, child: Text(l.inviteScreenRewardCodes, style: t.title)),
          const SizedBox(height: IdSpace.s3),
          for (final reward in r.rewards) ...[
            _RewardRow(reward: reward),
            const SizedBox(height: IdSpace.s3),
          ],
        ],
        const SizedBox(height: IdSpace.s5),
        Text(
          l.inviteScreenFinePrint,
          style: t.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.reward});

  final ReferralRewardDto reward;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final used = reward.usedAt != null;
    final expired = !used && reward.validTo.isBefore(DateTime.now());
    final l = context.l10n;
    final status = used
        ? l.inviteScreenUsed
        : expired
            ? l.inviteScreenExpired
            : l.inviteScreenRewardStatus(rupees(reward.discountPaise), istDayLabel(reward.validTo));
    return IdCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reward.code, style: t.orderId),
                Text(status, style: t.caption.copyWith(color: context.colors.textMuted)),
              ],
            ),
          ),
          if (!used && !expired)
            IconButton(
              tooltip: l.inviteScreenCopyRewardCode(reward.code),
              icon: const Icon(LucideIcons.copy),
              onPressed: () => copyPromoCode(context, reward.code),
            ),
        ],
      ),
    );
  }
}

/// [text] with every amount in [amounts] set in [money].
TextSpan _withMoney(String text, List<String> amounts, TextStyle money) {
  final pattern = RegExp(amounts.toSet().map(RegExp.escape).join('|'));
  final spans = <TextSpan>[];
  var at = 0;
  for (final m in pattern.allMatches(text)) {
    if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
    spans.add(TextSpan(text: m[0], style: money));
    at = m.end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return TextSpan(children: spans);
}
