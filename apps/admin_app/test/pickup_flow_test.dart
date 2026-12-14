import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/order_detail/order_detail_screen.dart';
import 'package:irondost_admin/features/photos/photo_picker.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

final Uint8List _kValidPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakePhotoPicker implements PhotoPicker {
  _FakePhotoPicker([List<List<PickedPhoto>>? batches]) {
    if (batches != null) queue.addAll(batches);
  }

  final List<List<PickedPhoto>> queue = <List<PickedPhoto>>[];

  @override
  Future<List<PickedPhoto>> pick({
    required PhotoPickSource source,
    required int limit,
  }) async {
    if (queue.isEmpty) return const <PickedPhoto>[];
    return queue.removeAt(0);
  }
}

Widget _buildPickupHarness({
  required String orderId,
  required AuthRepository auth,
  required FakeHttpClientAdapter adapter,
  required PhotoPicker picker,
  RealtimeSource? realtime,
}) {
  return ProviderScope(
    key: UniqueKey(),
    retry: noAutomaticRetry,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      httpClientAdapterProvider.overrideWithValue(adapter),
      photoPickerProvider.overrideWithValue(picker),
      if (realtime != null) realtimeSourceProvider.overrideWithValue(realtime),
    ],
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      locale: englishLocale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: OrderDetailScreen(orderId: orderId),
    ),
  );
}

Map<String, Object?> _quoteResponse({
  required int revision,
  required int oldTotalPaise,
  required int newTotalPaise,
  required List<Map<String, Object?>> lines,
}) {
  return <String, Object?>{
    'revision': revision,
    'oldTotalPaise': oldTotalPaise,
    'newTotalPaise': newTotalPaise,
    'subtotalPaise': newTotalPaise,
    'discountPaise': 0,
    'deliveryFeePaise': 0,
    'oldDeliveryFeePaise': 0,
    'expressFeePaise': 0,
    'oldExpressFeePaise': 0,
    'requiresApproval': newTotalPaise > oldTotalPaise,
    'lines': lines,
  };
}

