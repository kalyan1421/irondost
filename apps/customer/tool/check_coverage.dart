// Fails when line coverage of hand-written code drops below a floor.
//
//   flutter test --coverage && dart run tool/check_coverage.dart [minPercent]     (default 82)
//
// Generated code (lib/data/api, *.g.dart, l10n output) is left out: it is tested through the screens that use it,
// and counting it would hide real drops in the app's own code.
import 'dart:io';

bool _generated(String path) =>
    path.contains('/data/api/') || path.endsWith('.g.dart') || path.contains('/l10n/app_localizations');

void main(List<String> args) {
  final floor = args.isEmpty ? 82.0 : double.parse(args.first);
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln('coverage/lcov.info not found: run `flutter test --coverage` first.');
    exitCode = 2;
    return;
  }
  var hit = 0, found = 0;
  var skip = false;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) skip = _generated(line.substring(3).replaceAll(r'\', '/'));
    if (skip) continue;
    if (line.startsWith('LH:')) hit += int.parse(line.substring(3));
    if (line.startsWith('LF:')) found += int.parse(line.substring(3));
  }
  final percent = found == 0 ? 0.0 : 100 * hit / found;
  stdout.writeln('Line coverage (hand-written code): ${percent.toStringAsFixed(1)}% ($hit/$found), floor $floor%');
  if (percent < floor) exitCode = 1;
}
