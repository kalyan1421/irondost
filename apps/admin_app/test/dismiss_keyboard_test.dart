import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/core/dismiss_keyboard.dart';

/// Found on the simulator (G36 review): on iOS, tapping outside a text field did not close the keyboard, so the
/// Send reply button stayed hidden under it.
void main() {
  Widget host() => MaterialApp(
    builder: (context, child) => DismissKeyboardOnTap(child: child!),
    home: Scaffold(
      body: Column(
        children: [
          const TextField(key: ValueKey<String>('field')),
          const SizedBox(height: 300, child: Center(child: Text('empty area'))),
          ElevatedButton(
            key: const ValueKey<String>('button'),
            onPressed: () {},
            child: const Text('Send'),
          ),
        ],
      ),
    ),
  );

  testWidgets('tapping outside a focused field closes the keyboard', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.tap(find.byKey(const ValueKey<String>('field')));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text('empty area'));
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);
    expect(
      FocusManager.instance.primaryFocus?.context?.widget,
      isNot(isA<EditableText>()),
    );
  });

  testWidgets('tapping a button still works while the keyboard is open', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => DismissKeyboardOnTap(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              const TextField(key: ValueKey<String>('field')),
              ElevatedButton(
                onPressed: () => pressed++,
                child: const Text('Send'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('field')));
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(pressed, 1);
  });
}
