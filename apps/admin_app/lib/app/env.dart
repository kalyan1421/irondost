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

  /// Whether Firebase is configured in this build (`flutterfire configure` run for `com.irondost.admin`).
  static const bool firebaseEnabled = bool.fromEnvironment(
    'FIREBASE_ENABLED',
    defaultValue: false,
  );

  /// Optional phone pre-filled in the dev-only sign-in form (`--dart-define=DEV_ADMIN_PHONE=+91...`).
  static const String devAdminPhone = String.fromEnvironment('DEV_ADMIN_PHONE');

  static const Set<String> supportedFlavors = {'dev', 'staging', 'prod'};

  static const bool isDev = flavor == 'dev';
  static const bool isStaging = flavor == 'staging';
  static const bool isProd = flavor == 'prod';
  static bool get isKnownFlavor => supportedFlavors.contains(flavor);

  /// What is wrong with this build's configuration for a store release, or `null` when valid.
  /// A release archived without production defines would otherwise quietly point at localhost.
  static String? get releaseProblem => problemFor(
    apiBaseUrl: apiBaseUrl,
    flavor: flavor,
    firebaseEnabled: firebaseEnabled,
  );

  static String? problemFor({
    required String apiBaseUrl,
    required String flavor,
    bool firebaseEnabled = false,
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
    if (!firebaseEnabled) {
      return 'FIREBASE_ENABLED is false';
    }
    return null;
  }
}
