import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/crash_log.dart';
import '../../core/version.dart';
import '../../data/api_client.dart';
import '../../data/wake_retry.dart';

/// What the app learns from the API before anything else: business config and whether this
/// build is still supported.
class Startup {
  const Startup({required this.config, required this.installedVersion, this.version});

  final PublicConfigDto config;
  final String installedVersion;
  final AppVersionDto? version;

  /// Below the minimum version: the app must be updated before it can be used.
  bool get updateRequired => version != null && compareVersions(installedVersion, version!.minVersion) < 0;

  /// A newer version exists but this one still works.
  bool get updateAvailable => version != null && compareVersions(installedVersion, version!.latestVersion) < 0;
}

final startupProvider = FutureProvider<Startup>((ref) async {
  final api = ref.watch(apiProvider);
  final platform = Platform.isIOS ? DevicePlatform.ios : DevicePlatform.android;

  Future<AppVersionDto?> loadVersion() async {
    try {
      final raw = await WakeRetry.run(
        () => api.appVersions.appVersionsControllerGet(app: ClientApp.customer, platform: platform),
      );
      // The API answers null (normalised to {}) when no versions are configured for this app.
      final map = raw.additionalProperties;
      return map.isNotEmpty ? AppVersionDto.fromJson(map) : null;
    } catch (e) {
      CrashLog.log('app-versions unavailable: ${ApiFailure.from(e).kind.name}');
      return null;
    }
  }

  try {
    // A sleeping API can take a minute to answer the first call: wait for it rather than show an error.
    final results = await Future.wait<Object?>([
      WakeRetry.run(() => api.config.publicConfigControllerGet()),
      loadVersion(),
      PackageInfo.fromPlatform(),
    ], eagerError: true);
    return Startup(
      config: results[0]! as PublicConfigDto,
      installedVersion: (results[2]! as PackageInfo).version,
      version: results[1] as AppVersionDto?,
    );
  } catch (e) {
    throw ApiFailure.from(e);
  }
});
