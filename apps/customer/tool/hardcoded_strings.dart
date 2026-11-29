// Lists user-facing English left in Dart source instead of in lib/l10n/app_en.arb.
//
//   dart run tool/hardcoded_strings.dart [dir ...]     (default: lib/features lib/design)
//
// A string literal counts when it reads like words for a person: two words in a row, or one capitalised word.
// Not counted: imports, keys, routes, asset paths, log/debug/assert/throw text, `RegExp`s, and any line ending in
// `// l10n-ignore` (with a reason: brand names, server text, English-only PDF ...). Generated files (*.g.dart) are
// skipped, and so are the files in [_skipFiles].
import 'dart:io';

const _skipFiles = {
  // The receipt PDF is English-only in 2.2 (no Telugu font is bundled into the PDF).
  'lib/features/orders/receipt_pdf.dart',
};

final _literal = RegExp(r"""(?<![A-Za-z0-9_])r?('(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")""");
final _interpolation = RegExp(r'\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*');
final _words = RegExp(r"[A-Za-z][a-z']+[ ,.!?…:]+[A-Za-z]{2,}");
final _capitalised = RegExp(r"^[^A-Za-z]*[A-Z][a-z']{2,}[^A-Za-z]*$");
final _skipLine = RegExp(
  r'^\s*(import|export|part|library)\b|l10n-ignore|\b(Key|ValueKey|ObjectKey|PageStorageKey|GlobalObjectKey|RegExp|debugPrint|print|log|assert|StateError|ArgumentError|UnimplementedError|UnsupportedError|Exception|FormatException|AssertionError|FlutterError|logEvent|setUserProperty|Uri\.parse|Uri\.https|Uri\(|restorationId|heroTag|semanticsIdentifier)\s*\(|^\s*(//|///|\*)',
);
final _code = RegExp(r'''^(?:[a-z_]+(?:[._/-][a-zA-Z0-9_]+)*|[A-Z_]{2,}|https?://.*|/.*|assets/.*|#.*|[0-9 .:–-]*)$''');

List<String> findHardcodedStrings(List<String> dirs) {
  final found = <String>[];
  for (final dir in dirs) {
    final root = Directory(dir);
    final files = FileSystemEntity.isFileSync(dir)
        ? [File(dir)]
        : root.existsSync()
            ? (root.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart')).toList()
              ..sort((a, b) => a.path.compareTo(b.path)))
            : <File>[];
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      if (_skipFiles.any(path.endsWith)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (_skipLine.hasMatch(line)) continue;
        for (final m in _literal.allMatches(line)) {
          final raw = m.group(1)!;
          final body = raw.substring(1, raw.length - 1).replaceAll(_interpolation, ' ').trim();
          if (body.isEmpty || _code.hasMatch(body)) continue;
          if (_words.hasMatch(body) || _capitalised.hasMatch(body)) found.add('$path:${i + 1}: $raw');
        }
      }
    }
  }
  return found;
}

void main(List<String> args) {
  final found = findHardcodedStrings(args.isEmpty ? const ['lib/features', 'lib/design'] : args);
  found.forEach(stdout.writeln);
  stdout.writeln('${found.length} hard-coded user string(s)');
  exitCode = found.isEmpty ? 0 : 1;
}
