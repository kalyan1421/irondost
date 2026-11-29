import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';

/// Account → Language: English or తెలుగు. The choice is saved on the phone; until one is made the app follows the
/// phone's language.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final current = Localizations.localeOf(context).languageCode;

    Widget option(Locale locale, String label) {
      final selected = current == locale.languageCode;
      return Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: IdListRow(
          icon: selected ? LucideIcons.circleCheck : LucideIcons.circle,
          label: label,
          onTap: () => ref.read(localeProvider.notifier).choose(locale),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.languageTitle, style: t.titleLg)),
      body: ListView(
        padding: const EdgeInsets.all(IdSpace.s5),
        children: [
          Text(l10n.languageIntro, style: t.body.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s4),
          IdListGroup(
            children: [
              option(supportedAppLocales[0], l10n.languageEnglish),
              option(supportedAppLocales[1], l10n.languageTelugu),
            ],
          ),
        ],
      ),
    );
  }
}