void main() {
  group('Part A — Pickup flow & items quoting', () {
    testWidgets(
      '1. confirm button "Picked up" is blocked with no photo and shows reason',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-p-nophoto' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-nophoto',
                orderNumber: 'ID00501',
                status: 'PENDING',
              ),
              'revision': 1,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-nophoto',
            auth: auth,
            adapter: adapter,
            picker: _FakePhotoPicker(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        final confirmFinder = find.byKey(
          const ValueKey<String>('pickup-confirm-button'),
        );
        expect(confirmFinder, findsOneWidget);
        expect(
          find.descendant(of: confirmFinder, matching: find.text('Picked up')),
          findsOneWidget,
        );
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);
        expect(find.text('Add a photo of the clothes first'), findsOneWidget);
      },
    );

    testWidgets(
      '2. confirm button "Picked up" is blocked when pieces counted is 0 and shows reason',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final picker = _FakePhotoPicker(<List<PickedPhoto>>[
          <PickedPhoto>[PickedPhoto(name: 'bag.jpg', bytes: _kValidPng)],
        ]);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-p-zero' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-zero',
                orderNumber: 'ID00502',
                status: 'PICKUP_ASSIGNED',
                items: const <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'line-1',
                    'catalogItemId': 'cat-shirt',
                    'name': 'Cotton Shirt',
                    'unit': 'PIECE',
                    'unitPricePaise': 5000,
                    'quantity': 1,
                    'lineTotalPaise': 5000,
                  },
                ],
                subtotalPaise: 5000,
                totalPaise: 5000,
                amountDuePaise: 5000,
              ),
              'revision': 1,
            });
          }
          if (options.uri.path == '/v1/admin/uploads/intake-photos' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'intake/bag-1.webp',
              'url': 'https://cdn.irondost.in/intake/bag-1.webp',
            }, statusCode: 201);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-zero',
            auth: auth,
            adapter: adapter,
            picker: picker,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        // Upload 1 photo -> confirm becomes enabled because pieces starts at 1.
        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pumpAndSettle();

        final confirmFinder = find.byKey(
          const ValueKey<String>('pickup-confirm-button'),
        );
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNotNull);

        // Step pieces down from 1 to 0 -> blocked with reason.
        final minusFinder = find.byKey(
          const ValueKey<String>('pickup-pieces-minus'),
        );
        await tester.ensureVisible(minusFinder);
        await tester.tap(minusFinder);
        await tester.pumpAndSettle();

        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);
        expect(find.text('Count at least 1 piece'), findsWidgets);
      },
    );

    testWidgets(
      '3. confirm button is blocked while waiting for price approval and unblocks live on order.updated',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final realtime = FakeRealtimeSource();

        final picker = _FakePhotoPicker(<List<PickedPhoto>>[
          <PickedPhoto>[PickedPhoto(name: 'clothes.jpg', bytes: _kValidPng)],
        ]);

        var adjustmentApproved = false;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-p-approval' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-approval',
                orderNumber: 'ID00503',
                status: 'PICKUP_ASSIGNED',
                totalPaise: adjustmentApproved ? 20000 : 15000,
                subtotalPaise: adjustmentApproved ? 20000 : 15000,
                amountDuePaise: adjustmentApproved ? 20000 : 15000,
              ),
              'revision': adjustmentApproved ? 3 : 2,
              'adjustments': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'adj-1',
                  'status': adjustmentApproved
                      ? 'APPROVED'
                      : 'PENDING_CUSTOMER',
                  'reason': 'Item count updated after collection',
                  'oldTotalPaise': 15000,
                  'newTotalPaise': 20000,
                  'subtotalPaise': 20000,
                  'discountPaise': 0,
                  'deliveryFeePaise': 0,
                  'expressFeePaise': 0,
                  'itemsBefore': const <Map<String, Object?>>[],
                  'itemsAfter': const <Map<String, Object?>>[
                    <String, Object?>{
                      'catalogItemId': 'cat-shirt',
                      'name': 'Cotton Shirt',
                      'unit': 'PIECE',
                      'unitPricePaise': 5000,
                      'quantity': 4,
                      'lineTotalPaise': 20000,
                    },
                  ],
                  'expiresAt': '2026-12-10T03:30:00.000Z',
                  'decidedAt': adjustmentApproved
                      ? '2026-12-09T04:10:00.000Z'
                      : null,
                  'createdAt': '2026-12-09T04:00:00.000Z',
                },
              ],
            });
          }
          if (options.uri.path == '/v1/admin/uploads/intake-photos' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'intake/clothes-1.webp',
              'url': 'https://cdn.irondost.in/intake/clothes-1.webp',
            }, statusCode: 201);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-approval',
            auth: auth,
            adapter: adapter,
            picker: picker,
            realtime: realtime,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        // Add required photo so only price approval blocks the step.
        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pumpAndSettle();

        final confirmFinder = find.byKey(
          const ValueKey<String>('pickup-confirm-button'),
        );
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);
        expect(find.text("Waiting for the customer's OK"), findsWidgets);

        // Customer approves in their app -> order.updated unblocks "Picked up".
        adjustmentApproved = true;
        realtime.latestConnection.eventsController.add(
          const OrderUpdatedEvent(
            orderId: 'ord-p-approval',
            status: OrderStatus.pickupAssigned,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNotNull);
      },
    );

    testWidgets(
      '4. items quote shows new total; higher total shows plain approval message and requests approval',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var pendingCreated = false;
        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-p-quote' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-quote',
                orderNumber: 'ID00504',
                status: 'PICKUP_ASSIGNED',
                subtotalPaise: 15000,
                totalPaise: 15000,
                amountDuePaise: 15000,
              ),
              'revision': 1,
            });
          }
          if (options.uri.path == '/v1/admin/orders/ord-p-quote/items/quote' &&
              options.method == 'POST') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final items = body['items']! as List<Object?>;
            final first = items.first! as Map<String, Object?>;
            final qty = (first['quantity']! as num).toInt();
            final newTotal = qty * 5000;
            return FakeHttpClientAdapter.json(
              _quoteResponse(
                revision: 1,
                oldTotalPaise: 15000,
                newTotalPaise: newTotal,
                lines: <Map<String, Object?>>[
                  <String, Object?>{
                    'catalogItemId': 'cat-shirt',
                    'name': 'Cotton Shirt',
                    'unit': 'PIECE',
                    'unitPricePaise': 5000,
                    'quantity': qty,
                    'lineTotalPaise': newTotal,
                  },
                ],
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-p-quote/items' &&
              options.method == 'PUT') {
            pendingCreated = true;
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-quote',
                orderNumber: 'ID00504',
                status: 'PICKUP_ASSIGNED',
                subtotalPaise: 15000,
                totalPaise: 15000,
                amountDuePaise: 15000,
              ),
              'revision': 2,
              'adjustments': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'adj-new',
                  'status': 'PENDING_CUSTOMER',
                  'reason': 'Item count updated after collection',
                  'oldTotalPaise': 15000,
                  'newTotalPaise': 20000,
                  'subtotalPaise': 20000,
                  'discountPaise': 0,
                  'deliveryFeePaise': 0,
                  'expressFeePaise': 0,
                  'itemsBefore': const <Map<String, Object?>>[],
                  'itemsAfter': const <Map<String, Object?>>[
                    <String, Object?>{
                      'catalogItemId': 'cat-shirt',
                      'name': 'Cotton Shirt',
                      'unit': 'PIECE',
                      'unitPricePaise': 5000,
                      'quantity': 4,
                      'lineTotalPaise': 20000,
                    },
                  ],
                  'expiresAt': '2026-12-10T03:30:00.000Z',
                  'decidedAt': null,
                  'createdAt': '2026-12-09T04:00:00.000Z',
                },
              ],
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-quote',
            auth: auth,
            adapter: adapter,
            picker: _FakePhotoPicker(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        // Lower quantity: 3 -> 2 (₹150 -> ₹100) shows new total without approval message.
        final itemMinus = find.byKey(
          const ValueKey<String>('pickup-item-minus-cat-shirt'),
        );
        await tester.ensureVisible(itemMinus);
        await tester.tap(itemMinus);
        await tester.pumpAndSettle();

        expect(find.text('New total: ₹100 (was ₹150)'), findsOneWidget);
        expect(
          find.textContaining('The customer must approve it in the app'),
          findsNothing,
        );

        // Increase quantity: 2 -> 4 (₹150 -> ₹200) shows exact higher-total approval message.
        final itemPlus = find.byKey(
          const ValueKey<String>('pickup-item-plus-cat-shirt'),
        );
        await tester.ensureVisible(itemPlus);
        await tester.tap(itemPlus);
        await tester.pumpAndSettle();
        await tester.tap(itemPlus);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'The total goes up from ₹150 to ₹200. The customer must approve it in the app before pickup.',
          ),
          findsOneWidget,
        );

        // Send price approval -> API returns PENDING_CUSTOMER -> shows "Waiting for the customer's OK".
        final requestBtn = find.byKey(
          const ValueKey<String>('pickup-request-approval-button'),
        );
        await tester.ensureVisible(requestBtn);
        await tester.tap(requestBtn);
        await tester.pumpAndSettle();

        expect(pendingCreated, isTrue);
        expect(find.text("Waiting for the customer's OK"), findsWidgets);
      },
    );

    testWidgets(
      '5a. happy path with changed items calls upload -> PUT /items -> PUT /intake -> POST /status in order',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final picker = _FakePhotoPicker(<List<PickedPhoto>>[
          <PickedPhoto>[PickedPhoto(name: 'pickup1.jpg', bytes: _kValidPng)],
        ]);

        final callLog = <String>[];
        Map<String, Object?>? itemsBody;
        Map<String, Object?>? intakeBody;
        Map<String, Object?>? statusBody;
        var currentStatus = 'PICKUP_ASSIGNED';

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          final method = options.method;

          if (path == '/v1/admin/orders/ord-p-happy' && method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-happy',
                orderNumber: 'ID00505',
                status: currentStatus,
                subtotalPaise: 15000,
                totalPaise: 15000,
                amountDuePaise: 15000,
              ),
              'revision': 4,
            });
          }
          if (path == '/v1/admin/uploads/intake-photos' && method == 'POST') {
            callLog.add('upload');
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'intake/happy-1.webp',
              'url': 'https://cdn.irondost.in/intake/happy-1.webp',
            }, statusCode: 201);
          }
          if (path == '/v1/admin/orders/ord-p-happy/items/quote' &&
              method == 'POST') {
            return FakeHttpClientAdapter.json(
              _quoteResponse(
                revision: 4,
                oldTotalPaise: 15000,
                newTotalPaise: 10000,
                lines: const <Map<String, Object?>>[
                  <String, Object?>{
                    'catalogItemId': 'cat-shirt',
                    'name': 'Cotton Shirt',
                    'unit': 'PIECE',
                    'unitPricePaise': 5000,
                    'quantity': 2,
                    'lineTotalPaise': 10000,
                  },
                ],
              ),
            );
          }
          if (path == '/v1/admin/orders/ord-p-happy/items' && method == 'PUT') {
            callLog.add('items');
            itemsBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-happy',
                orderNumber: 'ID00505',
                status: currentStatus,
                subtotalPaise: 10000,
                totalPaise: 10000,
                amountDuePaise: 10000,
              ),
              'revision': 5,
            });
          }
          if (path == '/v1/admin/orders/ord-p-happy/intake' &&
              method == 'PUT') {
            callLog.add('intake');
            intakeBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-happy',
                orderNumber: 'ID00505',
                status: currentStatus,
                subtotalPaise: 10000,
                totalPaise: 10000,
                amountDuePaise: 10000,
              ),
              'revision': 5,
            });
          }
          if (path == '/v1/admin/orders/ord-p-happy/status' &&
              method == 'POST') {
            callLog.add('status');
            statusBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            currentStatus = 'PICKED_UP';
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-happy',
                orderNumber: 'ID00505',
                status: currentStatus,
                subtotalPaise: 10000,
                totalPaise: 10000,
                amountDuePaise: 10000,
              ),
              'revision': 5,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-happy',
            auth: auth,
            adapter: adapter,
            picker: picker,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        // 1. Upload photo.
        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pumpAndSettle();

        // 2. Set pieces = 2 and enter a pickup note.
        final piecesMinus = find.byKey(
          const ValueKey<String>('pickup-pieces-minus'),
        );
        await tester.ensureVisible(piecesMinus);
        await tester.tap(piecesMinus);
        await tester.pump();

        final noteInput = find.byKey(
          const ValueKey<String>('pickup-note-input'),
        );
        await tester.ensureVisible(noteInput);
        await tester.enterText(noteInput, '  1 collar button loose  ');
        await tester.pump();

        // 3. Change items (3 shirts -> 2 shirts, ₹150 -> ₹100).
        final itemMinus = find.byKey(
          const ValueKey<String>('pickup-item-minus-cat-shirt'),
        );
        await tester.ensureVisible(itemMinus);
        await tester.tap(itemMinus);
        await tester.pumpAndSettle();

        // 4. Confirm "Picked up".
        await tester.tap(
          find.byKey(const ValueKey<String>('pickup-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(callLog, <String>['upload', 'items', 'intake', 'status']);
        expect(itemsBody, <String, Object?>{
          'expectedRevision': 4,
          'items': <Object?>[
            <String, Object?>{'catalogItemId': 'cat-shirt', 'quantity': 2},
          ],
        });
        expect(intakeBody, <String, Object?>{
          'count': 2,
          'note': '1 collar button loose',
          'photoKeys': <Object?>['intake/happy-1.webp'],
        });
        expect(statusBody, <String, Object?>{'status': 'PICKED_UP'});

        // Returned to OrderDetailScreen, now showing Picked up ("Mark at workshop").
        expect(find.byType(OrderDetailScreen), findsOneWidget);
        expect(find.text('Mark at workshop'), findsOneWidget);
      },
    );

    testWidgets(
      '5b. happy path without item changes skips PUT /items and calls upload -> intake -> status',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final picker = _FakePhotoPicker(<List<PickedPhoto>>[
          <PickedPhoto>[PickedPhoto(name: 'pickup2.jpg', bytes: _kValidPng)],
        ]);

        final callLog = <String>[];
        var currentStatus = 'PENDING';

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          final method = options.method;

          if (path == '/v1/admin/orders/ord-p-noedit' && method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-noedit',
                orderNumber: 'ID00506',
                status: currentStatus,
              ),
              'revision': 1,
            });
          }
          if (path == '/v1/admin/uploads/intake-photos' && method == 'POST') {
            callLog.add('upload');
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'intake/noedit-1.webp',
              'url': 'https://cdn.irondost.in/intake/noedit-1.webp',
            }, statusCode: 201);
          }
          if (path == '/v1/admin/orders/ord-p-noedit/items' &&
              method == 'PUT') {
            callLog.add('items');
            return FakeHttpClientAdapter.json(null, statusCode: 500);
          }
          if (path == '/v1/admin/orders/ord-p-noedit/intake' &&
              method == 'PUT') {
            callLog.add('intake');
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-noedit',
                orderNumber: 'ID00506',
                status: currentStatus,
              ),
              'revision': 1,
            });
          }
          if (path == '/v1/admin/orders/ord-p-noedit/status' &&
              method == 'POST') {
            callLog.add('status');
            currentStatus = 'PICKED_UP';
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-noedit',
                orderNumber: 'ID00506',
                status: currentStatus,
              ),
              'revision': 1,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-noedit',
            auth: auth,
            adapter: adapter,
            picker: picker,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('pickup-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(callLog, <String>['upload', 'intake', 'status']);
      },
    );

    testWidgets(
      '6. failed PUT /intake keeps uploaded photos, stops before POST /status, and shows step error',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final picker = _FakePhotoPicker(<List<PickedPhoto>>[
          <PickedPhoto>[PickedPhoto(name: 'keep.jpg', bytes: _kValidPng)],
        ]);

        final callLog = <String>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          final method = options.method;

          if (path == '/v1/admin/orders/ord-p-fail' && method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-fail',
                orderNumber: 'ID00507',
                status: 'PICKUP_ASSIGNED',
              ),
              'revision': 1,
            });
          }
          if (path == '/v1/admin/uploads/intake-photos' && method == 'POST') {
            callLog.add('upload');
            return FakeHttpClientAdapter.json(<String, Object?>{
              'key': 'intake/keep-1.webp',
              'url': 'https://cdn.irondost.in/intake/keep-1.webp',
            }, statusCode: 201);
          }
          if (path == '/v1/admin/orders/ord-p-fail/intake' && method == 'PUT') {
            callLog.add('intake');
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 409,
              'code': 'INTAKE_NOT_ALLOWED',
              'message':
                  'The pickup count can be recorded from pickup assignment until processing',
            }, statusCode: 409);
          }
          if (path == '/v1/admin/orders/ord-p-fail/status' &&
              method == 'POST') {
            callLog.add('status');
            return FakeHttpClientAdapter.json(null, statusCode: 200);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-fail',
            auth: auth,
            adapter: adapter,
            picker: picker,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('photo-add-camera')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('photo-tile-0')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('pickup-confirm-button')),
        );
        await tester.pumpAndSettle();

        // Did NOT call POST /status after PUT /intake failed.
        expect(callLog, <String>['upload', 'intake']);
        // Uploaded photo is kept on screen and ready to retry confirm without re-taking photos.
        expect(
          find.byKey(const ValueKey<String>('photo-tile-0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('pickup-error-banner')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Could not save pickup count and photos: The pickup count can be recorded from pickup assignment until processing',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '7. Add item opens active catalog sheet, quotes combined items, and Remove keeps at least 1 item',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-p-cat' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              ...testOrderJson(
                id: 'ord-p-cat',
                orderNumber: 'ID00508',
                status: 'PICKUP_ASSIGNED',
                subtotalPaise: 5000,
                totalPaise: 5000,
                amountDuePaise: 5000,
                items: const <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'line-1',
                    'catalogItemId': 'cat-shirt',
                    'name': 'Cotton Shirt',
                    'unit': 'PIECE',
                    'unitPricePaise': 5000,
                    'quantity': 1,
                    'lineTotalPaise': 5000,
                  },
                ],
              ),
              'revision': 1,
            });
          }
          if (options.uri.path == '/v1/admin/catalog' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<Map<String, Object?>>[
              <String, Object?>{
                'id': 'cat-group-1',
                'name': 'Steam Iron',
                'slug': 'steam-iron',
                'imageUrl': null,
                'sortOrder': 1,
                'isActive': true,
                'turnaroundHours': 24,
                'customTurnaroundHours': null,
                'expressAllowed': true,
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'cat-trouser',
                    'categoryId': 'cat-group-1',
                    'name': 'Formal Trousers',
                    'description': null,
                    'unit': 'PIECE',
                    'pricePaise': 6000,
                    'offerPricePaise': null,
                    'effectivePricePaise': 6000,
                    'imageUrl': null,
                    'sortOrder': 1,
                    'isActive': true,
                  },
                  <String, Object?>{
                    'id': 'cat-inactive',
                    'categoryId': 'cat-group-1',
                    'name': 'Retired Item',
                    'description': null,
                    'unit': 'PIECE',
                    'pricePaise': 9000,
                    'offerPricePaise': null,
                    'effectivePricePaise': 9000,
                    'imageUrl': null,
                    'sortOrder': 2,
                    'isActive': false,
                  },
                ],
              },
            ]);
          }
          if (options.uri.path == '/v1/admin/orders/ord-p-cat/items/quote' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(
              _quoteResponse(
                revision: 1,
                oldTotalPaise: 5000,
                newTotalPaise: 11000,
                lines: const <Map<String, Object?>>[
                  <String, Object?>{
                    'catalogItemId': 'cat-shirt',
                    'name': 'Cotton Shirt',
                    'unit': 'PIECE',
                    'unitPricePaise': 5000,
                    'quantity': 1,
                    'lineTotalPaise': 5000,
                  },
                  <String, Object?>{
                    'catalogItemId': 'cat-trouser',
                    'name': 'Formal Trousers',
                    'unit': 'PIECE',
                    'unitPricePaise': 6000,
                    'quantity': 1,
                    'lineTotalPaise': 6000,
                  },
                ],
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildPickupHarness(
            orderId: 'ord-p-cat',
            auth: auth,
            adapter: adapter,
            picker: _FakePhotoPicker(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        // With 1 item, remove button is disabled.
        final removeShirt = find.byKey(
          const ValueKey<String>('pickup-item-remove-cat-shirt'),
        );
        expect(tester.widget<IconButton>(removeShirt).onPressed, isNull);

        // Tap Add item -> catalog sheet opens showing active items only.
        final addBtn = find.byKey(
          const ValueKey<String>('pickup-add-item-button'),
        );
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        expect(find.text('Formal Trousers'), findsOneWidget);
        expect(find.text('Retired Item'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('pickup-catalog-item-cat-trouser')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Formal Trousers'), findsOneWidget);
        expect(
          find.text(
            'The total goes up from ₹50 to ₹110. The customer must approve it in the app before pickup.',
          ),
          findsOneWidget,
        );

        // Remove Formal Trousers -> returns to original single item, no longer dirty.
        final removeTrouser = find.byKey(
          const ValueKey<String>('pickup-item-remove-cat-trouser'),
        );
        await tester.ensureVisible(removeTrouser);
        await tester.tap(removeTrouser);
        await tester.pumpAndSettle();

        expect(find.text('Formal Trousers'), findsNothing);
      },
    );
  });
}
