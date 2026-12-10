import 'dart:convert';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/crash_log.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/push/device_registrar.dart';
import 'package:irondost_admin/features/push/push_handler.dart';
import 'package:irondost_admin/features/push/push_source.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

class _FakeRealtimeSource implements RealtimeSource {
  final List<_FakeRealtimeConnection> connections = <_FakeRealtimeConnection>[];

  @override
  RealtimeConnection connect() {
    final conn = _FakeRealtimeConnection();
    connections.add(conn);
    return conn;
  }
}

class _FakeRealtimeConnection implements RealtimeConnection {
  final StreamController<RealtimeEvent> eventsController =
      StreamController<RealtimeEvent>.broadcast();
  final StreamController<bool> connectedController =
      StreamController<bool>.broadcast();
  bool disposed = false;

  @override
  Stream<RealtimeEvent> get events => eventsController.stream;

  @override
  Stream<bool> get connectionChanges => connectedController.stream;

  @override
  void dispose() {
    disposed = true;
    unawaited(eventsController.close());
    unawaited(connectedController.close());
  }
}

class _FakePushSource implements PushSource {
  final StreamController<PushMessage> foregroundController =
      StreamController<PushMessage>.broadcast();
  final StreamController<PushMessage> openedController =
      StreamController<PushMessage>.broadcast();
  final StreamController<String> tokenRefreshController =
      StreamController<String>.broadcast();

  PushMessage? initialMessage;
  PushPermission currentPermission = PushPermission.notDetermined;
  PushPermission requestResult = PushPermission.granted;
  String? currentToken = 'fcm-token-1';
  int requestCalls = 0;

  void close() {
    unawaited(foregroundController.close());
    unawaited(openedController.close());
    unawaited(tokenRefreshController.close());
  }

  @override
  Stream<PushMessage> get foreground => foregroundController.stream;

  @override
  Stream<PushMessage> get opened => openedController.stream;

  @override
  Future<PushMessage?> launchedBy() async => initialMessage;

  @override
  Future<PushPermission> permission() async => currentPermission;

  @override
  Future<PushPermission> request() async {
    requestCalls++;
    currentPermission = requestResult;
    return requestResult;
  }

  @override
  Future<String?> getToken() async => currentToken;

  @override
  Stream<String> get onTokenRefresh => tokenRefreshController.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(CrashLog.resetForTest);

  group('Realtime events & connection lifecycle', () {
    test('parses OrderUpdatedEvent and IssueUpdatedEvent and disconnects on sign-out', () async {
      final orderEvent = OrderUpdatedEvent.fromJson(<Object?, Object?>{
        'orderId': 'ord-101',
        'orderNumber': 'ID00101',
        'status': 'PROCESSING',
        'reason': 'status_changed',
      });
      expect(orderEvent.orderId, 'ord-101');
      expect(orderEvent.orderNumber, 'ID00101');
      expect(orderEvent.status, OrderStatus.processing);
      expect(orderEvent.reason, 'status_changed');

      final issueEvent = IssueUpdatedEvent.fromJson(<Object?, Object?>{
        'orderId': 'ord-101',
        'issueId': 'iss-9',
      });
      expect(issueEvent.orderId, 'ord-101');
      expect(issueEvent.issueId, 'iss-9');

      final auth = FakeAuthRepository.signedIn();
      final source = _FakeRealtimeSource();
      final container = ProviderContainer(
        retry: noAutomaticRetry,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          realtimeSourceProvider.overrideWithValue(source),
        ],
      );
      addTearDown(() {
        container.dispose();
        auth.dispose();
      });

      final received = <RealtimeEvent>[];
      final sub = container.listen<AsyncValue<RealtimeEvent>>(
        realtimeEventsProvider,
        (_, next) {
          if (next.hasValue) received.add(next.requireValue);
        },
      );
      addTearDown(sub.close);

      expect(source.connections, hasLength(1));
      final conn = source.connections.single;
      expect(container.read(realtimeConnectedProvider), isFalse);

      conn.connectedController.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(realtimeConnectedProvider), isTrue);

      conn.eventsController
        ..add(orderEvent)
        ..add(issueEvent);
      await Future<void>.delayed(Duration.zero);
      expect(received, hasLength(2));
      expect(received.first, isA<OrderUpdatedEvent>());
      expect(received.last, isA<IssueUpdatedEvent>());

      await auth.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(conn.disposed, isTrue);
      expect(container.read(realtimeConnectedProvider), isFalse);
    });

    testWidgets(
      'signing out while the live-updates status is watched reports no error',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        final source = _FakeRealtimeSource();
        final container = ProviderContainer(
          retry: noAutomaticRetry,
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            realtimeSourceProvider.overrideWithValue(source),
          ],
        );
        addTearDown(() {
          container.dispose();
          auth.dispose();
        });

        final seen = <RealtimeStatus>[];
        final sub = container.listen<RealtimeStatus>(
          realtimeStatusProvider,
          (_, next) => seen.add(next),
          fireImmediately: true,
        );
        addTearDown(sub.close);

