import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/env.dart';

/// Push notification payload consumed by the admin app.
@immutable
class PushMessage {
  const PushMessage({
    this.title,
    this.body,
    this.data = const <String, String>{},
  });

  final String? title;
  final String? body;
  final Map<String, String> data;

  String? get orderId => data['orderId'];
}

enum PushPermission { notDetermined, granted, denied }

/// Push transport abstraction (Firebase Messaging when enabled, no-op when disabled or in tests).
abstract interface class PushSource {
  Stream<PushMessage> get foreground;
  Stream<PushMessage> get opened;
  Future<PushMessage?> launchedBy();
  Future<PushPermission> permission();
  Future<PushPermission> request();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
}

class FirebasePushSource implements PushSource {
  const FirebasePushSource();

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static PushMessage _fromRemote(RemoteMessage message) {
    return PushMessage(
      title: message.notification?.title,
      body: message.notification?.body,
      data: <String, String>{
        for (final entry in message.data.entries) entry.key: '${entry.value}',
      },
    );
  }

  static PushPermission _mapStatus(AuthorizationStatus status) =>
      switch (status) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermission.granted,
        AuthorizationStatus.denied ||
        AuthorizationStatus.deniedPermanently => PushPermission.denied,
        AuthorizationStatus.notDetermined => PushPermission.notDetermined,
      };

  @override
  Stream<PushMessage> get foreground =>
      FirebaseMessaging.onMessage.map(_fromRemote);

  @override
  Stream<PushMessage> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(_fromRemote);

  @override
  Future<PushMessage?> launchedBy() async {
    final initial = await _fcm.getInitialMessage();
    return initial == null ? null : _fromRemote(initial);
  }

  @override
  Future<PushPermission> permission() async {
    final settings = await _fcm.getNotificationSettings();
    return _mapStatus(settings.authorizationStatus);
  }

  @override
  Future<PushPermission> request() async {
    final settings = await _fcm.requestPermission();
    return _mapStatus(settings.authorizationStatus);
  }

  @override
  Future<String?> getToken() => _fcm.getToken();

  @override
  Stream<String> get onTokenRefresh => _fcm.onTokenRefresh;
}

class DisabledPushSource implements PushSource {
  const DisabledPushSource();

  @override
  Stream<PushMessage> get foreground => const Stream<PushMessage>.empty();

  @override
  Stream<PushMessage> get opened => const Stream<PushMessage>.empty();

  @override
  Future<PushMessage?> launchedBy() async => null;

  @override
  Future<PushPermission> permission() async => PushPermission.denied;

  @override
  Future<PushPermission> request() async => PushPermission.denied;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream<String>.empty();
}

final pushSourceProvider = Provider<PushSource>((ref) {
  if (!AppEnv.firebaseEnabled ||
      Platform.environment.containsKey('FLUTTER_TEST')) {
    return const DisabledPushSource();
  }
  return const FirebasePushSource();
});
