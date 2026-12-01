// Lists raw design values in screens that should come from the design system (lib/design).
//
//   dart run tool/design_tokens_lint.dart [dir ...]     (default: lib/features)
//
// Flags hex colours, Material `Colors.*` (except transparent), font sizes, numeric corner radii, weights above the
// bundled 700, and raw Material buttons and text fields (use IdButton, IdTextField). A line ending in
// `// token-ignore: <reason>` is skipped; so are generated files and [_skipFiles].
import 'dart:io';

const _skipFiles = {
  // The receipt PDF has its own print layout (pdf package styles, not Flutter themes).
  'lib/features/orders/receipt_pdf.dart',
};

final _rules = <String, RegExp>{
  'hex colour (use context.colors)': RegExp(r'\bColor\(0x'),
  'Material colour (use context.colors)': RegExp(r'(?<![A-Za-z])Colors\.(?!transparent\b)'),
  'font size (use context.text)': RegExp(r'\bfontSize:'),
  'corner radius (use IdRadius)': RegExp(r'Radius\.circular\(\s*[0-9]'),
  'weight above 700 (not bundled; renders as 700)': RegExp(r'FontWeight\.w[89]00'),
  'raw button (use IdButton)': RegExp(r'(?<![A-Za-z])(TextButton|ElevatedButton|FilledButton|OutlinedButton)\('),
  'raw text field (use IdTextField)': RegExp(r'(?<![A-Za-z])TextField\('),
};

List<String> findTokenBypasses(List<String> dirs) {
  final found = <String>[];
  for (final dir in dirs) {
    final root = Directory(dir);
    if (!root.existsSync()) continue;
    final files = root.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      if (_skipFiles.any(path.endsWith)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.contains('token-ignore') || line.trimLeft().startsWith('//')) continue;
        for (final MapEntry(key: what, value: rule) in _rules.entries) {
          if (rule.hasMatch(line)) found.add('$path:${i + 1}: $what: ${line.trim()}');
        }
      }
    }
  }
  return found;
}

void main(List<String> args) {
  final found = findTokenBypasses(args.isEmpty ? ['lib/features'] : args);
  found.forEach(stdout.writeln);
  stdout.writeln('${found.length} raw design value(s)');
  if (found.isNotEmpty) exitCode = 1;
}
