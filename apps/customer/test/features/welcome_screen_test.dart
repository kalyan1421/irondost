import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/design/widgets/care_note.dart';
import 'package:irondost_customer/features/auth/welcome_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../helpers.dart';

void main() {
  // cacheHeight wraps the asset in a ResizeImage; look through it.
  Finder asset(String name) => find.byWidgetPredicate((w) {
    if (w is! Image) return false;
    final image = w.image is ResizeImage ? (w.image as ResizeImage).imageProvider : w.image;
    return image is AssetImage && image.assetName == name;
  });

  testWidgets('the first screen shows the same service artwork as home, and still the way in', (tester) async {
    await tester.pumpWidget(themed(const WelcomeScreen()));
    expect(asset('assets/services/dry-cleaning-3d.png'), findsOneWidget);
    expect(asset('assets/services/wash-and-fold-3d.png'), findsOneWidget);
    expect(find.text('Dry cleaning and Wash & Fold, at your door.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('prices can be opened without signing in', (tester) async {
    await tester.pumpWidget(themed(const WelcomeScreen()));
    await tester.scrollUntilVisible(find.text('See prices without signing in'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('See prices without signing in'), findsOneWidget);
  });

  testWidgets('it scrolls instead of overflowing on a small phone at 200% text', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(themed(const WelcomeScreen(), textScale: 2));
    expect(tester.takeException(), isNull);
    expect(find.text('Get started'), findsOneWidget, reason: 'the button stays pinned below the scrolling content');
  });

  testWidgets('the pickup-times row shows a clock, not a shirt', (tester) async {
    await tester.pumpWidget(themed(const WelcomeScreen()));
    await tester.scrollUntilVisible(find.text('Choose your pickup and delivery times.'), 200, scrollable: find.byType(Scrollable).first);
    final row = find.ancestor(of: find.text('Choose your pickup and delivery times.'), matching: find.byType(CareNote));
    expect(find.descendant(of: row, matching: find.byIcon(LucideIcons.clock)), findsOneWidget);
    expect(find.descendant(of: row, matching: find.byIcon(LucideIcons.shirt)), findsNothing);
  });

  testWidgets('a care note still shows the shirt when no icon is given', (tester) async {
    await tester.pumpWidget(themed(const Scaffold(body: CareNote(title: 'Title', body: 'Body'))));
    expect(find.byIcon(LucideIcons.shirt), findsOneWidget);
  });

  testWidgets('the terms line shows once, next to the buttons, not in the scrolling content', (tester) async {
    await tester.pumpWidget(themed(const WelcomeScreen()));
    const agree = 'By continuing, you agree to our';
    expect(find.textContaining(agree, findRichText: true), findsOneWidget);
    expect(find.text('Terms of service'), findsOneWidget);
    expect(find.descendant(of: find.byType(Scrollable), matching: find.textContaining(agree, findRichText: true)), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the scrolling content fades into the page just above the buttons (${brightness.name})', (tester) async {
      await tester.pumpWidget(themed(const WelcomeScreen(), brightness: brightness));
      final c = Theme.of(tester.element(find.byType(WelcomeScreen))).extension<IdColors>()!;
      final ground = tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor;
      // White in light; in dark the tab screens' plain background, so Welcome is not a lighter shade than Home.
      expect(ground, brightness == Brightness.dark ? c.bg : c.surface);
      final fade = find.byKey(const ValueKey('welcome-fade'));
      expect(fade, findsOneWidget);
      final gradient = (tester.widget<DecoratedBox>(find.descendant(of: fade, matching: find.byType(DecoratedBox))).decoration as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors.first.a, 0, reason: 'starts see-through');
      expect(gradient.colors.last, ground, reason: 'ends in the page colour');
      // It sits on the bottom edge of the scrolling area, right on top of the button area.
      final list = tester.getRect(find.byType(ListView));
      final rect = tester.getRect(fade);
      expect(rect.bottom, list.bottom);
      expect(rect.width, list.width);
      expect(rect.height, greaterThan(0));
      expect(find.ancestor(of: fade, matching: find.byType(IgnorePointer)), findsWidgets, reason: 'taps go through to the content');
    });
  }

  testWidgets('how it works shows in three steps before signing in, read as one line', (tester) async {
    await tester.pumpWidget(themed(const WelcomeScreen()));
    final steps = find.byKey(const ValueKey('welcome-steps'));
    await tester.scrollUntilVisible(steps, 200, scrollable: find.byType(Scrollable).first);
    expect(steps, findsOneWidget);
    for (final t in ['Pickup at your door', 'We do the work', 'Back to you']) {
      expect(find.descendant(of: steps, matching: find.text(t)), findsOneWidget);
    }
    expect(find.descendant(of: steps, matching: find.byType(MergeSemantics)), findsNothing);
    expect(tester.widget(steps), isA<MergeSemantics>());
  });

  testWidgets('the screen rises in once, then everything is fully shown', (tester) async {
    await tester.pumpWidget(themed(const WelcomeScreen()));
    double opacityOf(String text) => tester.widget<FadeTransition>(find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)).first).opacity.value;
    expect(opacityOf('Get started'), lessThan(1), reason: 'starts on its way in');
    await tester.pumpAndSettle();
    expect(opacityOf('Get started'), 1);
    expect(opacityOf('Dry cleaning and Wash & Fold, at your door.'), 1);
    for (var i = 0; i < 3; i++) {
      final dot = find.byKey(ValueKey('welcome-step-$i'));
      await tester.scrollUntilVisible(dot, 200, scrollable: find.byType(Scrollable).first);
      final lit = (tester.widget(dot) as dynamic).lit as double;
      expect(lit, 1, reason: 'step $i is lit once the line has filled');
    }
  });

  testWidgets('with reduce motion on, nothing animates', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(themed(const WelcomeScreen()));
    final fade = tester.widget<FadeTransition>(find.ancestor(of: find.text('Get started'), matching: find.byType(FadeTransition)).first);
    expect(fade.opacity.value, 1);
  });
}
