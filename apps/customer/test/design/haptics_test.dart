import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/widgets/id_button.dart';
import 'package:irondost_customer/design/widgets/item_stepper.dart';
import 'package:irondost_customer/design/widgets/state_view.dart';
import '../helpers.dart';

void main() {
  late List<String> feedback;
  setUp(() => feedback = []);

  void record(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') feedback.add(call.arguments as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  }

  testWidgets('adding a piece taps, taking one away ticks', (tester) async {
    record(tester);
    var q = 0;
    await tester.pumpWidget(themed(Scaffold(
      body: StatefulBuilder(
        builder: (context, set) => ItemStepper(name: 'Shirt', quantity: q, onAdd: () => set(() => q++), onRemove: () => set(() => q--)),
      ),
    )));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(q, 1);
    await tester.tap(find.bySemanticsLabel(RegExp('Remove one')));
    await tester.pumpAndSettle();
    expect(q, 0);
    expect(feedback, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.selectionClick']);
  });

  testWidgets('a button dips while pressed and comes back on release', (tester) async {
    await tester.pumpWidget(themed(Scaffold(body: Center(child: IdButton(label: 'Go', onPressed: () {})))));
    double scale() => tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(scale(), 1);
    final g = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump();
    expect(scale(), lessThan(1));
    await g.up();
    await tester.pumpAndSettle();
    expect(scale(), 1);
  });

  testWidgets('a disabled button does not dip', (tester) async {
    await tester.pumpWidget(themed(const Scaffold(body: Center(child: IdButton(label: 'Go', onPressed: null)))));
    final g = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await g.up();
  });

  testWidgets('an empty list can show artwork instead of an icon', (tester) async {
    await tester.pumpWidget(themed(const Scaffold(
      body: ListStateView(art: 'assets/services/ironing-3d.png', icon: Icons.inbox, title: 'Empty', body: 'Body'),
    )));
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.inbox), findsNothing);
  });
}
