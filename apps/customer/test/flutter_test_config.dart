import 'dart:async';
import 'dart:ui' as ui;

import 'package:alchemist/alchemist.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/core/order_missed.dart';

/// Offline in-memory default cache manager for widget tests so [CachedNetworkImage] never opens sqflite or
/// path_provider channels during headless tests; individual tests can override
/// [CachedNetworkImageProvider.defaultCacheManager] to stream progress, files or errors.
class OfflineTestCacheManager implements BaseCacheManager {
  const OfflineTestCacheManager();

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) =>
      Stream<FileResponse>.error(StateError('Offline test image cache: $url'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Runs before every test file under `test/`. Fixture orders are booked for `testToday` (Sat 3 Oct 2026, 4–8 PM), so
/// the order wording clock is pinned to that morning: those orders stay upcoming instead of turning into missed
/// pickups as the real calendar moves on. Tests about missed pickups pass their own `now` or set [orderClock].
///
/// Golden tests compare only Alchemist CI goldens (text rendered as blocks, shadows disabled) so macOS and the Linux
/// CI runner produce nearly identical images. Image and icon anti-aliasing still differs by a few pixels between the
/// two, so a difference of up to [goldenTolerance] of the pixels passes; any real layout change is far larger.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  orderClock = () => DateTime.utc(2026, 10, 3, 4); // 9:30 AM IST on testToday.
  CachedNetworkImageProvider.defaultCacheManager = const OfflineTestCacheManager();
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

/// Largest per-channel difference (0–255) still treated as the same pixel. Edge anti-aliasing differs between macOS
/// and GitHub's Linux machines by a few steps; real changes (moved, resized or recoloured blocks) differ far more.
const goldenChannelTolerance = 24;

/// [LocalFileComparator] that ignores faint anti-aliasing differences and accepts up to [goldenTolerance] of pixels
/// differing by more than [goldenChannelTolerance].
class TolerantGoldenComparator extends LocalFileComparator {
  TolerantGoldenComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final goldenBytes = Uint8List.fromList(await getGoldenBytes(golden));
    final result = await GoldenFileComparator.compareLists(imageBytes, goldenBytes);
    if (result.passed) {
      result.dispose();
      return true;
    }
    final share = await _visibleDiffShare(imageBytes, goldenBytes);
    if (share != null && share <= goldenTolerance) {
      debugPrint(
        'Golden $golden: ${(result.diffPercent * 100).toStringAsFixed(3)}% of pixels differ, '
        '${(share * 100).toStringAsFixed(3)}% visibly; within tolerance',
      );
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

/// Share of pixels whose largest channel difference exceeds [goldenChannelTolerance], or null if the sizes differ.
Future<double?> _visibleDiffShare(Uint8List a, Uint8List b) async {
  final imageA = await _decode(a);
  final imageB = await _decode(b);
  try {
    if (imageA.width != imageB.width || imageA.height != imageB.height) return null;
    final pixelsA = (await imageA.toByteData())!.buffer.asUint8List();
    final pixelsB = (await imageB.toByteData())!.buffer.asUint8List();
    var differing = 0;
    for (var i = 0; i < pixelsA.length; i += 4) {
      for (var c = 0; c < 4; c++) {
        if ((pixelsA[i + c] - pixelsB[i + c]).abs() > goldenChannelTolerance) {
          differing++;
          break;
        }
      }
    }
    return differing / (imageA.width * imageA.height);
  } finally {
    imageA.dispose();
    imageB.dispose();
  }
}

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}