        source.connections.single.connectedController.add(true);
        await tester.pump();
        expect(
          container.read(realtimeStatusProvider),
          RealtimeStatus.connected,
        );

        await auth.signOut();
        await tester.pump();
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(container.read(realtimeStatusProvider), RealtimeStatus.off);
        expect(seen.last, RealtimeStatus.off);
        container.dispose();
        await tester.pump(const Duration(minutes: 1));
      },
    );
  });

  group('Push notifications & deep linking', () {
    test('requests permission once after sign-in, registers ADMIN device, updates on refresh, removes on sign-out', () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      const storage = FlutterSecureStorage();
      final pushSource = _FakePushSource();
      addTearDown(pushSource.close);

      final auth = FakeAuthRepository.signedIn(token: 'admin-token');
      addTearDown(auth.dispose);

      final registeredTokens = <String>[];
      final removedTokens = <String>[];

      final adapter = FakeHttpClientAdapter((options) {
        // As sent on the wire: enums become their JSON strings.
        final Object? body = jsonDecode(jsonEncode(options.data));
        if (options.uri.path == '/v1/me/devices' &&
            body is Map<Object?, Object?>) {
          expect(body['app'], 'ADMIN');
          registeredTokens.add(body['fcmToken']! as String);
          return FakeHttpClientAdapter.json(null, statusCode: 204);
        }
        if (options.uri.path == '/v1/me/devices/remove' &&
            body is Map<Object?, Object?>) {
          removedTokens.add(body['fcmToken']! as String);
          return FakeHttpClientAdapter.json(null, statusCode: 204);
        }
        throw StateError('Unexpected path ${options.uri.path}');
      });

      final dio = buildAdminDio(
        auth: auth,
        baseUrl: 'https://api.irondost.in',
        adapter: adapter,
      );
      addTearDown(dio.close);

      final registrar = DeviceRegistrar(
        api: () => IronDostAdminApi(dio),
        pushSource: pushSource,
        storage: storage,
        firebaseEnabled: true,
        platformOverride: DevicePlatform.ios,
      );
      addTearDown(registrar.dispose);

      await registrar.activateForSignedInAdmin();
      expect(pushSource.requestCalls, 1);
      expect(registeredTokens, <String>['fcm-token-1']);

      // If permission was denied later or re-checked when still notDetermined, never prompts twice.
      pushSource.currentPermission = PushPermission.notDetermined;
      await registrar.activateForSignedInAdmin();
      expect(pushSource.requestCalls, 1);

      // Token refresh updates registration.
      pushSource.tokenRefreshController.add('fcm-token-2');
      // The refresh is sent in the background through the auth interceptor; let it finish.
      await pumpEventQueue();
      expect(registeredTokens, <String>['fcm-token-1', 'fcm-token-2']);

      // Sign-out removes the latest registered token.
      await registrar.unregister();
      expect(removedTokens, <String>['fcm-token-2']);
    });

    test(
      'routeForAdminPush accepts safe orderIds and rejects malformed paths',
      () {
        expect(
          routeForAdminPush(
            const PushMessage(data: <String, String>{'orderId': 'ord_123-abc'}),
          ),
          '/orders/ord_123-abc',
        );
        expect(
          routeForAdminPush(
            const PushMessage(data: <String, String>{'orderId': '../sign-in'}),
          ),
          isNull,
        );
        expect(routeForAdminPush(const PushMessage()), isNull);
      },
    );

    testWidgets(
      'tapping a notification with orderId opens /orders/<id> detail screen',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final pushSource = _FakePushSource()
          ..currentPermission = PushPermission.denied;
        addTearDown(pushSource.close);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(testDashboardJson());
          }
          if (options.uri.path == '/v1/admin/orders') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-7788') {
            return FakeHttpClientAdapter.json(
              testOrderJson(id: 'ord-7788', orderNumber: 'ord-7788'),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              pushSourceProvider.overrideWithValue(pushSource),
              httpClientAdapterProvider.overrideWithValue(adapter),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TodayScreen), findsOneWidget);

        pushSource.openedController.add(
          const PushMessage(
            title: 'New order',
            data: <String, String>{'orderId': 'ord-7788'},
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(OrderDetailScreen), findsOneWidget);
        expect(find.textContaining('ord-7788'), findsWidgets);
      },
    );
  });

  group('CrashLog privacy guard', () {
    test('records user id UUIDs and drops email or phone strings', () {
      final captured = <String>[];
      CrashLog.userIdSink = captured.add;

      CrashLog.setUserId('c0a80123-4567-89ab-cdef-0123456789ab');
      CrashLog.setUserId('asha@irondost.in');
      CrashLog.setUserId('+919876543210');
      CrashLog.setUserId(null);

      expect(captured, <String>['c0a80123-4567-89ab-cdef-0123456789ab', '']);
    });
  });
}
