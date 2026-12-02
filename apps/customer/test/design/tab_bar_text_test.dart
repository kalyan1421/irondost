import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/features/shell/app_shell.dart';

import '../helpers.dart';

/// Tab labels grow with the phone's text size (capped at 130% so four tabs still fit) and never overflow.
void main() {
  for (final locale in const [english, telugu]) {
    testWidgets('tab labels follow large text without overflowing a 320 dp phone (${locale.languageCode})', (tester) async {
      tester.view
        ..physicalSize = const Size(320 * 2, 568 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(
        Scaffold(bottomNavigationBar: PillNav(selectedIndex: 0, onSelect: (_) {}, basketCount: 3)),
        textScale: 2,
        locale: locale,
      ));
      expect(tester.takeException(), isNull);
      final label = tester.widgetList<Text>(find.descendant(of: find.byType(PillNav), matching: find.byType(Text))).last;
      final scale = (label.textScaler ?? MediaQuery.textScalerOf(tester.element(find.byWidget(label)))).scale(10) / 10;
      expect(scale, closeTo(1.3, 0.01));
    });
  }
}
