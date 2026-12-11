import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_text_field.dart';
import '../../l10n/l10n.dart';
import '../auth/session.dart';

/// Name and email can be changed. A mobile number that signs the customer in is shown but locked; one they typed at checkout
/// can be changed.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  String? _nameError;
  String? _emailError;
  bool _saving = false;
  bool _prefilled = false;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Profile? get _profile => switch (ref.read(sessionProvider).value) {
    SignedIn(:final profile) => profile,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _profile?.name ?? '');
    _email = TextEditingController(text: _profile?.email ?? '');
    _prefilled = _profile != null;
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
    try {
      await ref
          .read(sessionProvider.notifier)
          .saveProfile(name: name, email: email);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final saved = context.l10n.editProfileSaved;
      context.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(saved)));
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
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final profile = switch (ref.watch(sessionProvider).value) {
      SignedIn(:final profile) => profile,
      _ => null,
    };
    if (!_prefilled && profile != null) {
      _name.text = profile.name ?? '';
      _email.text = profile.email ?? '';
      _prefilled = true;
    }
    // Initials follow the name as it is typed.
    final initials = Profile(
      id: '',
      phone: '',
      name: _name.text,
      isComplete: true,
    ).initials;

    return Scaffold(
      backgroundColor: context.plainPage,
      appBar: AppBar(
        backgroundColor: appBarFill(context.plainPage),
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.account),
        ),
        title: Text(context.l10n.editProfileTitle, style: t.titleLg),
      ),
      body: SafeArea(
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
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        child: ExcludeSemantics(
                          child: Text(
                            initials,
                            textScaler: TextScaler.noScaling,
                            style: t.headline.copyWith(color: c.onPrimarySoft),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: IdSpace.s6),
                    IdTextField(
                      label: context.l10n.editProfileFullName,
                      controller: _name,
                      error: _nameError,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: IdSpace.s6),
                    IdTextField(
                      label: context.l10n.editProfileEmailLabel,
                      controller: _email,
                      hint: 'you@example.com', // l10n-ignore: example address
                      help: context.l10n.editProfileEmailHelp,
                      error: _emailError,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: IdSpace.s6),
                    _LockedPhone(phone: profile?.phone, verified: profile?.phoneVerified ?? false),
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
                child: IdButton(
                  label: context.l10n.editProfileSaveChanges,
                  expand: true,
                  loading: _saving,
                  onPressed: profile == null ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mobile number, read only, with how to change it.
class _LockedPhone extends StatelessWidget {
  const _LockedPhone({required this.phone, required this.verified});
  final String? phone;

  /// The number signs the customer in, so it cannot be changed here.
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    if (phone == null || !verified) {
      // Signed in with Google: the number is typed in (no SMS code) rather than locked, and can be corrected later.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.editProfileMobileNumber,
            style: t.label.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          if (phone != null) ...[
            Text(IndianPhone.display(phone!), style: t.bodyLg),
            const SizedBox(height: 2),
          ],
          Text(
            phone == null
                ? context.l10n.editProfileNoPhone
                : context.l10n.editProfilePartnerCalls,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s2),
          IdButton.outline(
            label: phone == null ? context.l10n.editProfileAddMobile : context.l10n.editProfileChangeMobile,
            onPressed: () => context.push<bool>(Routes.addPhone),
          ),
        ],
      );
    }
    final shown = IndianPhone.display(phone!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.editProfileMobileNumber,
          style: t.label.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Semantics(
          readOnly: true,
          label: context.l10n.editProfileLockedSemantics(shown),
          excludeSemantics: true,
          child: Container(
            height: IdSize.inputHeight,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.surfaceSoft,
              borderRadius: BorderRadius.circular(IdRadius.md),
            ),
            child: Row(
              children: [
                Expanded(child: Text(shown, style: t.bodyLg)),
                Icon(LucideIcons.lock, size: IdSize.iconMd, color: c.textMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            context.l10n.editProfileLockedHelp,
            style: t.caption.copyWith(color: c.textMuted),
          ),
        ),
        IdButton.text(
          label: context.l10n.editProfileContactSupport,
          onPressed: () => context.push(Routes.help),
        ),
      ],
    );
  }
}
