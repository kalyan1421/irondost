import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../app/env.dart';
import '../../core/phone.dart';
import '../../firebase_options.dart';

enum AuthFailureKind {
  invalidNumber,
  invalidCode,
  codeExpired,

  /// Firebase's per-number or per-device limit; the customer has to wait.
  tooManyRequests,

  /// The customer closed the Google account picker. Not an error worth a message.
  googleCancelled,

  /// Google sign-in is not set up in this build (no OAuth client in the Firebase config), or Google Play services are missing.
  googleUnavailable,

  /// The customer dismissed the Sign in with Apple prompt. Not an error worth a message.
  appleCancelled,

  /// Sign in with Apple is unavailable or not configured in this build.
  appleUnavailable,
  network,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind, [this.message]);
  final AuthFailureKind kind;
  final String? message;

  @override
  String toString() => 'AuthFailure($kind, $message)';
}

/// A code was sent to [phone] (10-digit national number). [autoVerified] means Android
/// read the SMS itself and the customer is already signed in.
class PhoneChallenge {
  const PhoneChallenge({
    required this.phone,
    required this.verificationId,
    this.resendToken,
    this.autoVerified = false,
  });
  final String phone;
  final String verificationId;
  final int? resendToken;
  final bool autoVerified;
}

/// Phone-number, Google and Sign in with Apple sign-in. The API only ever sees the resulting ID token.
abstract class AuthRepository {
  /// Whether a previous sign-in is still on this phone.
  Future<bool> hasCredentials();

  /// The bearer token for API calls, or null when signed out.
  Future<String?> token({bool forceRefresh = false});

  /// Sends an SMS code. [onAutoVerified] runs if Android verifies the number without the code.
  Future<PhoneChallenge> sendCode(String phone, {PhoneChallenge? resendOf, void Function()? onAutoVerified});

  /// Signs in with the code.
  Future<void> confirmCode(PhoneChallenge challenge, String code);

  /// Signs in with a Google account. Throws [AuthFailure] when cancelled or not set up.
  Future<void> signInWithGoogle();

  /// Signs in with an Apple account. Throws [AuthFailure] when cancelled or unavailable.
  Future<void> signInWithApple();

  /// Revokes the Sign in with Apple token before deleting an Apple-backed account.
  /// No-op when the current user did not sign in with Apple.
  Future<void> revokeAppleIfNeeded();

