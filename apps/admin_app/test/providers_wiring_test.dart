import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';

import 'test_helpers.dart';

/// Uses the real providers (no fake auth repository), so wiring mistakes such as a
/// provider cycle between auth, Dio and the API client fail here instead of on a device.
void main() {
  test(
    'dev sign-in through the real providers reaches the API and signs in',
    () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final seenAuth = <String?>[];
      final adapter = FakeHttpClientAdapter((options) {
        seenAuth.add(options.headers['Authorization'] as String?);
        if (options.uri.path == '/v1/auth/session') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'id': '6f1c2d3e-0000-4000-8000-000000000001',
            'phone': '+919000000001',
            'phoneVerified': true,
            'name': 'Owner',
            'email': null,
            'role': 'SUPER_ADMIN',
            'isActive': true,
            'isProfileComplete': true,
            'offersPush': false,
            'createdAt': '2026-12-01T00:00:00.000Z',
          });
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final container = ProviderContainer(
        overrides: [httpClientAdapterProvider.overrideWithValue(adapter)],
      );
      addTearDown(container.dispose);

      final auth = container.read(authRepositoryProvider);
      expect(container.read(adminApiProvider), isA<IronDostAdminApi>());

      final user = await auth.devSignIn(phone: '9000000001');
      expect(user.role, Role.superAdmin);
      expect(auth.isSignedIn, isTrue);
      expect(seenAuth.last, 'Bearer dev:+919000000001');
    },
  );
}
