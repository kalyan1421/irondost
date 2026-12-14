import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/env.dart';
import '../../core/phone.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/otp_input.dart';
import '../../design/widgets/state_view.dart';
import '../../l10n/l10n.dart';
import 'auth_repository.dart';
import 'login_controller.dart';
import 'session.dart';

/// The 6-digit code screen that finishes signing in with a mobile number.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _code = TextEditingController();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Repaints the resend countdown.
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify(String code) async {
    await ref.read(loginProvider.notifier).verify(code);
    if (!mounted) return;
    if (ref.read(loginProvider).error != null) _code.clear();
  }

  void _changeNumber() {
    ref.read(loginProvider.notifier).reset();
    context.canPop() ? context.pop() : context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginProvider);
    final c = context.colors;
    final t = context.text;

    ref.listen(sessionProvider, (_, next) {
      if (next.value is WrongApp) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.otpScreenStaff),
          ),
        );
        _changeNumber();
      }
    });

    if (state.locked) {
      return Scaffold(
        backgroundColor: context.plainPage,
        appBar: AppBar(
          backgroundColor: appBarFill(context.plainPage),
          leading: BackButton(onPressed: _changeNumber),
        ),
        body: StateView(
          icon: LucideIcons.lock,
          tone: StateTone.warning,
          title: context.l10n.otpScreenLockedTitle,
          body: context.l10n.otpScreenLockedBody(IndianPhone.format(state.phone, withCode: true)),
          primary: IdButton.outline(
            label: context.l10n.otpScreenDifferentNumber,
            onPressed: _changeNumber,
          ),
        ),
      );
    }

    final remaining = state.resendAt?.difference(DateTime.now());
    final canResend = remaining == null || remaining.isNegative;
    final error = switch (state.error) {
      AuthFailureKind.invalidCode => context.l10n.otpScreenIncorrect,
      AuthFailureKind.codeExpired => context.l10n.otpScreenExpired,
      AuthFailureKind.network => context.l10n.accountOffline,
      AuthFailureKind.unknown => context.l10n.otpScreenCheckFailed,
      _ => null,
    };

    return Scaffold(
      backgroundColor: context.plainPage,
      appBar: AppBar(
        backgroundColor: appBarFill(context.plainPage),
        leading: BackButton(onPressed: _changeNumber),
      ),
      body: SafeArea(
        top: false,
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
                    child: Text(context.l10n.otpScreenTitle, style: t.headline),
                  ),
                  const SizedBox(height: IdSpace.s2),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    // A word space between the number's full stop and "Change".
                    spacing: IdSpace.s1,
                    children: [
                      Text(
                        context.l10n.otpScreenSentTo(IndianPhone.format(state.phone, withCode: true)),
                        style: t.bodyLg.copyWith(color: c.textMuted),
                      ),
                      IdButton.text(label: context.l10n.otpScreenChange, onPressed: _changeNumber),
                    ],
                  ),
                  const SizedBox(height: IdSpace.s5),
                  Text(context.l10n.otpScreenCodeLabel, style: t.labelSm),
                  const SizedBox(height: IdSpace.s3),
                  OtpInput(
                    controller: _code,
                    hasError: error != null,
                    enabled: !state.busy,
                    onCompleted: _verify,
                  ),
                  const SizedBox(height: IdSpace.s3),
                  if (error != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.circleAlert,
                          size: IdSize.iconSm,
                          color: c.danger,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: t.caption.copyWith(color: c.danger),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: IdSpace.s2),
                  if (canResend)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IdButton.text(
                        label: context.l10n.otpScreenResend,
                        loading: state.busy,
                        onPressed: ref.read(loginProvider.notifier).resend,
                      ),
                    )
                  else
                    Text(
                      context.l10n.otpScreenResendIn('0:${remaining.inSeconds.toString().padLeft(2, '0')}'), // l10n-ignore: countdown digits
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                  const SizedBox(height: IdSpace.s5),
                  _Hint(
                    AppEnv.devAuth
                        ? 'Dev sign-in: any 6 digits work. 000000 acts like a wrong code.' // l10n-ignore: dev builds only
                        : Theme.of(context).platform == TargetPlatform.iOS
                        ? context.l10n.otpScreenHintIos
                        : context.l10n.otpScreenHintAndroid,
                  ),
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
              // Disabled until all six digits are in, so it never looks ready with nothing typed.
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _code,
                builder: (context, code, _) => IdButton(
                  label: context.l10n.otpScreenVerify,
                  expand: true,
                  loading: state.busy,
                  onPressed: code.text.length == 6 ? () => _verify(code.text) : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(text, style: context.text.caption.copyWith(color: c.textMuted));
  }
}
