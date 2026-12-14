import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _staffUserJson({
  required String id,
  required String name,
  required String phone,
  required String role,
  bool isActive = true,
}) {
  return <String, Object?>{
    'id': id,
    'phone': phone,
    'phoneVerified': true,
    'name': name,
    'email': null,
    'role': role,
    'isActive': isActive,
    'isProfileComplete': true,
    'offersPush': false,
    'createdAt': '2026-11-01T00:00:00.000Z',
  };
}

/// Widget tests for Staff (`/more/staff`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('StaffScreen', () {
    testWidgets(
      'SUPER_ADMIN adds staff with phone/name/role and cannot change own role or deactivate self',
      (tester) async {
        useTallPhoneView(tester);
        final selfUser = testAdminUser(
          id: 'staff-self',
          name: 'Kiran Owner',
          phone: '+919000000001',
          role: Role.superAdmin,
        );
        final auth = FakeAuthRepository.signedIn(user: selfUser);
        addTearDown(auth.dispose);

        final staffMembers = List<Map<String, Object?>>.of(<Map<String, Object?>>[
          _staffUserJson(
            id: 'staff-self',
            name: 'Kiran Owner',
            phone: '+919000000001',
            role: 'SUPER_ADMIN',
          ),
          _staffUserJson(
            id: 'staff-ops',
            name: 'Priya Sharma',
            phone: '+919876543210',
            role: 'ADMIN',
          ),
        ]);

        final createdBodies = <Map<String, Object?>>[];
        final updatedPayloads = <({String id, Map<String, Object?> body})>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/staff' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              List<Map<String, Object?>>.of(staffMembers),
            );
          }
          if (path == '/v1/admin/staff' && options.method == 'POST') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            createdBodies.add(body);
            final created = _staffUserJson(
              id: 'staff-new',
              name: body['name']! as String,
              phone: body['phone']! as String,
              role: body['role']! as String,
            );
            staffMembers.add(created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path.startsWith('/v1/admin/staff/') &&
              options.method == 'PATCH') {
            final id = path.split('/').last;
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            updatedPayloads.add((id: id, body: body));
            final idx = staffMembers.indexWhere((m) => m['id'] == id);
            final updated = <String, Object?>{
              ...staffMembers[idx],
              ...body,
            };
            staffMembers[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.staff.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kiran Owner'), findsOneWidget);
        expect(find.text('You'), findsOneWidget);
        expect(find.text('Priya Sharma'), findsOneWidget);

        // 1. Add staff member sends phone, name, role after confirm.
        await tester.tap(
          find.byKey(const ValueKey<String>('staff-add-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('staff-phone-input')),
          '9876543211',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('staff-name-input')),
          'Karthik Rao',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('staff-role-SUPER_ADMIN')),
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('staff-save-button')),
        );
        await tester.pumpAndSettle();
        expect(createdBodies, isEmpty);

        await tester.tap(
          find.byKey(const ValueKey<String>('staff-confirm-save')),
        );
        await tester.pumpAndSettle();

        expect(createdBodies, hasLength(1));
        expect(createdBodies.single, <String, Object?>{
          'phone': '+919876543211',
          'name': 'Karthik Rao',
          'role': 'SUPER_ADMIN',
        });
        expect(find.text('Karthik Rao'), findsOneWidget);

        // 2. Editing self locks role and active switch.
        await tester.tap(
          find.byKey(const ValueKey<String>('staff-edit-staff-self')),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'You cannot change your own role or deactivate yourself',
          ),
          findsOneWidget,
        );

        final adminRoleChip = tester.widget<ChoiceChip>(
          find.byKey(const ValueKey<String>('staff-role-ADMIN')),
        );
        expect(adminRoleChip.onSelected, isNull);

        final activeSwitch = tester.widget<Switch>(
          find.byKey(const ValueKey<String>('staff-active-switch')),
        );
        expect(activeSwitch.onChanged, isNull);

        // Changing own name sends only `name`, never `role` or `isActive`.
        await tester.enterText(
          find.byKey(const ValueKey<String>('staff-name-input')),
          'Kiran Verma',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('staff-save-button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('staff-confirm-save')),
        );
        await tester.pumpAndSettle();

        expect(updatedPayloads, hasLength(1));
        expect(updatedPayloads.single.id, 'staff-self');
        expect(updatedPayloads.single.body, <String, Object?>{
          'name': 'Kiran Verma',
        });
      },
    );

    testWidgets('ADMIN cannot add or view staff management controls', (
      tester,
    ) async {
      useTallPhoneView(tester);
      final auth = FakeAuthRepository.signedIn(
        user: testAdminUser(role: Role.admin),
      );
      addTearDown(auth.dispose);

      var staffCalls = 0;
      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path.startsWith('/v1/admin/staff')) {
          staffCalls++;
        }
        return FakeHttpClientAdapter.json(null, statusCode: 403);
      });

      final router = buildAdminRouter(
        initialLocation: MoreSection.staff.path,
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            httpClientAdapterProvider.overrideWithValue(adapter),
            routerProvider.overrideWithValue(router),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Only super admins can manage staff'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('staff-add-button')),
        findsNothing,
      );
      expect(staffCalls, 0);
    });
  });
}
