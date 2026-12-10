import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart' show AppleLogoPainter;

import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../l10n/l10n.dart';
import 'auth_repository.dart';
import 'login_controller.dart';

/// "Sign in with Apple" (iPhone only): Apple's black (light pages) or white (dark pages) button style, sized to match the app's 52 dp pill buttons.
class AppleSignInButton extends ConsumerWidget {
  const AppleSignInButton({super.key});

  Future<void> _signIn(BuildContext context, WidgetRef ref) async {
    final failure = await ref.read(loginProvider.notifier).signInWithApple();
    if (!context.mounted || failure == null) return;
    final message = switch (failure) {
      AuthFailureKind.appleCancelled => null,
      AuthFailureKind.appleUnavailable => context.l10n.appleSignInUnavailable,
      AuthFailureKind.network => context.l10n.accountOffline,
      _ => context.l10n.appleSignInFailed,
    };
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(loginProvider.select((s) => s.appleBusy));
    final otherBusy = ref.watch(loginProvider.select((s) => s.busy || s.googleBusy));
    final label = context.l10n.appleSignInContinue;
    // Apple's two button styles: black on light pages, white on dark ones (Human Interface Guidelines).
    final dark = context.isDark;
    final fill = dark ? Colors.white : Colors.black; // token-ignore: Apple's own Sign in with Apple colours
    final ink = dark ? Colors.black : Colors.white; // token-ignore: Apple's own Sign in with Apple colours

    final Widget content = busy
        ? ProgressIndicatorTheme(
            data: ProgressIndicatorThemeData(color: ink),
            child: const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: SizedBox(
                  width: 15,
                  height: 18,
                  child: CustomPaint(painter: AppleLogoPainter(color: ink)),
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              Flexible(
                child: Text(label, textAlign: TextAlign.center, softWrap: true),
              ),
            ],
          );

    return SizedBox(
      width: double.infinity,
      child: Semantics(
        button: true,
        enabled: !busy && !otherBusy,
        label: busy ? context.l10n.idButtonLoading(label) : null,
        excludeSemantics: busy,
        child: FilledButton( // token-ignore: Apple's Sign in with Apple style; IdButton has no such variant
          style: FilledButton.styleFrom(
            backgroundColor: fill,
            foregroundColor: ink,
            disabledBackgroundColor: busy ? fill : fill.withValues(alpha: 0.38),
            disabledForegroundColor: busy ? ink : ink.withValues(alpha: 0.6),
          ),
          onPressed: busy || otherBusy ? null : () => _signIn(context, ref),
          child: content,
        ),
      ),
    );
  }
}

/// "Sign in with Google": signs in, or signs up on the first time. A Google or Apple customer adds a mobile number
/// later, when they first book (see the add-number screens).
class GoogleSignInButton extends ConsumerWidget {
  const GoogleSignInButton({super.key});

  Future<void> _signIn(BuildContext context, WidgetRef ref) async {
    final failure = await ref.read(loginProvider.notifier).signInWithGoogle();
    if (!context.mounted || failure == null) return;
    final message = switch (failure) {
      // They closed the account picker themselves.
      AuthFailureKind.googleCancelled => null,
      AuthFailureKind.googleUnavailable => context.l10n.googleSignInUnavailable,
      AuthFailureKind.network => context.l10n.accountOffline,
      _ => context.l10n.googleSignInFailed,
    };
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(loginProvider.select((s) => s.googleBusy));
    final otherBusy = ref.watch(loginProvider.select((s) => s.busy || s.appleBusy));
    return IdButton.outline(
      label: context.l10n.googleSignInContinue,
      // Google's own four-colour G, as its branding asks; decorative, the label says what the button does.
      leading: ExcludeSemantics(
        child: SvgPicture.asset('assets/brand/google-g.svg', key: const ValueKey('google-g-mark')),
      ),
      expand: true,
      loading: busy,
      onPressed: otherBusy ? null : () => _signIn(context, ref),
    );
  }
}

typedef SocialSignInOptions = GoogleSignInOption;

/// Social sign-in options under the "or" divider: Sign in with Apple (first) + Continue with Google on iPhone,
/// and Sign in with Google on Android.
class GoogleSignInOption extends StatelessWidget {
  const GoogleSignInOption({super.key});

  static bool get offered => true;

  @override
  Widget build(BuildContext context) {
    if (!offered) return const SizedBox.shrink();
    final showApple = defaultTargetPlatform == TargetPlatform.iOS;
    return Column(
      children: [
        const SizedBox(height: IdSpace.s3),
        const OrDivider(),
        const SizedBox(height: IdSpace.s3),
        if (showApple) ...[
          const AppleSignInButton(),
          const SizedBox(height: IdSpace.s2),
        ],
        const GoogleSignInButton(),
      ],
    );
  }
}

/// A quiet "or" between the two ways to sign in.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Divider(color: c.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
          child: Text(context.l10n.googleSignInOr, style: context.text.caption.copyWith(color: c.textMuted)),
        ),
        Expanded(child: Divider(color: c.border)),
      ],
    );
  }
}
