import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:irondost_customer/core/order_missed.dart';

/// Runs before every test file under `test/`. Fixture orders are booked for `testToday` (Sat 3 Oct 2026, 4–8 PM), so
/// the order wording clock is pinned to that morning: those orders stay upcoming instead of turning into missed
/// pickups as the real calendar moves on. Tests about missed pickups pass their own `now` or set [orderClock].
///
/// Golden tests compare only Alchemist CI goldens (text rendered as blocks, shadows disabled) so macOS and the Linux
/// CI runner produce identical images.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  orderClock = () => DateTime.utc(2026, 10, 3, 4); // 9:30 AM IST on testToday.
  await AlchemistConfig.runWithConfig(
    config: const AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(enabled: false),
      ciGoldensConfig: CiGoldensConfig(enabled: true),
    ),
    run: testMain,
  );
}
