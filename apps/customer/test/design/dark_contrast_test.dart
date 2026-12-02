import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/design/widgets/surfaces.dart';
import 'package:irondost_customer/features/orders/delivery_code_card.dart';

import '../helpers.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// What the accessibility checks miss: card edges against the page, and coloured text on a dark card.
void main() {
  for (final brightness in Brightness.values) {
    testWidgets('IdCard has a visible edge against the page ($brightness)', (tester) async {
      await tester.pumpWidget(themed(const Scaffold(body: IdCard(child: Text('card'))), brightness: brightness));
      final context = tester.element(find.text('card'));
      final c = context.colors;
      final page = Theme.of(context).scaffoldBackgroundColor;
      final box = tester.widget<DecoratedBox>(find.descendant(of: find.byType(IdCard), matching: find.byType(DecoratedBox)).first);
      final decoration = box.decoration as BoxDecoration;
      final fillStandsOut = contrast(decoration.color!, page) >= 1.05;
      final border = decoration.border as Border?;
      final edgeStandsOut = border != null && contrast(border.top.color, c.surface) >= 1.2;
      expect(fillStandsOut || edgeStandsOut, isTrue, reason: 'card ${decoration.color} on page $page has no visible edge');
    });

    testWidgets('the delivery code reads at 4.5:1 on its card ($brightness)', (tester) async {
      await tester.pumpWidget(themed(const Scaffold(body: Column(children: [DeliveryCodeLine(code: '4821'), DeliveryCodeCard(code: '4821')])), brightness: brightness));
      final c = tester.element(find.byType(DeliveryCodeLine)).colors;
      for (final key in const ['delivery-code-line', 'delivery-code-digits']) {
        final color = tester.widget<Text>(find.byKey(ValueKey(key))).style!.color!;
        expect(contrast(color, c.surface), greaterThanOrEqualTo(4.5), reason: '$key in $brightness');
      }
    });
  }
}
