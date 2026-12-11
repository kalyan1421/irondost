import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/order_detail/order_detail_screen.dart';
import 'package:irondost_admin/features/photos/photo_picker.dart';
import 'package:irondost_admin/features/photos/photo_strip.dart';
import 'package:irondost_admin/features/photos/photo_upload_controller.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

final Uint8List _kValidPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakePhotoPicker implements PhotoPicker {
  final List<List<PickedPhoto>> queue = <List<PickedPhoto>>[];
  final List<({PhotoPickSource source, int limit})> calls =
      <({PhotoPickSource source, int limit})>[];

  @override
  Future<List<PickedPhoto>> pick({
    required PhotoPickSource source,
    required int limit,
  }) async {
    calls.add((source: source, limit: limit));
    if (queue.isEmpty) return const <PickedPhoto>[];
    return queue.removeAt(0);
  }
}

Widget _wrapPhotoStrip({required PhotoUploadController controller}) {
  return MaterialApp(
    theme: buildTheme(Brightness.light),
    locale: englishLocale,
    supportedLocales: supportedAppLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: PhotoStrip(
          controller: controller,
          title: 'Photos of the clothes',
          hint: 'Take 1 to 5 photos.',
        ),
      ),
    ),
  );
}

void main() {
  group('Shared photo uploader (progress, failure + retry, remove, max count)', () {
    testWidgets(
      '1. reports live upload progress, finishes with uploaded key, and deletes local temp file after upload',
      (tester) async {
        final tempDir = Directory.systemTemp.createTempSync('g34_photo_test_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final tempFile = File('${tempDir.path}/camera_shot_1.jpg')
          ..writeAsBytesSync(_kValidPng);
        expect(tempFile.existsSync(), isTrue);

        final picker = _FakePhotoPicker()
          ..queue.add(<PickedPhoto>[
            PickedPhoto(
              name: 'camera_shot_1.jpg',
              bytes: _kValidPng,
              localTempPath: tempFile.path,
            ),
          ]);

        final uploadGate = Completer<void>();
        RequestOptions? capturedUploadOptions;

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) async {
          expect(options.uri.path, '/v1/admin/uploads/intake-photos');
          expect(options.method, 'POST');
          expect(options.data, isA<FormData>());
          final formData = options.data as FormData;
          expect(formData.files.single.key, 'file');
          capturedUploadOptions = options;
          options.onSendProgress?.call(50, 100);
          await uploadGate.future;
          options.onSendProgress?.call(100, 100);
          return FakeHttpClientAdapter.json(<String, Object?>{
            'key': 'intake/photo-1.webp',
            'url': 'https://cdn.irondost.in/intake/photo-1.webp',
          }, statusCode: 201);
        });

        final dio = buildAdminDio(auth: auth, adapter: adapter);
        addTearDown(dio.close);

        final controller = PhotoUploadController(
          dio: dio,
          picker: picker,
          kind: PhotoUploadKind.intake,
          maxPhotos: 5,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(_wrapPhotoStrip(controller: controller));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));

        expect(capturedUploadOptions, isNotNull);
        expect(picker.calls.single.source, PhotoPickSource.camera);
        expect(controller.items, hasLength(1));
        expect(controller.items.single.status, PhotoUploadStatus.uploading);
        expect(controller.items.single.progress, closeTo(0.5, 0.001));

        final progressBar = tester.widget<LinearProgressIndicator>(
          find.byKey(const ValueKey<String>('photo-progress-0')),
        );
        expect(progressBar.value, closeTo(0.5, 0.001));
        // Temp file still exists while upload is in flight.
        expect(tempFile.existsSync(), isTrue);

        uploadGate.complete();
        await tester.pumpAndSettle();

        expect(controller.items.single.status, PhotoUploadStatus.uploaded);
        expect(controller.uploadedKeys, <String>['intake/photo-1.webp']);
        // Temp file is deleted right after upload succeeds.
        expect(tempFile.existsSync(), isFalse);
      },
    );

    testWidgets(
      '2. shows failure state on upload error and retries cleanly with a fresh FormData',
      (tester) async {
        final tempDir = Directory.systemTemp.createTempSync('g34_retry_test_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final tempFile = File('${tempDir.path}/shot_retry.jpg')
          ..writeAsBytesSync(_kValidPng);

        final picker = _FakePhotoPicker()
          ..queue.add(<PickedPhoto>[
            PickedPhoto(
              name: 'shot_retry.jpg',
              bytes: _kValidPng,
              localTempPath: tempFile.path,
            ),
          ]);

        var attempt = 0;
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          attempt++;
          if (attempt == 1) {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 503,
              'message': 'Storage temporarily unavailable',
            }, statusCode: 503);
          }
          return FakeHttpClientAdapter.json(<String, Object?>{
            'key': 'intake/photo-retried.webp',
            'url': 'https://cdn.irondost.in/intake/photo-retried.webp',
          }, statusCode: 201);
        });

        final dio = buildAdminDio(auth: auth, adapter: adapter);
        addTearDown(dio.close);

        final controller = PhotoUploadController(
          dio: dio,
          picker: picker,
          kind: PhotoUploadKind.intake,
          maxPhotos: 5,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(_wrapPhotoStrip(controller: controller));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('photo-add-library')),
        );
        await tester.pumpAndSettle();

        expect(attempt, 1);
        expect(controller.items.single.status, PhotoUploadStatus.failed);
        expect(controller.uploadedKeys, isEmpty);
        expect(
          find.byKey(const ValueKey<String>('photo-retry-0')),
          findsOneWidget,
        );

        // Tap Retry -> second upload succeeds with a fresh FormData.
        await tester.tap(find.byKey(const ValueKey<String>('photo-retry-0')));
        await tester.pumpAndSettle();

        expect(attempt, 2);
        expect(controller.items.single.status, PhotoUploadStatus.uploaded);
        expect(controller.uploadedKeys, <String>['intake/photo-retried.webp']);
        expect(tempFile.existsSync(), isFalse);
      },
    );

    testWidgets(
      '3. remove drops uploaded or failed photos and enforces max count limit',
      (tester) async {
        final picker = _FakePhotoPicker()
          // Picker returns 4 photos even though maxPhotos is 3 (platforms may ignore limit).
          ..queue.add(<PickedPhoto>[
            PickedPhoto(name: 'p1.jpg', bytes: _kValidPng),
            PickedPhoto(name: 'p2.jpg', bytes: _kValidPng),
            PickedPhoto(name: 'p3.jpg', bytes: _kValidPng),
            PickedPhoto(name: 'p4.jpg', bytes: _kValidPng),
          ])
          ..queue.add(<PickedPhoto>[
            PickedPhoto(name: 'p5.jpg', bytes: _kValidPng),
          ]);

        var uploadSeq = 0;
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          expect(options.uri.path, '/v1/admin/uploads/delivery-photos');
          uploadSeq++;
          return FakeHttpClientAdapter.json(<String, Object?>{
            'key': 'delivery/admin-1/p$uploadSeq.webp',
            'url': 'https://cdn.irondost.in/delivery/admin-1/p$uploadSeq.webp',
          }, statusCode: 201);
        });

        final dio = buildAdminDio(auth: auth, adapter: adapter);
        addTearDown(dio.close);

        final controller = PhotoUploadController(
          dio: dio,
          picker: picker,
          kind: PhotoUploadKind.delivery,
          maxPhotos: 3,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(_wrapPhotoStrip(controller: controller));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('photo-add-library')),
        );
        await tester.pumpAndSettle();

        // Capped at maxPhotos (3) with max-count notice shown; camera/library buttons hidden at capacity.
        expect(controller.items, hasLength(3));
        expect(controller.uploadedKeys, <String>[
          'delivery/admin-1/p1.webp',
          'delivery/admin-1/p2.webp',
          'delivery/admin-1/p3.webp',
        ]);
        expect(
          find.byKey(const ValueKey<String>('photo-limit-notice')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('photo-add-camera')),
          findsNothing,
        );

        // Remove middle photo (index 1 -> p2) -> frees 1 slot and hides capacity block.
        await tester.tap(find.byKey(const ValueKey<String>('photo-remove-1')));
        await tester.pumpAndSettle();

        expect(controller.items, hasLength(2));
        expect(controller.uploadedKeys, <String>[
          'delivery/admin-1/p1.webp',
          'delivery/admin-1/p3.webp',
        ]);
        expect(
          find.byKey(const ValueKey<String>('photo-add-camera')),
          findsOneWidget,
        );

        // Add one more photo to reach 3 again.
        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pumpAndSettle();
        expect(controller.uploadedKeys, <String>[
          'delivery/admin-1/p1.webp',
          'delivery/admin-1/p3.webp',
          'delivery/admin-1/p4.webp',
        ]);
      },
    );

    testWidgets(
      '4. Delivery flow sends uploaded delivery proof photos as photoKeys',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final picker = _FakePhotoPicker()
          ..queue.add(<PickedPhoto>[
            PickedPhoto(name: 'door.jpg', bytes: _kValidPng),
          ]);

        var status = 'OUT_FOR_DELIVERY';
        Map<String, Object?>? statusBody;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-proof' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-proof',
                orderNumber: 'ID00499',
                status: status,
                totalPaise: 15000,
                paidPaise: 15000,
                amountDuePaise: 0,
                dueState: 'NONE',
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
              ),
            );
          }
          if (options.uri.path == '/v1/admin/uploads/delivery-photos' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'delivery/admin-1/door-proof.webp',
              'url':
                  'https://cdn.irondost.in/delivery/admin-1/door-proof.webp',
            }, statusCode: 201);
          }
          if (options.uri.path == '/v1/admin/orders/ord-proof/status' &&
              options.method == 'POST') {
            statusBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            status = 'DELIVERED';
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-proof',
                orderNumber: 'ID00499',
                status: status,
                totalPaise: 15000,
                paidPaise: 15000,
                amountDuePaise: 0,
                dueState: 'NONE',
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          ProviderScope(
            retry: noAutomaticRetry,
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              photoPickerProvider.overrideWithValue(picker),
            ],
            child: MaterialApp(
              theme: buildTheme(Brightness.light),
              locale: englishLocale,
              supportedLocales: supportedAppLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const OrderDetailScreen(orderId: 'ord-proof'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '4821',
        );
        await tester.pump();

        final takePhotoBtn = find.byKey(
          const ValueKey<String>('photo-add-camera'),
        );
        await tester.ensureVisible(takePhotoBtn);
        await tester.tap(takePhotoBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(statusBody, <String, Object?>{
          'status': 'DELIVERED',
          'code': '4821',
          'photoKeys': <Object?>['delivery/admin-1/door-proof.webp'],
        });
      },
    );

    testWidgets(
      '5. Delivering with money still due sends the proof photos too',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final picker = _FakePhotoPicker()
          ..queue.add(<PickedPhoto>[
            PickedPhoto(name: 'door.jpg', bytes: _kValidPng),
          ]);

        var status = 'OUT_FOR_DELIVERY';
        Map<String, Object?>? duesBody;
        var statusEndpointCalled = false;

        Map<String, Object?> order() => testOrderJson(
          id: 'ord-dues-proof',
          orderNumber: 'ID00500',
          status: status,
          totalPaise: 32000,
          paidPaise: 0,
          amountDuePaise: 32000,
          dueState: status == 'DELIVERED'
              ? 'DUE_AFTER_DELIVERY'
              : 'PAY_AT_DELIVERY',
        );

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/orders/ord-dues-proof' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(order());
          }
          if (path == '/v1/admin/uploads/delivery-photos' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'delivery/admin-1/dues-proof.webp',
              'url': 'https://cdn.irondost.in/delivery/admin-1/dues-proof.webp',
            }, statusCode: 201);
          }
          if (path == '/v1/admin/orders/ord-dues-proof/status') {
            statusEndpointCalled = true;
            return FakeHttpClientAdapter.json(null, statusCode: 500);
          }
          if (path == '/v1/admin/orders/ord-dues-proof/deliver-with-dues' &&
              options.method == 'POST') {
            duesBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            status = 'DELIVERED';
            return FakeHttpClientAdapter.json(order());
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          ProviderScope(
            retry: noAutomaticRetry,
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              photoPickerProvider.overrideWithValue(picker),
            ],
            child: MaterialApp(
              theme: buildTheme(Brightness.light),
              locale: englishLocale,
              supportedLocales: supportedAppLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const OrderDetailScreen(orderId: 'ord-dues-proof'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '4821',
        );
        await tester.pump();

        final takePhotoBtn = find.byKey(
          const ValueKey<String>('photo-add-camera'),
        );
        await tester.ensureVisible(takePhotoBtn);
        await tester.tap(takePhotoBtn);
        await tester.pumpAndSettle();

        final unpaidOption = find.byKey(
          const ValueKey<String>('delivery-pay-unpaid'),
        );
        await tester.ensureVisible(unpaidOption);
        await tester.tap(unpaidOption);
        await tester.pumpAndSettle();
        expect(find.textContaining('not attached'), findsNothing);

        final duesReasonInput = find.byKey(
          const ValueKey<String>('delivery-dues-reason-input'),
        );
        await tester.ensureVisible(duesReasonInput);
        await tester.enterText(duesReasonInput, 'Pays at the shop on Friday');
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(statusEndpointCalled, isFalse);
        expect(duesBody, <String, Object?>{
          'reason': 'Pays at the shop on Friday',
          'code': '4821',
          'photoKeys': <Object?>['delivery/admin-1/dues-proof.webp'],
        });
      },
    );
  });
}
