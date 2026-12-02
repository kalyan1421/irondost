import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/design_tokens_lint.dart';

/// Screens take colours, type, radii and controls from the design system. See tool/design_tokens_lint.dart.
void main() {
  test('no raw design values in lib/features', () {
    expect(findTokenBypasses(['lib/features']), isEmpty);
  });

  test('the lint catches each kind of raw value, and respects token-ignore', () {
    final dir = Directory.systemTemp.createTempSync('token_lint');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/screen.dart').writeAsStringSync('''
final a = Color(0xFF123456);
final b = Colors.white;
final ok1 = Colors.transparent;
final ok2 = IdColors.light.primary;
final c = TextStyle(fontSize: 14);
final d = BorderRadius.circular(14);
final ok3 = BorderRadius.circular(IdRadius.card);
final e = FontWeight.w800;
final f = TextButton(onPressed: null, child: x);
final g = TextField();
final ok4 = Colors.black; // token-ignore: a reason
''');
    final found = findTokenBypasses([dir.path]).map((l) => l.split(': ')[1]).toList();
    expect(found, [
      'hex colour (use context.colors)',
      'Material colour (use context.colors)',
      'font size (use context.text)',
      'corner radius (use IdRadius)',
      'weight above 700 (not bundled; renders as 700)',
      'raw button (use IdButton)',
      'raw text field (use IdTextField)',
    ]);
  });
}
