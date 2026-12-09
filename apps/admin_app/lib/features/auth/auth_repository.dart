import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../app/env.dart';
import '../../core/crash_log.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../push/device_registrar.dart';

/// Only `ADMIN` and `SUPER_ADMIN` accounts may use IronDost Admin.
bool isStaffRole(Role role) => role == Role.admin || role == Role.superAdmin;

enum AuthPhase {
  /// Restoring saved session credentials on app startup.
  loading,

  /// No active staff session.
  signedOut,

  /// Verified `ADMIN` or `SUPER_ADMIN` session.
  signedIn,
}

enum AuthNotice {
  /// A non-staff account (e.g. `CUSTOMER` or `DRIVER`) attempted to use the app.
  staffOnly,

  /// The account has been disabled by a super admin.
  accountDisabled,

  /// The phone or account is not registered as staff.
  notRegistered,
}

enum AuthFailureKind {
  firebaseNotConfigured,
  invalidCredentials,
  tooManyAttempts,
  staffOnly,
  accountDisabled,
  notRegistered,
  invalidPhone,
  offline,
  timeout,
  server,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind, {this.message});

  final AuthFailureKind kind;
  final String? message;

  @override
  String toString() => 'AuthFailure($kind)';
}

/// Thin interface over [FirebaseAuth] so [DefaultAuthRepository] never touches `FirebaseAuth.instance`
/// when `AppEnv.firebaseEnabled` is false, and unit tests can supply a fake without Firebase platform channels.
abstract interface class FirebaseClientAuth {
  bool get hasCurrentUser;
  Future<void> signInWithCustomToken(String customToken);
  Future<String?> getIdToken({bool forceRefresh = false});
  Future<void> signOut();
}

class LiveFirebaseClientAuth implements FirebaseClientAuth {
  const LiveFirebaseClientAuth();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  bool get hasCurrentUser => _auth.currentUser != null;

