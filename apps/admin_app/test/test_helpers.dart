import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:irondost_admin/core/phone.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';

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
    return await _handler(snapshot);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}
