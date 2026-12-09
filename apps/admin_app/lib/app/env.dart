/// Build-time configuration passed via `--dart-define` or `--dart-define-from-file`.
abstract final class AppEnv {
  /// Base URL of the IronDost API, without a trailing slash.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000',
  );

  /// `dev`, `staging`, or `prod`.
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );

  static const Set<String> supportedFlavors = {'dev', 'staging', 'prod'};

  static bool get isDev => flavor == 'dev';
  static bool get isStaging => flavor == 'staging';
  static bool get isProd => flavor == 'prod';
  static bool get isKnownFlavor => supportedFlavors.contains(flavor);

  /// What is wrong with this build's configuration for a store release, or `null` when valid.
  /// A release archived without production defines would otherwise quietly point at localhost.
  static String? get releaseProblem => problemFor(
    apiBaseUrl: apiBaseUrl,
    flavor: flavor,
  );

  static String? problemFor({
    required String apiBaseUrl,
    required String flavor,
  }) {
    // Only prod may ship: a typo or a staging flavor would otherwise pass as long as it was not literally "dev".
    if (flavor != 'prod') {
      return 'FLAVOR is "$flavor", not "prod"';
    }
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'API_BASE_URL is not an https address';
    }
    if (uri.host == 'localhost' ||
        uri.host == '127.0.0.1' ||
        uri.host == '10.0.2.2') {
      return 'API_BASE_URL points to a local host (${uri.host})';
    }
    return null;
  }
}
