import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../data/wake_retry.dart';
import '../payment/pending_payment.dart';
import '../push/device_registrar.dart';
import '../push/live_activities.dart';
import '../push/live_progress.dart';
import 'auth_repository.dart';
import 'login_controller.dart' show loginProvider;

/// The signed-in customer, as the app needs them.
class Profile {
  const Profile({required this.id, this.phone, this.phoneVerified = false, this.name, this.email, required this.isComplete});

  factory Profile.fromUser(UserDto u) =>
      Profile(id: u.id, phone: u.phone, phoneVerified: u.phoneVerified, name: u.name, email: u.email, isComplete: u.isProfileComplete);
  factory Profile.fromMe(MeDto u) =>
      Profile(id: u.id, phone: u.phone, phoneVerified: u.phoneVerified, name: u.name, email: u.email, isComplete: u.isProfileComplete);

  final String id;

  /// E.164, e.g. +919876543210. Null for a customer who signed in with Google and has not added a number yet.
  final String? phone;

  /// The number signs this customer in (confirmed by an SMS code), so it cannot be changed here. False when the customer
  /// typed it at checkout; they can change it.
  final bool phoneVerified;
  final String? name;
  final String? email;
  final bool isComplete;

  /// Orders need a number: the pickup partner calls it.
  bool get hasPhone => phone != null;

  String get firstName => (name ?? '').trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }
}

sealed class Session {
  const Session();
}

class SignedOut extends Session {
  const SignedOut();
}

class SignedIn extends Session {
  const SignedIn(this.profile);
  final Profile profile;
}

/// The account exists but staff have disabled it (`ACCOUNT_DISABLED`).
class AccountPaused extends Session {
  const AccountPaused();
}

/// A staff or partner number tried the customer app (`WRONG_APP`).
class WrongApp extends Session {
  const WrongApp();
}

final sessionProvider = AsyncNotifierProvider<SessionController, Session>(SessionController.new);

/// Who is signed in (the customer's id), or null. Providers that only care *who* it is watch this rather than the whole
/// session, so a change to the profile (a new name, a number just verified) does not restart them.
final signedInUserIdProvider = Provider<String?>(
  (ref) => switch (ref.watch(sessionProvider).value) {
    SignedIn(:final profile) => profile.id,
    _ => null,
  },
);

/// Who is signed in. Errors (offline, server down) surface as AsyncError so the app can show
/// the right screen and retry.
class SessionController extends AsyncNotifier<Session> {
  @override
  Future<Session> build() async {
    final auth = ref.watch(authRepositoryProvider);
    if (!await auth.hasCredentials()) return const SignedOut();
    return _start();
  }

  Future<Session> _start() async {
    final api = ref.read(apiProvider);
    try {
      final user = await WakeRetry.run(() => api.auth.authControllerSession(body: const StartSessionDto(app: ClientApp.customer)));
      // Push registration must never block or fail sign-in.
      unawaited(ref.read(deviceRegistrarProvider).register());
      return SignedIn(Profile.fromUser(user));
    } catch (error) {
      final failure = ApiFailure.from(error);
      switch (failure.code) {
        case 'ACCOUNT_DISABLED':
          return const AccountPaused();
        case 'WRONG_APP':
          await ref.read(authRepositoryProvider).signOut();
          return const WrongApp();
      }
      if (failure.kind == ApiFailureKind.unauthorized) {
        await ref.read(authRepositoryProvider).signOut();
        return const SignedOut();
      }
      throw failure;
    }
  }

  /// Call after the SMS code is confirmed, or after Google sign-in.
  Future<void> signedIn() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_start);
  }

  /// Saves the mobile number a customer typed at checkout. There is no SMS code: the pickup partner only needs a number to call.
  /// [phone] is the 10-digit national number. Throws [ApiFailure] when the API refuses it or cannot be reached.
  Future<void> savePhone(String phone) async {
    final me = await ref.read(apiProvider).me.usersControllerUpdate(body: UpdateMeDto(phone: IndianPhone.e164(phone)));
    state = AsyncData(SignedIn(Profile.fromMe(me)));
  }

  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  Future<void> saveProfile({required String name, String? email}) async {
    final me = await ref.read(apiProvider).me.usersControllerUpdate(
          body: UpdateMeDto(name: name, email: (email == null || email.isEmpty) ? null : email),
        );
    state = AsyncData(SignedIn(Profile.fromMe(me)));
  }

  /// The account was deleted on the server: sign this phone out without asking the API to unregister
  /// the device (the server already removed it, and the token no longer belongs to anyone).
  Future<void> accountDeleted() async {
    await _clearLockScreen();
    await ref.read(authRepositoryProvider).signOut();
    ref.read(pendingPaymentStoreProvider).clear();
    // "Use a different account" must start from an empty number box, not the last customer's number.
    ref.invalidate(loginProvider);
    state = const AsyncData(SignedOut());
  }

  Future<void> signOut() async {
    await _clearLockScreen();
    await ref.read(deviceRegistrarProvider).unregister();
    await ref.read(authRepositoryProvider).signOut();
    ref.read(pendingPaymentStoreProvider).clear();
    // "Use a different account" must start from an empty number box, not the last customer's number.
    ref.invalidate(loginProvider);
    state = const AsyncData(SignedOut());
  }

  /// This account's orders leave the lock screen and the notification shade with it, before someone else signs in.
  Future<void> _clearLockScreen() async {
    try {
      await ref.read(liveActivitiesProvider).sync(const []);
      await ref.read(orderProgressDisplayProvider).clearExcept(const {});
    } catch (_) {
      // Never stands in the way of signing out.
    }
  }
}