  Future<void> signOut();
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppEnv.devAuth ? DevAuthRepository() : FirebaseAuthRepository(FirebaseAuth.instance),
);

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);
  final FirebaseAuth _auth;

  @override
  Future<bool> hasCredentials() async => _auth.currentUser != null;

  @override
  Future<String?> token({bool forceRefresh = false}) async => _auth.currentUser?.getIdToken(forceRefresh);

  @override
  Future<PhoneChallenge> sendCode(String phone, {PhoneChallenge? resendOf, void Function()? onAutoVerified}) {
    final result = Completer<PhoneChallenge>();
    _auth.verifyPhoneNumber(
      phoneNumber: IndianPhone.e164(phone),
      forceResendingToken: resendOf?.resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        try {
          await _auth.signInWithCredential(credential);
          if (!result.isCompleted) {
            result.complete(PhoneChallenge(phone: phone, verificationId: '', autoVerified: true));
          } else {
            onAutoVerified?.call();
          }
        } on FirebaseAuthException catch (e) {
          if (!result.isCompleted) result.completeError(_map(e));
        }
      },
      verificationFailed: (e) {
        if (!result.isCompleted) result.completeError(_map(e));
      },
      codeSent: (verificationId, resendToken) {
        if (!result.isCompleted) {
          result.complete(PhoneChallenge(phone: phone, verificationId: verificationId, resendToken: resendToken));
        }
      },
      codeAutoRetrievalTimeout: (_) {},
    );
    return result.future;
  }

  @override
  Future<void> confirmCode(PhoneChallenge challenge, String code) async {
    try {
      await _auth.signInWithCredential(PhoneAuthProvider.credential(verificationId: challenge.verificationId, smsCode: code));
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    // The iOS SDK ends the app with an exception, not an error, when the OAuth client or the URL scheme is missing, so do not
    // call it until the Firebase config says it is set up. Android reports a normal error instead.
    final options = DefaultFirebaseOptions.currentPlatform;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    if (isIos && (options.iosClientId ?? '').isEmpty) {
      throw const AuthFailure(AuthFailureKind.googleUnavailable, 'No iOS OAuth client in the Firebase config'); // l10n-ignore: developer message
    }
    try {
      final google = GoogleSignIn.instance;
      if (!_googleReady) {
        await google.initialize(clientId: isIos ? options.iosClientId : null);
        _googleReady = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure(AuthFailureKind.googleUnavailable, 'Google returned no ID token'); // l10n-ignore: developer message
      await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
    } on GoogleSignInException catch (e) {
      throw _mapGoogle(e);
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    } on PlatformException catch (e) {
      throw AuthFailure(AuthFailureKind.googleUnavailable, e.message ?? e.code);
    }
  }

  bool _googleReady = false;

  static AuthFailure _mapGoogle(GoogleSignInException e) => switch (e.code) {
        GoogleSignInExceptionCode.canceled => AuthFailure(AuthFailureKind.googleCancelled, e.description),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError ||
        GoogleSignInExceptionCode.uiUnavailable =>
          AuthFailure(AuthFailureKind.googleUnavailable, e.description),
        GoogleSignInExceptionCode.interrupted => AuthFailure(AuthFailureKind.network, e.description),
        _ => AuthFailure(AuthFailureKind.unknown, e.description),
      };

  @override
  Future<void> signInWithApple() async {
    try {
      final rawNonce = generateNonce();
      final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        nonce: hashedNonce,
      );
      final idToken = apple.identityToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(AuthFailureKind.appleUnavailable, 'Apple returned no ID token'); // l10n-ignore: developer message
      }
      final credential = OAuthProvider('apple.com').credential(
        idToken: idToken,
        rawNonce: rawNonce,
        accessToken: apple.authorizationCode,
      );
      final signedIn = await _auth.signInWithCredential(credential);
      final fullName = [apple.givenName, apple.familyName]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .join(' ');
      final user = signedIn.user ?? _auth.currentUser;
      if (fullName.isNotEmpty && user != null && (user.displayName ?? '').trim().isEmpty) {
        await user.updateDisplayName(fullName);
        await user.getIdToken(true);
      }
    } on SignInWithAppleException catch (e) {
      throw _mapApple(e);
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    } on PlatformException catch (e) {
      throw AuthFailure(AuthFailureKind.appleUnavailable, e.message ?? e.code);
    }
  }

  @override
  Future<void> revokeAppleIfNeeded() async {
    final user = _auth.currentUser;
    if (user == null || !user.providerData.any((p) => p.providerId == 'apple.com')) return;
    try {
      final apple = await SignInWithApple.getAppleIDCredential(scopes: const []);
      await _auth.revokeTokenWithAuthorizationCode(apple.authorizationCode);
    } on SignInWithAppleException catch (e) {
      throw _mapApple(e);
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    } on PlatformException catch (e) {
      throw AuthFailure(AuthFailureKind.appleUnavailable, e.message ?? e.code);
    }
  }

  static AuthFailure _mapApple(SignInWithAppleException e) => switch (e) {
        SignInWithAppleAuthorizationException(:final code, :final message) when code == AuthorizationErrorCode.canceled =>
          AuthFailure(AuthFailureKind.appleCancelled, message),
        SignInWithAppleAuthorizationException(:final message) => AuthFailure(AuthFailureKind.appleUnavailable, message),
        SignInWithAppleNotSupportedException(:final message) => AuthFailure(AuthFailureKind.appleUnavailable, message),
        SignInWithAppleCredentialsException(:final message) => AuthFailure(AuthFailureKind.appleUnavailable, message),
        UnknownSignInWithAppleException(:final message, :final code) =>
          AuthFailure(AuthFailureKind.appleUnavailable, message ?? code),
        _ => AuthFailure(AuthFailureKind.appleUnavailable, e.toString()),
      };

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } on Object {
        // Signing out of Firebase is what ends the session; Google's own state is a courtesy.
      }
    }
  }

  static AuthFailure _map(FirebaseAuthException e) => switch (e.code) {
        'invalid-phone-number' || 'missing-phone-number' => AuthFailure(AuthFailureKind.invalidNumber, e.message),
        'invalid-verification-code' || 'missing-verification-code' => AuthFailure(AuthFailureKind.invalidCode, e.message),
        'session-expired' || 'code-expired' || 'invalid-verification-id' => AuthFailure(AuthFailureKind.codeExpired, e.message),
        'too-many-requests' || 'quota-exceeded' => AuthFailure(AuthFailureKind.tooManyRequests, e.message),
        'network-request-failed' => AuthFailure(AuthFailureKind.network, e.message),
        _ => AuthFailure(AuthFailureKind.unknown, e.message ?? e.code),
      };
}

