import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/features/catalogue/catalogue_states.dart';

import '../helpers.dart';

/// The skeleton's placeholder blocks: every decorated box below [CatalogueLoading] filled with surface-soft.
Iterable<BoxDecoration> _blocks(WidgetTester tester, Color fill) => tester
    .widgetList<Container>(
      find.descendant(of: find.byType(CatalogueLoading), matching: find.byType(Container)),
    )
    .map((c) => c.decoration)
    .whereType<BoxDecoration>()
    .where((d) => d.color == fill);

Widget _loading({bool reduceMotion = false, bool showTabs = true}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: Scaffold(body: CatalogueLoading(showTabs: showTabs)),
  ),
);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'catalogue skeleton: solid surface-soft blocks on a surface card, with a gentle shimmer ($brightness)',
      (tester) async {
        await tester.pumpWidget(themed(_loading(), brightness: brightness));
        await tester.pump(const Duration(milliseconds: 300));
        final c = (brightness == Brightness.light ? IdColors.light : IdColors.dark);

        final blocks = _blocks(tester, c.surfaceSoft).toList();
        expect(blocks, isNotEmpty);
        expect(blocks.every((d) => d.color!.a == 1), isTrue);
        // The rows sit on a surface card, as the loaded price list does, so the blocks never melt into the tinted page.
        expect(
          find.descendant(of: find.byType(CatalogueLoading), matching: find.byKey(const Key('catalogue-skeleton-card'))),
          findsOneWidget,
        );
        expect(find.descendant(of: find.byType(CatalogueLoading), matching: find.byType(ShaderMask)), findsWidgets);
        expect(tester.hasRunningAnimations, isTrue);
        expect(find.bySemanticsLabel('Loading prices'), findsOneWidget);
      },
    );
  }

  testWidgets('catalogue skeleton stays still when the phone asks for reduced motion', (tester) async {
    await tester.pumpWidget(themed(_loading(reduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_blocks(tester, IdColors.light.surfaceSoft), isNotEmpty);
    expect(find.descendant(of: find.byType(CatalogueLoading), matching: find.byType(ShaderMask)), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('search skeleton lists plain rows on its white page, without the card', (tester) async {
    await tester.pumpWidget(themed(_loading(showTabs: false)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('catalogue-skeleton-card')), findsNothing);
    expect(_blocks(tester, IdColors.light.surfaceSoft), isNotEmpty);
  });
}
