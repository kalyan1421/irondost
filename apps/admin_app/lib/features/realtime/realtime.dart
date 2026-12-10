import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../app/env.dart';
import '../../data/api_client.dart';
import '../auth/auth_repository.dart';

/// Typed live-update event received from the API's `/v1/realtime` Socket.IO admin room.
sealed class RealtimeEvent {
  const RealtimeEvent();
}

/// Emitted on `order.updated` (`{ orderId, orderNumber?, status?, reason? }`).
final class OrderUpdatedEvent extends RealtimeEvent {
  const OrderUpdatedEvent({
    required this.orderId,
    this.orderNumber,
    this.status,
    this.reason,
  });

  final String orderId;
  final String? orderNumber;
  final OrderStatus? status;
  final String? reason;

  factory OrderUpdatedEvent.fromJson(Map<Object?, Object?> json) {
    final rawStatus = json['status'];
    return OrderUpdatedEvent(
      orderId: json['orderId']! as String,
      orderNumber: json['orderNumber'] as String?,
      status: rawStatus is String ? OrderStatus.fromJson(rawStatus) : null,
      reason: json['reason'] as String?,
    );
  }
}

/// Emitted on `issue.updated` (`{ orderId, issueId }`).
final class IssueUpdatedEvent extends RealtimeEvent {
  const IssueUpdatedEvent({required this.orderId, required this.issueId});

  final String orderId;
  final String issueId;

  factory IssueUpdatedEvent.fromJson(Map<Object?, Object?> json) {
    return IssueUpdatedEvent(
      orderId: json['orderId']! as String,
      issueId: json['issueId']! as String,
    );
  }
}

/// Active realtime connection handle returned by [RealtimeSource.connect].
abstract interface class RealtimeConnection {
  Stream<RealtimeEvent> get events;
  Stream<bool> get connectionChanges;
  void dispose();
}

/// Source of admin live updates (Socket.IO in production, a controllable fake or no-op in tests).
abstract interface class RealtimeSource {
  RealtimeConnection connect();
}

/// Socket.IO connection to `/v1/realtime` authenticated with `auth: { token }` and exponential back-off.
class SocketRealtimeSource implements RealtimeSource {
  SocketRealtimeSource({required this.baseUrl, required this.token});

  final String baseUrl;
  final Future<String?> Function() token;

  @override
  RealtimeConnection connect() {
    final eventsController = StreamController<RealtimeEvent>.broadcast();
    final connectedController = StreamController<bool>.broadcast();

    final socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(<String>['websocket'])
          .setPath('/v1/realtime')
          .enableForceNew()
          .setAuthFn((callback) {
            unawaited(
              token().then(
                (t) => callback(<String, Object?>{'token': t ?? ''}),
                onError: (_) => callback(<String, Object?>{'token': ''}),
              ),
            );
          })
          .setReconnectionDelay(1000)
          .setReconnectionDelayMax(15000)
          .disableAutoConnect()
          .build(),
    );

    socket
      ..on('connect', (_) {
        if (!connectedController.isClosed) connectedController.add(true);
      })
      ..on('disconnect', (_) {
        if (!connectedController.isClosed) connectedController.add(false);
      })
      ..on('connect_error', (_) {
        if (!connectedController.isClosed) connectedController.add(false);
      })
      ..on('order.updated', (Object? data) {
        if (!eventsController.isClosed &&
            data is Map<Object?, Object?> &&
            data['orderId'] is String) {
          eventsController.add(OrderUpdatedEvent.fromJson(data));
        }
      })
      ..on('issue.updated', (Object? data) {
        if (!eventsController.isClosed &&
            data is Map<Object?, Object?> &&
            data['orderId'] is String &&
            data['issueId'] is String) {
          eventsController.add(IssueUpdatedEvent.fromJson(data));
        }
      })
      ..connect();

    return _SocketRealtimeConnection(
      socket: socket,
      eventsController: eventsController,
      connectedController: connectedController,
    );
  }
}

class _SocketRealtimeConnection implements RealtimeConnection {
  _SocketRealtimeConnection({
    required this.socket,
    required this.eventsController,
    required this.connectedController,
  });

  final io.Socket socket;
  final StreamController<RealtimeEvent> eventsController;
  final StreamController<bool> connectedController;

  @override
  Stream<RealtimeEvent> get events => eventsController.stream;

  @override
  Stream<bool> get connectionChanges => connectedController.stream;

  @override
  void dispose() {
    socket.dispose();
    unawaited(eventsController.close());
    unawaited(connectedController.close());
  }
}

