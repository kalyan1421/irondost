import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_text_field.dart';
import '../../l10n/l10n.dart';
import 'phone_asked.dart';
import 'session.dart';

/// Where a customer types the mobile number the pickup partner calls: from checkout the first time they book (a Google
/// customer has none), or from their account to correct it. There is no SMS code. Pops `true` once the number is saved.
///
/// With [setup] it is the step right after a first sign-in without a number: "Not now" skips it, and either way the router
/// moves on to Home.
class AddPhoneScreen extends ConsumerStatefulWidget {
  const AddPhoneScreen({super.key, this.setup = false});

  final bool setup;

  @override
  ConsumerState<AddPhoneScreen> createState() => _AddPhoneScreenState();
}

class _AddPhoneScreenState extends ConsumerState<AddPhoneScreen> {
  late final _controller = TextEditingController(text: IndianPhone.format(IndianPhone.national(_current ?? '')));
  String? _error;
  bool _saving = false;

  String? get _current => switch (ref.read(sessionProvider).value) {
    SignedIn(:final profile) => profile.phone,
    _ => null,
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final phone = IndianPhone.national(_controller.text);
    if (!IndianPhone.isValid(phone)) {
      setState(() => _error = context.l10n.phoneScreenInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).savePhone(phone);
      if (!mounted) return;
      if (widget.setup) {
        ref.read(phoneAskedProvider.notifier).markAsked();
      } else {
        context.pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      final failure = ApiFailure.from(e);
      setState(() {
        _saving = false;
        _error = switch (failure.code) {
          'INVALID_PHONE' => context.l10n.phoneScreenInvalid,
          _ when failure.isConnectivity => context.l10n.accountOffline,
          _ => context.l10n.addPhoneSaveFailed,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final changing = _current != null;

    return Scaffold(
      backgroundColor: context.plainPage,
      appBar: AppBar(backgroundColor: appBarFill(context.plainPage), automaticallyImplyLeading: !widget.setup),
      body: SafeArea(
        top: false,
        child: AutofillGroup(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(IdSpace.s5, IdSpace.s6, IdSpace.s5, IdSpace.s6),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(changing ? context.l10n.addPhoneChangeTitle : context.l10n.addPhoneAddTitle, style: t.headline),
                    ),
                    const SizedBox(height: IdSpace.s2),
                    Text(
                      context.l10n.addPhoneSubtitle,
                      style: t.bodyLg.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: IdSpace.s8),
                    IdTextField(
                      label: context.l10n.editProfileMobileNumber,
                      controller: _controller,
                      prefixText: '+91', // l10n-ignore: country code
                      hint: '98765 43210', // l10n-ignore: example number
                      error: _error,
                      autofocus: true,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      inputFormatters: [IndianPhoneFormatter()],
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _save(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(IdSpace.s5, IdSpace.s3, IdSpace.s5, IdSpace.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    IdButton(label: context.l10n.addPhoneSave, expand: true, loading: _saving, onPressed: _save),
                    if (widget.setup) ...[
                      const SizedBox(height: IdSpace.s1),
                      IdButton.text(
                        label: context.l10n.notificationPermissionNotNow,
                        onPressed: _saving ? null : ref.read(phoneAskedProvider.notifier).markAsked,
                      ),
                    ],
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
