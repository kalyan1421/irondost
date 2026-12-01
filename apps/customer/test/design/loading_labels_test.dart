import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A full-screen spinner with no label is silent to screen readers. Use IdLoading (design/widgets/state_view.dart).
void main() {
  test('no full-screen spinner without a screen-reader label', () {
    final bare = RegExp(r'Center\(\s*child:\s*(const\s+)?CircularProgressIndicator\(\s*\)');
    final offenders = <String>[];
    for (final f in Directory('lib/features').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      for (final m in bare.allMatches(text)) {
        final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
        offenders.add('${f.path}:$line');
      }
    }
    expect(offenders, isEmpty);
  });
}
