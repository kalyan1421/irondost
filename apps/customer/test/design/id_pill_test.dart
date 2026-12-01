import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/widgets/id_pill.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../helpers.dart';

void main() {
  testWidgets('IdPill is only as wide as its words and at least 28 dp tall', (tester) async {
    await tester.pumpWidget(themed(const Scaffold(
      body: Center(child: IdPill(label: 'Paid', background: Colors.green, foreground: Colors.white, icon: LucideIcons.check)),
    )));
    final size = tester.getSize(find.byType(IdPill));
    expect(size.height, greaterThanOrEqualTo(28));
    expect(size.width, lessThan(120));
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
  });

  testWidgets('IdPill grows with 200% text and never overflows in a narrow row', (tester) async {
    await tester.pumpWidget(themed(
      const Scaffold(
        body: SizedBox(
          width: 120,
          child: Row(children: [Flexible(child: IdPill(label: 'Out for delivery today', background: Colors.blue, foreground: Colors.white))]),
        ),
      ),
      textScale: 2,
    ));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(IdPill)).height, greaterThan(28));
  });
}