/// Idle [RealtimeSource] used by default under `flutter test` so Socket.IO reconnect timers never block `pumpAndSettle`.
class NoopRealtimeSource implements RealtimeSource {
  const NoopRealtimeSource();

  @override
  RealtimeConnection connect() => _NoopRealtimeConnection();
}

class _NoopRealtimeConnection implements RealtimeConnection {
  @override
  Stream<RealtimeEvent> get events => const Stream<RealtimeEvent>.empty();

  @override
  Stream<bool> get connectionChanges => const Stream<bool>.empty();

  @override
  void dispose() {}
}

final realtimeSourceProvider = Provider<RealtimeSource>((ref) {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return const NoopRealtimeSource();
  }
  return SocketRealtimeSource(
    baseUrl: AppEnv.apiBaseUrl,
    token: () => ref.read(authRepositoryProvider).token(),
  );
});

/// Tracks whether the application is currently in the foreground.
final appForegroundProvider = NotifierProvider<AppForeground, bool>(
  AppForeground.new,
);

class AppForeground extends Notifier<bool> {
  @override
  bool build() {
    try {
      final current = WidgetsBinding.instance.lifecycleState;
      final listener = AppLifecycleListener(
        onStateChange: (state) =>
            this.state = state == AppLifecycleState.resumed,
      );
      ref.onDispose(listener.dispose);
      return current == null || current == AppLifecycleState.resumed;
    } on Object {
      return true;
    }
  }
}

/// Current state of the admin Socket.IO live-updates channel.
enum RealtimeStatus { connected, connecting, off }

class _RealtimeHub {
  _RealtimeHub(RealtimeConnection? connection, {required bool active})
    : _connection = connection,
      status = ValueNotifier<RealtimeStatus>(
        active ? RealtimeStatus.connecting : RealtimeStatus.off,
      ) {
    if (connection != null && active) {
      _eventSub = connection.events.listen((event) {
        if (!_events.isClosed) _events.add(event);
      }, onError: (_) {});
      _statusSub = connection.connectionChanges.listen(
        (isConnected) => status.value = isConnected
            ? RealtimeStatus.connected
            : RealtimeStatus.connecting,
        onError: (_) => status.value = RealtimeStatus.connecting,
      );
    }
  }

  final RealtimeConnection? _connection;
  final StreamController<RealtimeEvent> _events =
      StreamController<RealtimeEvent>.broadcast();
  final ValueNotifier<RealtimeStatus> status;
  StreamSubscription<RealtimeEvent>? _eventSub;
  StreamSubscription<bool>? _statusSub;

  Stream<RealtimeEvent> get events => _events.stream;

  void dispose() {
    unawaited(_eventSub?.cancel());
    unawaited(_statusSub?.cancel());
    _connection?.dispose();
    status.value = RealtimeStatus.off;
    status.dispose();
    unawaited(_events.close());
  }
}

final _realtimeHubProvider = Provider<_RealtimeHub>((ref) {
  final isSignedIn = ref.watch(currentAdminUserProvider) != null;
  final isForeground = ref.watch(appForegroundProvider);
  final source = ref.watch(realtimeSourceProvider);

  final shouldConnect = isSignedIn && isForeground;
  final connection = shouldConnect ? source.connect() : null;
  final hub = _RealtimeHub(
    connection,
    active: shouldConnect && source is! NoopRealtimeSource,
  );
  ref.onDispose(hub.dispose);
  return hub;
});

/// Keeps the admin Socket.IO session alive while signed in and in the foreground; disconnects on sign-out.
final realtimeClientProvider = Provider<void>((ref) {
  ref.watch(_realtimeHubProvider);
});

/// Stream of `order.updated` and `issue.updated` events for G33+ screens.
final realtimeEventsProvider = StreamProvider<RealtimeEvent>(
  (ref) => ref.watch(_realtimeHubProvider).events,
);

/// Detailed live-update connection state (`connected`, `connecting`, or `off`).
final realtimeStatusProvider = Provider<RealtimeStatus>((ref) {
  final hub = ref.watch(_realtimeHubProvider);
  // The hub can change status while Riverpod is building or disposing providers (for example on
  // sign-out, when the old hub sets `off`). Refreshing from inside that is not allowed, so wait a tick.
  void listener() => scheduleMicrotask(() {
    if (ref.mounted) ref.invalidateSelf();
  });
  hub.status.addListener(listener);
  ref.onDispose(() => hub.status.removeListener(listener));
  return hub.status.value;
});

/// Whether the Socket.IO connection is currently established.
final realtimeConnectedProvider = Provider<bool>((ref) {
  return ref.watch(realtimeStatusProvider) == RealtimeStatus.connected;
});
