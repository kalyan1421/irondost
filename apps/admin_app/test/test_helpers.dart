import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/core/phone.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';

/// Builds a representative [UserDto] for tests.
UserDto testAdminUser({
  String id = 'admin-1',
  String? name = 'Asha Rao',
  String? email = 'asha@irondost.in',
  String? phone = '+919876543210',
  Role role = Role.admin,
}) {
  return UserDto(
    id: id,
    phone: phone,
    phoneVerified: phone != null,
    name: name,
    email: email,
    role: role,
    isActive: true,
    isProfileComplete: true,
    offersPush: false,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

/// Controllable in-memory [AuthRepository] for widget and unit tests.
class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository({
    UserDto? user,
    this._phase = AuthPhase.signedOut,
    this._notice,
    this.activeToken,
    this.refreshedToken,
    UserDto? signInResult,
  }) : _currentUser = user,
       signInResult = signInResult ?? user ?? testAdminUser();

  factory FakeAuthRepository.signedIn({
    UserDto? user,
    String token = 'fake-admin-token',
    String? refreshedToken,
  }) {
    final resolved = user ?? testAdminUser();
    return FakeAuthRepository(
      user: resolved,
      phase: AuthPhase.signedIn,
      activeToken: token,
      refreshedToken: refreshedToken,
      signInResult: resolved,
    );
  }

  factory FakeAuthRepository.signedOut({AuthNotice? notice}) {
    return FakeAuthRepository(phase: AuthPhase.signedOut, notice: notice);
  }

  factory FakeAuthRepository.loading() {
    return FakeAuthRepository(phase: AuthPhase.loading);
  }

  UserDto? _currentUser;
  AuthPhase _phase;
  AuthNotice? _notice;

  @override
  ApiFailure? restoreError;

  String? activeToken;
  String? refreshedToken;
  UserDto signInResult;
  Object? signInError;
  Object? devSignInError;
  Completer<UserDto>? signInCompleter;
  Completer<UserDto>? devSignInCompleter;

  int tokenCalls = 0;
  int forceRefreshCalls = 0;
  int signOutCalls = 0;
  final List<({String email, String password})> signInAttempts =
      <({String email, String password})>[];
  final List<String> devSignInAttempts = <String>[];

  @override
  UserDto? get currentUser => _currentUser;

  @override
  AuthPhase get phase => _phase;

  @override
  AuthNotice? get notice => _notice;

  void finishLoading({UserDto? user}) {
    if (user == null) {
      _currentUser = null;
      _phase = AuthPhase.signedOut;
      notifyListeners();
      return;
    }
    if (!isStaffRole(user.role)) {
      unawaited(rejectNonStaff());
      return;
    }
    _currentUser = user;
    _phase = AuthPhase.signedIn;
    _notice = null;
    notifyListeners();
  }

  @override
  void clearNotice() {
    if (_notice != null) {
      _notice = null;
      notifyListeners();
    }
  }

  @override
  Future<void> restoreSession() async {}

  @override
  Future<UserDto> signIn({
    required String email,
    required String password,
  }) async {
    signInAttempts.add((email: email, password: password));
    if (signInCompleter != null) {
      final user = await signInCompleter!.future;
      if (!isStaffRole(user.role)) {
        await rejectNonStaff();
        throw const AuthFailure(AuthFailureKind.staffOnly);
      }
      _currentUser = user;
      _phase = AuthPhase.signedIn;
      _notice = null;
      activeToken ??= 'fake-admin-token';
      notifyListeners();
      return user;
    }
    if (signInError != null) {
      throw signInError!;
    }
    final user = signInResult;
    if (!isStaffRole(user.role)) {
      await rejectNonStaff();
      throw const AuthFailure(AuthFailureKind.staffOnly);
    }
    _currentUser = user;
    _phase = AuthPhase.signedIn;
    _notice = null;
    activeToken ??= 'fake-admin-token';
    notifyListeners();
    return user;
  }

  @override
  Future<UserDto> devSignIn({required String phone}) async {
    devSignInAttempts.add(phone);
    final normalized = IndianPhone.normalize(phone);
    if (normalized == null) {
      throw const AuthFailure(AuthFailureKind.invalidPhone);
    }
    if (devSignInCompleter != null) {
      final user = await devSignInCompleter!.future;
      if (!isStaffRole(user.role)) {
        await rejectNonStaff();
        throw const AuthFailure(AuthFailureKind.staffOnly);
      }
      _currentUser = user;
      _phase = AuthPhase.signedIn;
      _notice = null;
      activeToken = 'dev:$normalized';
      notifyListeners();
      return user;
    }
    if (devSignInError != null) {
      throw devSignInError!;
    }
    final user = signInResult;
    if (!isStaffRole(user.role)) {
      await rejectNonStaff();
      throw const AuthFailure(AuthFailureKind.staffOnly);
    }
    _currentUser = user;
    _phase = AuthPhase.signedIn;
    _notice = null;
    activeToken = 'dev:$normalized';
    notifyListeners();
    return user;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _currentUser = null;
    _notice = null;
    restoreError = null;
    _phase = AuthPhase.signedOut;
    activeToken = null;
    notifyListeners();
  }

  @override
  Future<void> rejectNonStaff() async {
    signOutCalls++;
    _currentUser = null;
    _notice = AuthNotice.staffOnly;
    restoreError = null;
    _phase = AuthPhase.signedOut;
    activeToken = null;
    notifyListeners();
  }

  @override
  Future<String?> token({bool forceRefresh = false}) async {
    tokenCalls++;
    if (forceRefresh) {
      forceRefreshCalls++;
      activeToken = refreshedToken;
      return refreshedToken;
    }
    return activeToken;
  }
}

/// In-memory [HttpClientAdapter] for testing [Dio] interceptors without network calls or extra packages.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this._handler);

  final FutureOr<ResponseBody> Function(RequestOptions options) _handler;
  final List<RequestOptions> requests = <RequestOptions>[];
  bool closed = false;

  static ResponseBody json(Object? body, {int statusCode = 200}) {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Snapshot: Dio reuses the same RequestOptions (and headers map) for a retry.
    final snapshot = options.copyWith(
      headers: Map<String, dynamic>.of(options.headers),
      extra: Map<String, dynamic>.of(options.extra),
    );
    requests.add(snapshot);
    if (options.data is FormData && requestStream != null) {
      await requestStream.drain<void>();
    }
    return await _handler(snapshot);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

/// Controllable [RealtimeSource] for widget and provider tests.
class FakeRealtimeSource implements RealtimeSource {
  final List<FakeRealtimeConnection> connections = <FakeRealtimeConnection>[];

  FakeRealtimeConnection get latestConnection => connections.last;

  @override
  RealtimeConnection connect() {
    final connection = FakeRealtimeConnection();
    connections.add(connection);
    return connection;
  }
}

class FakeRealtimeConnection implements RealtimeConnection {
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

/// Builds a valid [DashboardDto] JSON map for tests.
Map<String, Object?> testDashboardJson({
  int openIssues = 0,
  int overdueIssues = 0,
  int pendingAdjustments = 0,
  int undeliveredAlerts = 0,
  int refundsDue = 0,
  int pickupsToday = 0,
  int deliveriesToday = 0,
  int ordersToday = 0,
  int needsAttention = 0,
  Map<String, int> byStatus = const <String, int>{},
}) {
  return <String, Object?>{
    'openIssues': openIssues,
    'overdueIssues': overdueIssues,
    'pendingAdjustments': pendingAdjustments,
    'undeliveredAlerts': undeliveredAlerts,
    'byStatus': byStatus,
    'pickupsToday': pickupsToday,
    'deliveriesToday': deliveriesToday,
    'ordersToday': ordersToday,
    'needsAttention': needsAttention,
    'refundsDue': refundsDue,
    'driversOnline': 0,
    'collectedTodayPaise': 0,
    'collectedLast7DaysPaise': 0,
    'collectedLast30DaysPaise': 0,
    'dailyOrders': <Object?>[],
  };
}

/// Builds a valid [OrderAddressDto] JSON map for tests.
Map<String, Object?> testAddressJson({
  String label = 'Home',
  String formatted = 'Flat 302, Road No 12, Banjara Hills, Hyderabad 500034',
  String houseNo = 'Flat 302',
  String? building = 'Palm Residency',
  String street = 'Road No 12',
  String? area = 'Banjara Hills',
  String? landmark = 'Near City Center Mall',
  String city = 'Hyderabad',
  String state = 'Telangana',
  String pincode = '500034',
  double? latitude = 17.4126,
  double? longitude = 78.4482,
  String? contactName = 'Priya Nair',
  String contactPhone = '+919876501234',
}) {
  return <String, Object?>{
    'label': label,
    'formatted': formatted,
    'houseNo': houseNo,
    'building': building,
    'street': street,
    'area': area,
    'landmark': landmark,
    'city': city,
    'state': state,
    'pincode': pincode,
    'latitude': latitude,
    'longitude': longitude,
    'contactName': contactName,
    'contactPhone': contactPhone,
  };
}

/// Builds a valid [OrderDto] JSON map for tests.
Map<String, Object?> testOrderJson({
  String id = 'ord-123',
  String orderNumber = '123',
  String status = 'PENDING',
  String source = 'CUSTOMER_APP',
  bool isExpress = false,
  String pickupDate = '2026-12-09',
  String pickupSlot = 'MORNING',
  String pickupSlotLabel = '07:00–11:00',
  String deliveryDate = '2026-12-10',
  String deliverySlot = 'EVENING',
  String deliverySlotLabel = '16:00–20:00',
  Map<String, Object?>? pickupAddress,
  Map<String, Object?>? deliveryAddress,
  Map<String, Object?>? customer = const <String, Object?>{
    'id': 'cust-1',
    'name': 'Priya Nair',
    'phone': '+919876501234',
  },
  String? instructions,
  String? careNote,
  List<String> carePhotoUrls = const <String>[],
  List<Map<String, Object?>>? items,
  int subtotalPaise = 15000,
  int discountPaise = 0,
  int deliveryFeePaise = 0,
  int expressFeePaise = 0,
  int totalPaise = 15000,
  int paidPaise = 0,
  int refundedPaise = 0,
  int? refundablePaise,
  bool travelChargeKept = false,
  int amountDuePaise = 15000,
  String dueState = 'PAY_AT_DELIVERY',
  String paymentMethod = 'COD',
  String paymentStatus = 'UNPAID',
  String? promoCode,
  List<String> allowedNextStatuses = const <String>[
    'PICKED_UP',
    'PROCESSING',
    'READY_FOR_DELIVERY',
    'OUT_FOR_DELIVERY',
    'DELIVERED',
    'CANCELLED',
  ],
  String? deliveryCode = '4821',
  bool? deliveryCodeLocked,
  String? deliveredWithoutCodeReason,
  Map<String, Object?>? intake,
  Map<String, Object?>? delivery,
  List<Map<String, Object?>>? payments,
  List<Map<String, Object?>>? refunds,
  List<Map<String, Object?>>? events,
  int? turnaroundHours = 24,
  String createdAt = '2026-12-09T03:30:00.000Z',
  String updatedAt = '2026-12-09T03:30:00.000Z',
}) {
  final addr = pickupAddress ?? testAddressJson();
  return <String, Object?>{
    'id': id,
    'orderNumber': orderNumber,
    'status': status,
    'source': source,
    'isExpress': isExpress,
    'pickupDate': pickupDate,
    'pickupSlot': pickupSlot,
    'pickupSlotLabel': pickupSlotLabel,
    'deliveryDate': deliveryDate,
    'deliverySlot': deliverySlot,
    'deliverySlotLabel': deliverySlotLabel,
    'pickupAddress': addr,
    'deliveryAddress': deliveryAddress ?? addr,
    'instructions': instructions,
    'careNote': careNote,
    'carePhotoUrls': carePhotoUrls,
    'items':
        items ??
        <Map<String, Object?>>[
          <String, Object?>{
            'id': 'line-1',
            'catalogItemId': 'cat-shirt',
            'name': 'Cotton Shirt',
            'unit': 'PIECE',
            'unitPricePaise': 5000,
            'quantity': 3,
            'lineTotalPaise': 15000,
          },
        ],
    'subtotalPaise': subtotalPaise,
    'discountPaise': discountPaise,
    'deliveryFeePaise': deliveryFeePaise,
    'expressFeePaise': expressFeePaise,
    'totalPaise': totalPaise,
    'paidPaise': paidPaise,
    'refundedPaise': refundedPaise,
    'refundablePaise': refundablePaise,
    'travelChargeKept': travelChargeKept,
    'awaitingPayment': false,
    'amountDuePaise': amountDuePaise,
    'dueState': dueState,
    'pickedUpAt': null,
    'promoCode': promoCode,
    'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'customer': customer,
    'pickupDriver': null,
    'deliveryDriver': null,
    'allowedNextStatuses': allowedNextStatuses,
    'dispatchFailedAt': null,
    'cancelReason': null,
    'deliveredAt': null,
    'cancelledAt': null,
    'rescheduleCount': 0,
    'reschedulesRemaining': 2,
    'canReschedule': false,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'deliveryCode': deliveryCode,
    'deliveryCodeLocked': deliveryCodeLocked,
    'deliveredWithoutCodeReason': deliveredWithoutCodeReason,
    'intake': intake,
    'delivery': delivery,
    'turnaroundHours': turnaroundHours,
    'canRate': false,
    'rating': null,
    'referralCode': null,
    'payments': payments,
    'refunds': refunds,
    'events':
        events ??
        <Map<String, Object?>>[
          <String, Object?>{
            'fromStatus': null,
            'toStatus': 'PENDING',
            'actorRole': 'CUSTOMER',
            'note': 'Order placed',
            'createdAt': createdAt,
          },
        ],
  };
}

/// Wraps a list of order JSON maps in an [OrderPageDto] JSON map.
Map<String, Object?> testOrderPageJson(
  List<Map<String, Object?>> items, {
  int? total,
}) {
  return <String, Object?>{
    'items': items,
    'page': 1,
    'pageSize': 100,
    'total': total ?? items.length,
  };
}

/// A phone-width test view tall enough to lay out a whole list screen at once, so one test can check every row
/// without scrolling. Scrolling itself is checked on the simulator.
void useTallPhoneView(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(430 * 3, 2400 * 3)
    ..devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}
