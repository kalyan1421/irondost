import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/env.dart';
import '../../core/phone.dart';
import '../../data/api_failure.dart';
import '../../design/theme.dart';
import '../../design/widgets/brand_logo.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'auth_repository.dart';

/// Maps an [AuthFailure] or [ApiFailure] thrown during sign-in to clear user-facing copy.
String signInErrorText(Object error, AppLocalizations l10n) {
  if (error is AuthFailure) {
    return switch (error.kind) {
      AuthFailureKind.firebaseNotConfigured => l10n.signInErrorFirebaseDisabled,
      AuthFailureKind.invalidCredentials => l10n.signInErrorWrongPassword,
      AuthFailureKind.tooManyAttempts => l10n.signInErrorTooManyTries,
      AuthFailureKind.staffOnly => l10n.signInErrorStaffOnly,
      AuthFailureKind.accountDisabled => l10n.signInErrorAccountDisabled,
      AuthFailureKind.notRegistered => l10n.signInErrorNotRegistered,
      AuthFailureKind.invalidPhone => l10n.signInDevPhoneInvalid,
      AuthFailureKind.offline => l10n.signInErrorOffline,
      AuthFailureKind.timeout => l10n.signInErrorTimeout,
      AuthFailureKind.server =>
        (error.message != null && error.message!.trim().isNotEmpty)
            ? error.message!.trim()
            : l10n.signInErrorServer,
    };
  }

  final failure = ApiFailure.from(error);
  if (failure.isTooManyRequests) {
    return l10n.signInErrorTooManyTries;
  }
  return switch (failure.code) {
    'WRONG_APP' => l10n.signInErrorStaffOnly,
    'ACCOUNT_DISABLED' => l10n.signInErrorAccountDisabled,
    'NOT_REGISTERED' => l10n.signInErrorNotRegistered,
    _ => switch (failure.kind) {
      ApiFailureKind.unauthorized => l10n.signInErrorWrongPassword,
      ApiFailureKind.offline => l10n.signInErrorOffline,
      ApiFailureKind.timeout => l10n.signInErrorTimeout,
      ApiFailureKind.server => l10n.signInErrorServer,
      ApiFailureKind.rejected =>
        failure.message.isNotEmpty ? failure.message : l10n.signInErrorServer,
    },
  };
}

String? _noticeText(AuthNotice? notice, AppLocalizations l10n) =>
    switch (notice) {
      null => null,
      AuthNotice.staffOnly => l10n.signInErrorStaffOnly,
      AuthNotice.accountDisabled => l10n.signInErrorAccountDisabled,
      AuthNotice.notRegistered => l10n.signInErrorNotRegistered,
    };

