import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/photos/photo_picker.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

// 1x1 transparent PNG bytes so Image.memory decodes cleanly in widget tests.
final Uint8List _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakeBannerPhotoPicker implements PhotoPicker {
  _FakeBannerPhotoPicker(this.photo);

  final PickedPhoto photo;
  int pickCalls = 0;

  @override
  Future<List<PickedPhoto>> pick({
    required PhotoPickSource source,
    required int limit,
  }) async {
    pickCalls++;
    return <PickedPhoto>[photo];
  }
}

/// Widget tests for Banners (`/more/banners`).
///
/// Uses only pre-G37 imports so it compiles and fails RED on the pre-G37 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('BannersScreen', () {
    testWidgets(
      'uploads banner image, previews before save, sends uploaded URL with sortOrder and active, and toggles active cleanly',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final fakePicker = _FakeBannerPhotoPicker(
          PickedPhoto(name: 'diwali-banner.png', bytes: _onePixelPng),
        );

        final banners = <Map<String, Object?>>[
          <String, Object?>{
            'id': 'ban-1',
            'imageUrl': 'https://cdn.irondost.in/banners/existing.webp',
            'title': 'Free pickup above ₹300',
            'linkUrl': '/catalogue',
            'sortOrder': 0,
            'isActive': true,
          },
        ];

        String? uploadedPurpose;
        Map<String, Object?>? createdBannerBody;
        final patchedBannerBodies = <Map<String, Object?>>[];
        final deletedBannerIds = <String>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/banners' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              List<Map<String, Object?>>.of(banners),
            );
          }
          if (path == '/v1/admin/uploads/images' && options.method == 'POST') {
            final form = options.data;
            if (form is FormData) {
              for (final field in form.fields) {
                if (field.key == 'purpose') {
                  uploadedPurpose = field.value;
                }
              }
            }
            return FakeHttpClientAdapter.json(<String, Object?>{
              'url': 'https://cdn.irondost.in/banner/2026/12/uploaded-1.webp',
              'width': 1600,
              'height': 900,
              'bytes': 48210,
            }, statusCode: 201);
          }
          if (path == '/v1/admin/banners' && options.method == 'POST') {
            createdBannerBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final created = <String, Object?>{
              'id': 'ban-2',
              'imageUrl': createdBannerBody!['imageUrl'],
              'title': createdBannerBody!['title'],
              'linkUrl': createdBannerBody!['linkUrl'],
              'sortOrder': createdBannerBody!['sortOrder'] ?? 1,
              'isActive': createdBannerBody!['isActive'] ?? true,
            };
            banners.add(created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path.startsWith('/v1/admin/banners/') &&
              options.method == 'PATCH') {
            final id = path.split('/').last;
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            patchedBannerBodies.add(body);
            final idx = banners.indexWhere((b) => b['id'] == id);
            final cur = Map<String, Object?>.of(banners[idx]);
            for (final entry in body.entries) {
              cur[entry.key] = entry.value;
            }
            banners[idx] = cur;
            return FakeHttpClientAdapter.json(cur);
          }
          if (path.startsWith('/v1/admin/banners/') &&
              options.method == 'DELETE') {
            final id = path.split('/').last;
            deletedBannerIds.add(id);
            banners.removeWhere((b) => b['id'] == id);
            return FakeHttpClientAdapter.json(null, statusCode: 204);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.banners.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              photoPickerProvider.overrideWithValue(fakePicker),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Free pickup above ₹300'), findsOneWidget);
        expect(find.text('Sort order 0'), findsOneWidget);

        // 1. Add banner: upload image first, preview shown, then save sends uploaded URL + sortOrder + active.
        await tester.tap(
          find.byKey(const ValueKey<String>('banners-add-button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('banner-image-pick-library')),
        );
        await tester.pumpAndSettle();

        expect(fakePicker.pickCalls, 1);
        expect(uploadedPurpose, 'banner');
        expect(
          find.byKey(const ValueKey<String>('banner-image-preview')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey<String>('banner-title-input')),
          'Festive 20% Off',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('banner-link-input')),
          '/offers',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('banner-sort-input')),
          '3',
        );
        await tester.pump();

        final saveBtn = find.byKey(
          const ValueKey<String>('banner-save-button'),
        );
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('banners-confirm-action-button')),
        );
        await tester.pumpAndSettle();

        expect(createdBannerBody, <String, Object?>{
          'imageUrl': 'https://cdn.irondost.in/banner/2026/12/uploaded-1.webp',
          'title': 'Festive 20% Off',
          'linkUrl': '/offers',
          'sortOrder': 3,
          'isActive': true,
        });
        expect(find.text('Festive 20% Off'), findsOneWidget);
        expect(find.text('Sort order 3'), findsOneWidget);

        // 2. Toggle active on ban-1 sends ONLY {"isActive": false} without resetting sortOrder.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('banners-active-ban-1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('banners-confirm-action-button')),
        );
        await tester.pumpAndSettle();

        expect(patchedBannerBodies.last, <String, Object?>{'isActive': false});

        // 3. Delete banner requires confirm.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('banners-delete-ban-2')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('banners-delete-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(deletedBannerIds, <String>['ban-2']);
      },
    );
  });
}