/// Local development without Firebase: any 6-digit code signs in, except 000000, which
/// behaves like a wrong code. "Continue with Google" signs in as [googleEmail] and "Sign in with Apple" signs in as
/// [appleEmail]. The API must run with AUTH_DEV_BYPASS=true.
class DevAuthRepository implements AuthRepository {
  DevAuthRepository([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'dev_auth_phone';
  static const _googleKey = 'dev_auth_google_email';
  static const _appleKey = 'dev_auth_apple_email';
  static const wrongCode = '000000';

  /// The account "Continue with Google" signs in as in dev mode.
  static const googleEmail = 'dev.customer@example.com'; // l10n-ignore: dev account

  /// The account "Sign in with Apple" signs in as in dev mode.
  static const appleEmail = 'dev.apple@example.com'; // l10n-ignore: dev account

  String? _phone;
  String? _google;
  String? _apple;
  bool _loaded = false;

  Future<void> _load() async {
    if (_loaded) return;
    _phone = await _storage.read(key: _key);
    _google = await _storage.read(key: _googleKey);
    _apple = await _storage.read(key: _appleKey);
    _loaded = true;
  }

  @override
  Future<bool> hasCredentials() async {
    await _load();
    return _phone != null || _google != null || _apple != null;
  }

  @override
  Future<String?> token({bool forceRefresh = false}) async {
    await _load();
    if (_apple != null) return 'dev-apple:$_apple';
    if (_google != null) return 'dev-google:$_google';
    return _phone == null ? null : 'dev:$_phone';
  }

  @override
  Future<PhoneChallenge> sendCode(String phone, {PhoneChallenge? resendOf, void Function()? onAutoVerified}) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return PhoneChallenge(phone: phone, verificationId: 'dev');
  }

  @override
  Future<void> confirmCode(PhoneChallenge challenge, String code) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (code == wrongCode) throw const AuthFailure(AuthFailureKind.invalidCode);
    await _load();
    _phone = challenge.phone;
    _google = null;
    _apple = null;
    await _storage.delete(key: _googleKey);
    await _storage.delete(key: _appleKey);
    await _storage.write(key: _key, value: challenge.phone);
  }

  @override
  Future<void> signInWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _load();
    _google = googleEmail;
    _phone = null;
    _apple = null;
    await _storage.write(key: _googleKey, value: googleEmail);
    await _storage.delete(key: _key);
    await _storage.delete(key: _appleKey);
  }

  @override
  Future<void> signInWithApple() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _load();
    _apple = appleEmail;
    _google = null;
    _phone = null;
    await _storage.write(key: _appleKey, value: appleEmail);
    await _storage.delete(key: _googleKey);
    await _storage.delete(key: _key);
  }

  @override
  Future<void> revokeAppleIfNeeded() async {}

  @override
  Future<void> signOut() async {
    _phone = null;
    _google = null;
    _apple = null;
    _loaded = true;
    await _storage.delete(key: _key);
    await _storage.delete(key: _googleKey);
    await _storage.delete(key: _appleKey);
  }
}
