import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../app/env.dart';
import '../../data/api_client.dart';
import 'push_source.dart';

/// Requests push permission once after sign-in, registers the FCM token with `POST /v1/me/devices`
/// (`ClientApp.admin`), updates on token refresh, and removes the token on sign-out.
class DeviceRegistrar {
  DeviceRegistrar({
    required this._api,
    required this._pushSource,
    FlutterSecureStorage? storage,
    this.firebaseEnabled = AppEnv.firebaseEnabled,
    this._platformOverride,
  }) : _storage = storage ?? const FlutterSecureStorage();

  static const String permissionAskedStorageKey =
      'irondost_admin_push_permission_asked_v1';

  final IronDostAdminApi Function() _api;
  final PushSource _pushSource;
  final FlutterSecureStorage _storage;
  final bool firebaseEnabled;
  final DevicePlatform? _platformOverride;

  StreamSubscription<String>? _refreshSub;
  String? _registeredToken;
  bool _activating = false;

  DevicePlatform get _platform =>
      _platformOverride ??
      (defaultTargetPlatform == TargetPlatform.iOS
          ? DevicePlatform.ios
          : DevicePlatform.android);

  Future<bool> _wasAskedBefore() async {
    try {
      return await _storage.read(key: permissionAskedStorageKey) == '1';
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> _markAsked() async {
    try {
      await _storage.write(key: permissionAskedStorageKey, value: '1');
    } on MissingPluginException {
      // Ignored in tests without secure storage mock.
    } on PlatformException {
      // Best effort.
    }
  }

  /// Called after an admin signs in (never on the signed-out screen or at cold launch before sign-in).
  Future<void> activateForSignedInAdmin() async {
    if (!firebaseEnabled || _activating) return;
    _activating = true;
    try {
      var status = await _pushSource.permission();
      if (status == PushPermission.notDetermined && !await _wasAskedBefore()) {
        await _markAsked();
        status = await _pushSource.request();
      }
      if (status != PushPermission.granted) return;

      final token = await _pushSource.getToken();
      if (token == null || token.isEmpty) return;
      await _sendToken(token);
      _refreshSub ??= _pushSource.onTokenRefresh.listen((refreshed) {
        if (refreshed.isNotEmpty) {
          unawaited(_sendTokenSafely(refreshed));
        }
      });
    } on Object catch (error) {
      debugPrint('Push registration skipped: ${error.runtimeType}');
    } finally {
      _activating = false;
    }
  }

  Future<void> _sendToken(String token) async {
    _registeredToken = token;
    await _api().openapi.usersControllerRegisterDevice(
      body: RegisterDeviceDto(
        fcmToken: token,
        platform: _platform,
        app: ClientApp.admin,
      ),
    );
  }

  Future<void> _sendTokenSafely(String token) async {
    try {
      await _sendToken(token);
    } on Object catch (error) {
      debugPrint('Push token refresh failed: ${error.runtimeType}');
    }
  }

  /// Removes this device's FCM token while the bearer token is still valid during sign-out.
  Future<void> unregister() async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    final token = _registeredToken;
    _registeredToken = null;
    if (!firebaseEnabled || token == null || token.isEmpty) return;
    try {
      await _api().openapi.usersControllerRemoveDevice(
        body: RemoveDeviceDto(fcmToken: token),
      );
    } on Object catch (error) {
      debugPrint('Push unregistration skipped: ${error.runtimeType}');
    }
  }

  void dispose() {
    unawaited(_refreshSub?.cancel());
    _refreshSub = null;
  }
}

final deviceRegistrarProvider = Provider<DeviceRegistrar>((ref) {
  final registrar = DeviceRegistrar(
    api: () => ref.read(adminApiProvider),
    pushSource: ref.watch(pushSourceProvider),
  );
  ref.onDispose(registrar.dispose);
  return registrar;
});
