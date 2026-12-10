import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_text_field.dart';
import '../../design/widgets/policy_links.dart';
import '../../l10n/l10n.dart';
import 'auth_repository.dart';
import 'google_sign_in_button.dart';
import 'login_controller.dart';

/// Sign in with a mobile number: the SMS code is checked on the next screen.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  late final _controller = TextEditingController(
    text: IndianPhone.format(ref.read(loginProvider).phone),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = IndianPhone.national(_controller.text);
    final opened = await ref.read(loginProvider.notifier).sendCode(phone);
    if (!mounted) return;
    if (opened) {
      unawaited(context.push(Routes.loginCode));
    } else if (ref.read(loginProvider).error == AuthFailureKind.network) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.accountOffline),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginProvider);
    final c = context.colors;
    final t = context.text;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    const alternatives = Column(
      children: [
        GoogleSignInOption(),
        SizedBox(height: IdSpace.s3),
        PolicyLinks(),
      ],
    );
    final error = switch (state.error) {
      AuthFailureKind.invalidNumber => context.l10n.phoneScreenInvalid,
      AuthFailureKind.unknown => context.l10n.phoneScreenSendFailed,
      _ => null,
    };

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: appBarFill(c.surface),
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.welcome),
        ),
      ),
      body: SafeArea(
        top: false,
        child: AutofillGroup(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s5,
                    IdSpace.s6,
                    IdSpace.s5,
                    IdSpace.s6,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(context.l10n.phoneScreenTitle, style: t.headline),
                    ),
                    const SizedBox(height: IdSpace.s2),
                    Text(
                      context.l10n.phoneScreenSubtitle,
                      style: t.bodyLg.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: IdSpace.s8),
                    IdTextField(
                      label: context.l10n.editProfileMobileNumber,
                      controller: _controller,
                      prefixText: '+91', // l10n-ignore: country code
                      hint: '98765 43210', // l10n-ignore: example number
                      help: context.l10n.phoneScreenHelp,
                      error: error,
                      autofocus: true,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational,
                      ],
                      inputFormatters: [IndianPhoneFormatter()],
                      onChanged: (_) =>
                          ref.read(loginProvider.notifier).clearError(),
                      onSubmitted: (_) => _submit(),
                    ),
                    // Keep secondary sign-in and policy links reachable without
                    // letting their large-text height crowd out the input.
                    if (keyboardOpen) alternatives,
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  IdSpace.s5,
                  IdSpace.s3,
                  IdSpace.s5,
                  IdSpace.s4,
                ),
                child: Column(
                  children: [
                    IdButton(
                      label: context.l10n.phoneScreenSendCode,
                      expand: true,
                      loading: state.busy,
                      onPressed: state.googleBusy || state.appleBusy ? null : _submit,
                    ),
                    if (!keyboardOpen) alternatives,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
