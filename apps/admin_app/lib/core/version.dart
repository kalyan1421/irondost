import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Compares dotted semantic versions (`"2.0.10"` > `"2.0.9"`).
/// Missing segments count as `0`; any build or pre-release suffix after `+` or `-` is ignored.
int compareVersions(String a, String b) {
  List<int> parts(String value) => value
      .split(RegExp(r'[+-]'))
      .first
      .split('.')
      .map((part) => int.tryParse(part.trim()) ?? 0)
      .toList();

  final left = parts(a);
  final right = parts(b);
  final count = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < count; i++) {
    final diff =
        (i < left.length ? left[i] : 0) - (i < right.length ? right[i] : 0);
    if (diff != 0) return diff.sign;
  }
  return 0;
}

/// Reads installed app version metadata, falling back cleanly when platform channels are unavailable in tests.
final packageInfoProvider = FutureProvider<PackageInfo>((ref) async {
  try {
    return await PackageInfo.fromPlatform();
  } on Object {
    return PackageInfo(
      appName: 'IronDost Admin',
      packageName: 'com.irondost.admin',
      version: '1.0.0',
      buildNumber: '1',
    );
  }
});
