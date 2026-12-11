import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../catalogue/catalogue.dart';
import '../home/how_it_works.dart';
import '../schedule/schedule.dart';
import '../startup/startup.dart';
import '../support/support.dart';
import 'legal_content.dart';

/// "Help and support": WhatsApp, call or email, the questions people ask most, and the policies.
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final support = Support.of(ref);
    final hours =
        (ref.watch(startupProvider).value?.config.minTurnaroundHours ?? 20)
            .toInt();

    // Each service's own time once the price list is in (ironing is quicker than dry cleaning); until then, the
    // shortest time the shop offers.
    final turnaround = turnaroundNote(ref.watch(servicesProvider).value ?? const []);

    final l10n = context.l10n;
    final faqs = [
      (l10n.helpFaqReturnQ, turnaround == null ? l10n.helpFaqReturnA(hours) : l10n.helpFaqReturnByService(turnaround)),
      (l10n.helpFaqChangeQ, l10n.helpFaqChangeA),
      (l10n.helpFaqDamageQ, l10n.helpFaqDamageA),
      (l10n.helpFaqRefundQ, l10n.helpFaqRefundA),
    ];

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: IdSpace.s3),
      child: Semantics(
        header: true,
        child: Text(text, style: t.labelSm.copyWith(color: c.textMuted)),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.account),
        ),
        title: Text(l10n.helpTitle, style: t.titleLg),
      ),
      body: ListView(
        padding: const EdgeInsets.all(IdSpace.s5),
        children: [
          heading(l10n.helpTalkToUs),
          IdListGroup(
            children: [
              _ContactRow(
                icon: LucideIcons.messageCircle,
                title: l10n.helpWhatsapp,
                detail: l10n.helpWhatsappDetail,
                onTap: () => Support.whatsapp(
                  support.phone,
                  context: context,
                  fallback: support,
                ),
              ),
              _ContactRow(
                icon: LucideIcons.phone,
                title: l10n.helpCallUs,
                detail: IndianPhone.display(support.phone),
                onTap: () => Support.dial(
                  support.phone,
                  context: context,
                  fallback: support,
                ),
              ),
              if (support.email != null)
                _ContactRow(
                  icon: LucideIcons.mail,
                  title: l10n.helpEmailUs,
                  detail: support.email!,
                  onTap: () => Support.mail(
                    support.email!,
                    context: context,
                    fallback: support,
                  ),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s5),
          heading(l10n.helpCommonQuestions),
          IdListGroup(
            children: [
              for (final (i, (q, a)) in faqs.indexed)
                _Faq(question: q, answer: a, initiallyOpen: i == 0),
            ],
          ),
          const SizedBox(height: IdSpace.s5),
          IdListGroup(
            children: [
              IdListRow(
                icon: LucideIcons.info,
                label: l10n.helpHowItWorks,
                onTap: () => showHowItWorks(context, ref),
              ),
              IdListRow(
                icon: LegalDoc.cancellation.icon,
                label: l10n.helpCancellation,
                onTap: () =>
                    context.push(Routes.legal(LegalDoc.cancellation.slug)),
              ),
              IdListRow(
                icon: LegalDoc.terms.icon,
                label: l10n.legalContentTerms,
                onTap: () => context.push(Routes.legal(LegalDoc.terms.slug)),
              ),
              IdListRow(
                icon: LegalDoc.privacy.icon,
                label: l10n.legalContentPrivacy,
                onTap: () => context.push(Routes.legal(LegalDoc.privacy.slug)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s4,
              vertical: IdSpace.s3,
            ),
            child: Row(
              children: [
                // The same icon tile as IdListRow, so both groups line up.
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(IdRadius.lg),
                  ),
                  child: Icon(icon, size: IdSize.iconMd - 2, color: c.primary),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.title),
                      Text(detail, style: t.body.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: IdSize.iconSm,
                  color: c.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A question that opens to its answer.
class _Faq extends StatefulWidget {
  const _Faq({
    required this.question,
    required this.answer,
    required this.initiallyOpen,
  });

  final String question;
  final String answer;
  final bool initiallyOpen;

  @override
  State<_Faq> createState() => _FaqState();
}

class _FaqState extends State<_Faq> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      container: true,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s4,
              vertical: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        expanded: _open,
                        child: Text(widget.question, style: t.title),
                      ),
                    ),
                    const SizedBox(width: IdSpace.s2),
                    Icon(
                      _open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                      size: IdSize.iconMd,
                      color: c.textMuted,
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  alignment: Alignment.topCenter,
                  child: _open
                      ? Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            widget.answer,
                            style: t.body.copyWith(color: c.textMuted),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
