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
      appBar: AppBar(title: Text('Invite friends', style: context.text.titleLg)),
      body: switch (referral) {
        AsyncValue(:final value?) => _Invite(referral: value),
        AsyncValue(hasError: true, isLoading: false) => StateView(
            icon: LucideIcons.cloudOff,
            title: "Couldn't load your invite",
            body: 'Check your connection and try again.',
            primary: IdButton(label: 'Try again', onPressed: () => ref.invalidate(myReferralProvider)),
          ),
        _ => const Center(child: CircularProgressIndicator(semanticsLabel: 'Loading your invite')),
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

    void copy() {
      Clipboard.setData(ClipboardData(text: r.code));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Code ${r.code} copied')));
    }

    return ListView(
      padding: const EdgeInsets.all(IdSpace.s5),
      children: [
        Semantics(header: true, child: Text('Give $give, get $get', style: t.headline)),
        const SizedBox(height: IdSpace.s2),
        Text(
          'Your friend gets $give off their first order of ${rupees(r.friendMinOrderPaise)} or more. '
          'When that order is delivered, you get a $get code for your next order.',
          style: t.bodyLg.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: IdSpace.s5),
        IdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your code', style: t.labelSm.copyWith(color: c.textMuted)),
              const SizedBox(height: IdSpace.s2),
              PromoCodeChip(r.code, onTap: copy),
              const SizedBox(height: IdSpace.s4),
              IdButton(
                label: 'Share invite',
                icon: LucideIcons.share2,
                expand: true,
                onPressed: () => ref.read(referralSharerProvider)(r.shareText),
              ),
              const SizedBox(height: IdSpace.s2),
              IdButton.outline(label: 'Copy code', icon: LucideIcons.copy, expand: true, onPressed: copy),
            ],
          ),
        ),
        if (r.joined > 0) ...[
          const SizedBox(height: IdSpace.s5),
          Text(
            '${_friends(r.joined)} used your code · ${r.rewarded} ${r.rewarded == 1 ? 'reward' : 'rewards'} earned',
            style: t.body,
          ),
        ],
        if (r.rewards.isNotEmpty) ...[
          const SizedBox(height: IdSpace.s5),
          Semantics(header: true, child: Text('Your reward codes', style: t.title)),
          const SizedBox(height: IdSpace.s3),
          for (final reward in r.rewards) ...[
            _RewardRow(reward: reward),
            const SizedBox(height: IdSpace.s3),
          ],
        ],
        const SizedBox(height: IdSpace.s5),
        Text(
          'One reward per friend, for their first order only. Reward codes are for one order and are not exchangeable for cash.',
          style: t.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }

  static String _friends(num n) => n == 1 ? '1 friend' : '$n friends';
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.reward});

  final ReferralRewardDto reward;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final used = reward.usedAt != null;
    final expired = !used && reward.validTo.isBefore(DateTime.now());
    final status = used
        ? 'Used'
        : expired
            ? 'Expired'
            : '${rupees(reward.discountPaise)} off · use by ${istDayLabel(reward.validTo)}';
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
              tooltip: 'Copy code ${reward.code}',
              icon: const Icon(LucideIcons.copy),
              onPressed: () => copyPromoCode(context, reward.code),
            ),
        ],
      ),
    );
  }
}
