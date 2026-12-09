import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/env.dart';

void main() {
  group('AppEnv', () {
    test('defaults to dev flavor and local API URL', () {
      expect(AppEnv.flavor, 'dev');
      expect(AppEnv.apiBaseUrl, 'http://localhost:4000');
      expect(AppEnv.isDev, isTrue);
      expect(AppEnv.isStaging, isFalse);
      expect(AppEnv.isProd, isFalse);
      expect(AppEnv.isKnownFlavor, isTrue);
      expect(AppEnv.supportedFlavors, {'dev', 'staging', 'prod'});
      expect(AppEnv.releaseProblem, 'FLAVOR is "dev", not "prod"');
    });

    test('allows release only when flavor is prod and API_BASE_URL is https', () {
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: 'https://api.irondost.in',
        ),
        isNull,
      );
    });

    test('rejects dev, staging, empty, and mistyped flavors in release check', () {
      expect(
        AppEnv.problemFor(
          flavor: 'dev',
          apiBaseUrl: 'https://api.irondost.in',
        ),
        'FLAVOR is "dev", not "prod"',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'staging',
          apiBaseUrl: 'https://staging-api.irondost.in',
        ),
        'FLAVOR is "staging", not "prod"',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'production',
          apiBaseUrl: 'https://api.irondost.in',
        ),
        'FLAVOR is "production", not "prod"',
      );
      expect(
        AppEnv.problemFor(
          flavor: '',
          apiBaseUrl: 'https://api.irondost.in',
        ),
        'FLAVOR is "", not "prod"',
      );
    });

    test('rejects non-https, malformed, or local API URLs even when flavor is prod', () {
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: 'http://api.irondost.in',
        ),
        'API_BASE_URL is not an https address',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: 'https://',
        ),
        'API_BASE_URL is not an https address',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: '',
        ),
        'API_BASE_URL is not an https address',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: 'https://localhost:4000',
        ),
        'API_BASE_URL points to a local host (localhost)',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: 'https://127.0.0.1:4000',
        ),
        'API_BASE_URL points to a local host (127.0.0.1)',
      );
      expect(
        AppEnv.problemFor(
          flavor: 'prod',
          apiBaseUrl: 'https://10.0.2.2:4000',
        ),
        'API_BASE_URL points to a local host (10.0.2.2)',
      );
    });
  });
}
