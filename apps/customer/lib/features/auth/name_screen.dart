import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_text_field.dart';
import '../../l10n/l10n.dart';
import '../addresses/addresses_controller.dart';
import 'session.dart';

/// Shown once after the first sign-in, until the customer has a name.
/// Whether the name step ran in this setup. Apple and Google give us the name, so their customers skip it, and the
/// address step must not then say "Step 2 of 2".
final nameStepDoneProvider = NotifierProvider<NameStepDone, bool>(NameStepDone.new);

class NameStepDone extends Notifier<bool> {
  @override
  bool build() => false;

  void markDone() => state = true;
}

class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> {
  final _name = TextEditingController();
  late final TextEditingController _email;
  String? _nameError;
  String? _emailError;
  bool _saving = false;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    // A Google customer already has an email. Showing it keeps a blank field from erasing it on save.
    final existing = switch (ref.read(sessionProvider).value) {
      SignedIn(:final profile) => profile.email,
      _ => null,
    };
    _email = TextEditingController(text: existing ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    setState(() {
      _nameError = name.length < 2
          ? context.l10n.editProfileNameError
          : null;
      _emailError = email.isNotEmpty && !_emailPattern.hasMatch(email)
          ? context.l10n.editProfileEmailError
          : null;
    });
    if (_nameError != null || _emailError != null) return;

    setState(() => _saving = true);
    ref.read(nameStepDoneProvider.notifier).markDone();
    // The saved addresses load while this screen is up. If that failed (offline for a moment, API waking up), load them
    // again now: once the name is saved the next step needs them, and a failed list would only show the error screen.
    if (ref.read(addressesProvider).hasError) ref.invalidate(addressesProvider);
    try {
      await ref
          .read(sessionProvider.notifier)
          .saveProfile(name: name, email: email);
    } catch (e) {
      if (!mounted) return;
      final failure = ApiFailure.from(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure.isConnectivity
                ? context.l10n.accountOffline
                : context.l10n.editProfileSaveFailed,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Scaffold(
      backgroundColor: context.plainPage,
      body: SafeArea(
        child: AutofillGroup(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  IdSpace.s5,
                  IdSpace.s3,
                  IdSpace.s5,
                  0,
                ),
                child: Row(
                  children: [
                    Text(
                      context.l10n.nameScreenStep,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(width: IdSpace.s3),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2), // token-ignore: the 4 dp progress bar's ends
                        child: LinearProgressIndicator(
                          value: 0.5,
                          minHeight: 4,
                          color: c.primary,
                          backgroundColor: c.surfaceSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                      child: Text(
                        context.l10n.nameScreenTitle,
                        style: t.headline,
                      ),
                    ),
                    const SizedBox(height: IdSpace.s2),
                    Text(
                      context.l10n.nameScreenSubtitle,
                      style: t.bodyLg.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: 28),
                    IdTextField(
                      label: context.l10n.editProfileFullName,
                      controller: _name,
                      error: _nameError,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                    ),
                    const SizedBox(height: IdSpace.s5),
                    IdTextField(
                      label: context.l10n.editProfileEmailLabel,
                      controller: _email,
                      hint: 'you@example.com', // l10n-ignore: example address
                      help: context.l10n.nameScreenEmailHelp,
                      error: _emailError,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      onSubmitted: (_) => _save(),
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
                child: Column(
                  children: [
                    IdButton(
                      label: context.l10n.commonContinue,
                      expand: true,
                      loading: _saving,
                      onPressed: _save,
                    ),
                    const SizedBox(height: IdSpace.s2),
                    IdButton.text(
                      label: context.l10n.nameScreenDifferentAccount,
                      expand: true,
                      onPressed: _saving
                          ? null
                          : () => ref.read(sessionProvider.notifier).signOut(),
                    ),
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
