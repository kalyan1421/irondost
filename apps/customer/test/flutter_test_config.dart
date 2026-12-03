import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/core/order_missed.dart';

/// Runs before every test file under `test/`. Fixture orders are booked for `testToday` (Sat 3 Oct 2026, 4–8 PM), so
/// the order wording clock is pinned to that morning: those orders stay upcoming instead of turning into missed
/// pickups as the real calendar moves on. Tests about missed pickups pass their own `now` or set [orderClock].
///
/// Golden tests compare only Alchemist CI goldens (text rendered as blocks, shadows disabled) so macOS and the Linux
/// CI runner produce nearly identical images. Image and icon anti-aliasing still differs by a few pixels between the
/// two, so a difference of up to [goldenTolerance] of the pixels passes; any real layout change is far larger.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  orderClock = () => DateTime.utc(2026, 10, 3, 4); // 9:30 AM IST on testToday.
  final comparator = goldenFileComparator;
  if (comparator is LocalFileComparator) {
    goldenFileComparator = TolerantGoldenComparator(Uri.parse('${comparator.basedir}flutter_test_config.dart'));
  }
  await AlchemistConfig.runWithConfig(
    config: const AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(enabled: false),
      ciGoldensConfig: CiGoldensConfig(enabled: true),
    ),
    run: testMain,
  );
}

/// Share of pixels (0–1) that may differ before a golden test fails: 0.1%, about 300 px on a 390×844 screen.
const goldenTolerance = 0.001;

/// [LocalFileComparator] that accepts differences up to [goldenTolerance] (macOS vs Linux anti-aliasing).
class TolerantGoldenComparator extends LocalFileComparator {
  TolerantGoldenComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(imageBytes, await getGoldenBytes(golden));
    if (result.passed || result.diffPercent <= goldenTolerance) {
      if (!result.passed) debugPrint('Golden $golden: ${(result.diffPercent * 100).toStringAsFixed(3)}% differs, within tolerance');
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