  @override
  Future<void> signInWithCustomToken(String customToken) async {
    await _auth.signInWithCustomToken(customToken);
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    return _auth.currentUser?.getIdToken(forceRefresh);
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

/// Staff authentication and session state exposed to Riverpod, GoRouter, and the HTTP interceptor.
abstract class AuthRepository extends ChangeNotifier {
  UserDto? get currentUser;
  AuthPhase get phase;

  bool get isLoading => phase == AuthPhase.loading;

  bool get isSignedIn =>
      phase == AuthPhase.signedIn &&
      currentUser != null &&
      isStaffRole(currentUser!.role);

  AuthNotice? get notice;
  ApiFailure? get restoreError;

  void clearNotice();

  /// Restores any persisted Firebase or dev session at startup.
  Future<void> restoreSession();

  /// Signs in with email + password (`/v1/auth/admin-login` -> `signInWithCustomToken` -> `/v1/auth/session`).
  Future<UserDto> signIn({required String email, required String password});

  /// Signs in with `dev:<+91phone>` in dev flavor only (`/v1/auth/session`).
  Future<UserDto> devSignIn({required String phone});

  /// Signs out and clears stored credentials.
  Future<void> signOut();

  /// Called when an authenticated API request still fails with 401 after one token refresh.
  Future<void> handleUnauthorized() => signOut();

  /// Signs out immediately if a non-staff user is detected and records [AuthNotice.staffOnly].
  Future<void> rejectNonStaff();

  /// Returns a fresh Firebase ID token (or the `dev:<phone>` token in dev flavor), or `null` when signed out.
  Future<String?> token({bool forceRefresh = false});
}

class DefaultAuthRepository extends AuthRepository {
  DefaultAuthRepository({
    required this._api,
    this._onBeforeSignOut,
    FlutterSecureStorage? storage,
    FirebaseClientAuth? firebaseAuth,
    this.firebaseEnabled = AppEnv.firebaseEnabled,
    this.isDev = AppEnv.isDev,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _firebase = firebaseAuth ?? const LiveFirebaseClientAuth();

  static const String devTokenStorageKey = 'irondost_admin_dev_token';

  final IronDostAdminApi Function() _api;
  final Future<void> Function()? _onBeforeSignOut;
  final FlutterSecureStorage _storage;
  final FirebaseClientAuth _firebase;
  final bool firebaseEnabled;
  final bool isDev;

  UserDto? _currentUser;
  AuthPhase _phase = AuthPhase.loading;
  AuthNotice? _notice;
  ApiFailure? _restoreError;
  String? _devToken;
  bool _storageLoaded = false;
  bool _signingOut = false;
  bool _disposed = false;

  @override
  UserDto? get currentUser => _currentUser;

  @override
  AuthPhase get phase => _phase;

  @override
  AuthNotice? get notice => _notice;

  @override
  ApiFailure? get restoreError => _restoreError;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void clearNotice() {
    if (_notice != null) {
      _notice = null;
      _notify();
    }
  }

  Future<void> _ensureDevTokenLoaded() async {
    if (_storageLoaded) return;
    _storageLoaded = true;
    if (!isDev) return;
    try {
      final stored = await _storage.read(key: devTokenStorageKey);
      if (stored != null && stored.startsWith('dev:')) {
        _devToken = stored;
      }
    } on MissingPluginException {
      _devToken = null;
    } on PlatformException {
      _devToken = null;
    }
  }

  Future<void> _writeDevToken(String? value) async {
    if (!isDev) return;
    try {
      if (value == null) {
        await _storage.delete(key: devTokenStorageKey);
      } else {
        await _storage.write(key: devTokenStorageKey, value: value);
      }
    } on MissingPluginException {
      // Ignored in tests without secure storage mock.
    } on PlatformException {
      // Best-effort local persistence.
    }
  }

  Future<void> _clearCredentials() async {
    _devToken = null;
    _storageLoaded = true;
    await _writeDevToken(null);
    if (firebaseEnabled) {
      try {
        await _firebase.signOut();
      } on Object {
        // Ignore sign-out cleanup failures.
      }
    }
  }

  @override
  Future<String?> token({bool forceRefresh = false}) async {
    await _ensureDevTokenLoaded();
    if (isDev && _devToken != null) {
      return _devToken;
    }
    if (!firebaseEnabled) {
      return null;
    }
    return _firebase.getIdToken(forceRefresh: forceRefresh);
  }

  @override
  Future<void> restoreSession() async {
    _restoreError = null;
    if (_phase != AuthPhase.loading) {
      _phase = AuthPhase.loading;
      _notify();
    }

    await _ensureDevTokenLoaded();
    final hasDev = isDev && _devToken != null;
    final hasFirebase = firebaseEnabled && _firebase.hasCurrentUser;
    if (!hasDev && !hasFirebase) {
      _currentUser = null;
      _phase = AuthPhase.signedOut;
      CrashLog.setUserId(null);
      _notify();
      return;
    }

    try {
      final user = await _api().openapi.authControllerSession(
        body: const StartSessionDto(app: ClientApp.admin),
      );
      if (!isStaffRole(user.role)) {
        await _clearCredentials();
        _currentUser = null;
        _notice = AuthNotice.staffOnly;
        _phase = AuthPhase.signedOut;
        CrashLog.setUserId(null);
        _notify();
        return;
      }
      _currentUser = user;
      _notice = null;
      _restoreError = null;
      _phase = AuthPhase.signedIn;
      CrashLog.setUserId(user.id);
      _notify();
    } on Object catch (error) {
      final failure = ApiFailure.from(error);
      if (failure.code == 'WRONG_APP') {
        await _clearCredentials();
        _currentUser = null;
        _notice = AuthNotice.staffOnly;
        _phase = AuthPhase.signedOut;
        CrashLog.setUserId(null);
        _notify();
        return;
      }
      if (failure.code == 'ACCOUNT_DISABLED') {
        await _clearCredentials();
        _currentUser = null;
        _notice = AuthNotice.accountDisabled;
        _phase = AuthPhase.signedOut;
        CrashLog.setUserId(null);
        _notify();
        return;
      }
      if (failure.code == 'NOT_REGISTERED') {
        await _clearCredentials();
        _currentUser = null;
        _notice = AuthNotice.notRegistered;
        _phase = AuthPhase.signedOut;
        CrashLog.setUserId(null);
        _notify();
        return;
      }
      if (failure.kind == ApiFailureKind.unauthorized) {
        await _clearCredentials();
        _currentUser = null;
        _phase = AuthPhase.signedOut;
        CrashLog.setUserId(null);
        _notify();
        return;
      }
      // Connectivity or 5xx error while checking an existing session: stay on splash with Retry.
      _restoreError = failure;
      _notify();
    }
  }

  @override
  Future<UserDto> signIn({
    required String email,
    required String password,
  }) async {
    _notice = null;
    if (!firebaseEnabled) {
      throw const AuthFailure(AuthFailureKind.firebaseNotConfigured);
    }

    // Ensure any previous dev token does not shadow the Firebase ID token.
    _devToken = null;
    _storageLoaded = true;

    final AdminLoginResultDto loginResult;
    try {
      loginResult = await _api().openapi.authControllerAdminLogin(
        body: AdminLoginDto(email: email.trim(), password: password),
      );
    } on Object catch (error) {
      throw _mapError(error);
    }

    try {
      await _firebase.signInWithCustomToken(loginResult.token);
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseError(error);
    } on Object catch (error) {
      throw _mapError(error);
    }

    return _completeInteractiveSession();
  }

  @override
  Future<UserDto> devSignIn({required String phone}) async {
    if (!isDev) {
      throw StateError('Dev sign-in is only available in dev builds.');
    }
    final normalized = IndianPhone.normalize(phone);
    if (normalized == null) {
      throw const AuthFailure(AuthFailureKind.invalidPhone);
    }

    _notice = null;
    final candidateToken = 'dev:$normalized';
    _devToken = candidateToken;
    _storageLoaded = true;

    final user = await _completeInteractiveSession(
      persistDevToken: candidateToken,
    );
    return user;
  }

  Future<UserDto> _completeInteractiveSession({String? persistDevToken}) async {
    final UserDto user;
    try {
      user = await _api().openapi.authControllerSession(
        body: const StartSessionDto(app: ClientApp.admin),
      );
    } on Object catch (error) {
      await _clearCredentials();
      final mapped = _mapError(error);
      if (mapped.kind == AuthFailureKind.staffOnly) {
        _notice = AuthNotice.staffOnly;
        _notify();
      }
      throw mapped;
    }

    if (!isStaffRole(user.role)) {
      await _clearCredentials();
      _currentUser = null;
      _phase = AuthPhase.signedOut;
      _notice = AuthNotice.staffOnly;
      CrashLog.setUserId(null);
      _notify();
      throw const AuthFailure(AuthFailureKind.staffOnly);
    }

    await _writeDevToken(persistDevToken);
    _currentUser = user;
    _restoreError = null;
    _notice = null;
    _phase = AuthPhase.signedIn;
    CrashLog.setUserId(user.id);
    _notify();
    return user;
  }

  @override
  Future<void> signOut() => _signOutInternal(unregisterDevice: true);

  @override
  Future<void> handleUnauthorized() =>
      _signOutInternal(unregisterDevice: false);

  @override
  Future<void> rejectNonStaff() async {
    _notice = AuthNotice.staffOnly;
    await _signOutInternal(unregisterDevice: false, preserveNotice: true);
  }

  Future<void> _signOutInternal({
    required bool unregisterDevice,
    bool preserveNotice = false,
  }) async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      if (unregisterDevice && _phase == AuthPhase.signedIn) {
        try {
          await _onBeforeSignOut?.call();
        } on Object {
          // Never let device unregistration block sign-out.
        }
      }
      await _clearCredentials();
      _currentUser = null;
      _restoreError = null;
      if (!preserveNotice) {
        _notice = null;
      }
      _phase = AuthPhase.signedOut;
      CrashLog.setUserId(null);
      _notify();
    } finally {
      _signingOut = false;
    }
  }

  static AuthFailure _mapFirebaseError(FirebaseAuthException error) {
    return switch (error.code) {
      'network-request-failed' => const AuthFailure(AuthFailureKind.offline),
      'too-many-requests' ||
      'quota-exceeded' => const AuthFailure(AuthFailureKind.tooManyAttempts),
      'user-disabled' => const AuthFailure(AuthFailureKind.accountDisabled),
      'invalid-custom-token' ||
      'custom-token-mismatch' ||
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => const AuthFailure(AuthFailureKind.invalidCredentials),
      _ => AuthFailure(AuthFailureKind.server, message: error.message),
    };
  }

  static AuthFailure _mapError(Object error) {
    if (error is AuthFailure) return error;
    final failure = ApiFailure.from(error);
    if (failure.isTooManyRequests) {
      return const AuthFailure(AuthFailureKind.tooManyAttempts);
    }
    return switch (failure.code) {
      'WRONG_APP' => const AuthFailure(AuthFailureKind.staffOnly),
      'ACCOUNT_DISABLED' => const AuthFailure(AuthFailureKind.accountDisabled),
      'NOT_REGISTERED' => const AuthFailure(AuthFailureKind.notRegistered),
      'INVALID_CREDENTIALS' => const AuthFailure(
        AuthFailureKind.invalidCredentials,
      ),
      _ => switch (failure.kind) {
        ApiFailureKind.unauthorized => const AuthFailure(
          AuthFailureKind.invalidCredentials,
        ),
        ApiFailureKind.offline => const AuthFailure(AuthFailureKind.offline),
        ApiFailureKind.timeout => const AuthFailure(AuthFailureKind.timeout),
        ApiFailureKind.server => const AuthFailure(AuthFailureKind.server),
        ApiFailureKind.rejected => AuthFailure(
          AuthFailureKind.server,
          message: failure.message,
        ),
      },
    };
  }
}

/// Primary [AuthRepository] provider. Starts restoring any stored session on creation.
final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((ref) {
      final repo = DefaultAuthRepository(
        api: () => ref.read(adminApiProvider),
        onBeforeSignOut: () => ref.read(deviceRegistrarProvider).unregister(),
      );
      ref.onDispose(repo.dispose);
      unawaited(repo.restoreSession());
      return repo;
    });

/// Reactive snapshot of the signed-in staff [UserDto], or `null` when loading or signed out.
final currentAdminUserProvider = Provider<UserDto?>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  void listener() => ref.invalidateSelf();
  auth.addListener(listener);
  ref.onDispose(() => auth.removeListener(listener));
  return auth.isSignedIn ? auth.currentUser : null;
});