/// Staff sign-in screen (`/sign-in`): email + password, plus dev-only phone bypass when [AppEnv.isDev] is true.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  static final RegExp _emailPattern = RegExp(
    r'^[^\s@:]+@[^\s@:.]+(?:\.[^\s@:.]+)+$',
  );

  final GlobalKey<FormState> _emailFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _devFormKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final TextEditingController _devPhoneController = TextEditingController(
    text: AppEnv.devAdminPhone,
  );

  bool _obscurePassword = true;
  bool _submittingEmail = false;
  bool _submittingDev = false;
  String? _errorMessage;

  bool get _busy => _submittingEmail || _submittingDev;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _devPhoneController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? raw, AppLocalizations l10n) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return l10n.signInEmailRequired;
    if (!_emailPattern.hasMatch(trimmed)) return l10n.signInEmailInvalid;
    return null;
  }

  String? _validatePassword(String? raw, AppLocalizations l10n) {
    if (raw == null || raw.isEmpty) return l10n.signInPasswordRequired;
    return null;
  }

  String? _validateDevPhone(String? raw, AppLocalizations l10n) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return l10n.signInDevPhoneRequired;
    if (IndianPhone.normalize(trimmed) == null) {
      return l10n.signInDevPhoneInvalid;
    }
    return null;
  }

  Future<void> _submitEmail() async {
    if (_busy) return;
    final auth = ref.read(authRepositoryProvider)..clearNotice();
    setState(() => _errorMessage = null);

    final valid = _emailFormKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() => _submittingEmail = true);
    try {
      await auth.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      TextInput.finishAutofillContext();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = signInErrorText(error, context.l10n));
    } finally {
      if (mounted) {
        setState(() => _submittingEmail = false);
      }
    }
  }

  Future<void> _submitDev() async {
    if (_busy || !AppEnv.isDev) return;
    final auth = ref.read(authRepositoryProvider)..clearNotice();
    setState(() => _errorMessage = null);

    final valid = _devFormKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() => _submittingDev = true);
    try {
      await auth.devSignIn(phone: _devPhoneController.text.trim());
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = signInErrorText(error, context.l10n));
    } finally {
      if (mounted) {
        setState(() => _submittingDev = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final auth = ref.watch(authRepositoryProvider);

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final nonStaffUser =
            auth.currentUser != null && !isStaffRole(auth.currentUser!.role);
        final bannerMessage =
            _errorMessage ??
            (nonStaffUser
                ? l10n.signInErrorStaffOnly
                : _noticeText(auth.notice, l10n));

        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: IdSpace.s5,
                  vertical: IdSpace.s8,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandLogo(height: 36)),
                      const SizedBox(height: IdSpace.s6),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.signInTitle,
                          style: t.headline,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: IdSpace.s2),
                      Text(
                        l10n.signInSubtitle,
                        style: t.body.copyWith(color: c.textMuted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: IdSpace.s6),
                      if (bannerMessage != null) ...[
                        _ErrorBanner(message: bannerMessage),
                        const SizedBox(height: IdSpace.s4),
                      ],
                      IdCard(
                        padding: const EdgeInsets.all(IdSpace.s5),
                        child: AutofillGroup(
                          child: Form(
                            key: _emailFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(l10n.signInEmailLabel, style: t.labelSm),
                                const SizedBox(height: IdSpace.s2),
                                TextFormField(
                                  key: const ValueKey<String>('sign-in-email'),
                                  controller: _emailController,
                                  enabled: !_busy,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  decoration: InputDecoration(
                                    hintText: l10n.signInEmailHint,
                                  ),
                                  validator: (v) => _validateEmail(v, l10n),
                                ),
                                const SizedBox(height: IdSpace.s4),
                                Text(
                                  l10n.signInPasswordLabel,
                                  style: t.labelSm,
                                ),
                                const SizedBox(height: IdSpace.s2),
                                TextFormField(
                                  key: const ValueKey<String>(
                                    'sign-in-password',
                                  ),
                                  controller: _passwordController,
                                  enabled: !_busy,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  onFieldSubmitted: (_) =>
                                      unawaited(_submitEmail()),
                                  validator: (v) => _validatePassword(v, l10n),
                                  decoration: InputDecoration(
                                    suffixIcon: IconButton(
                                      key: const ValueKey<String>(
                                        'sign-in-toggle-password',
                                      ),
                                      tooltip: _obscurePassword
                                          ? l10n.signInShowPassword
                                          : l10n.signInHidePassword,
                                      onPressed: _busy
                                          ? null
                                          : () => setState(
                                              () => _obscurePassword =
                                                  !_obscurePassword,
                                            ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: IdSize.iconMd,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: IdSpace.s5),
                                FilledButton(
                                  key: const ValueKey<String>('sign-in-submit'),
                                  onPressed: _busy ? null : _submitEmail,
                                  child: _submittingEmail
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: c.onPrimary,
                                          ),
                                        )
                                      : Text(l10n.signInSubmitButton),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (AppEnv.isDev) ...[
                        const SizedBox(height: IdSpace.s5),
                        IdCard(
                          padding: const EdgeInsets.all(IdSpace.s5),
                          child: Form(
                            key: _devFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    l10n.signInDevSectionTitle,
                                    style: t.title,
                                  ),
                                ),
                                const SizedBox(height: IdSpace.s1),
                                Text(
                                  l10n.signInDevSectionBody,
                                  style: t.caption.copyWith(color: c.textMuted),
                                ),
                                const SizedBox(height: IdSpace.s4),
                                Text(
                                  l10n.signInDevPhoneLabel,
                                  style: t.labelSm,
                                ),
                                const SizedBox(height: IdSpace.s2),
                                TextFormField(
                                  key: const ValueKey<String>(
                                    'sign-in-dev-phone',
                                  ),
                                  controller: _devPhoneController,
                                  enabled: !_busy,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) =>
                                      unawaited(_submitDev()),
                                  decoration: InputDecoration(
                                    hintText: l10n.signInDevPhoneHint,
                                  ),
                                  validator: (v) => _validateDevPhone(v, l10n),
                                ),
                                const SizedBox(height: IdSpace.s4),
                                OutlinedButton(
                                  key: const ValueKey<String>(
                                    'sign-in-dev-submit',
                                  ),
                                  onPressed: _busy ? null : _submitDev,
                                  child: _submittingDev
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: c.primary,
                                          ),
                                        )
                                      : Text(l10n.signInDevSubmitButton),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey<String>('sign-in-error-banner'),
        padding: const EdgeInsets.all(IdSpace.s3),
        decoration: BoxDecoration(
          color: c.dangerSoft,
          borderRadius: BorderRadius.circular(IdRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: IdSize.iconMd, color: c.danger),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Text(
                message,
                style: context.text.body.copyWith(color: c.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
