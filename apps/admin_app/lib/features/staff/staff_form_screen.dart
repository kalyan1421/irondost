import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'staff_providers.dart';
import 'staff_repository.dart';

/// Add / edit staff member form pushed from `StaffScreen`.
///
/// When [isSelf] is `true`, locks `role` and `isActive` so a super admin cannot demote or deactivate themselves.
class StaffFormScreen extends ConsumerStatefulWidget {
  const StaffFormScreen({
    super.key,
    required this.member,
    required this.isSelf,
  });

  /// `null` when adding a new staff member; existing [UserDto] when editing.
  final UserDto? member;
  final bool isSelf;

  @override
  ConsumerState<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends ConsumerState<StaffFormScreen> {
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _nameCtrl;
  late CreateStaffDtoRole _role;
  late bool _isActive;

  String? _phoneError;
  String? _nameError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    _phoneCtrl = TextEditingController();
    _nameCtrl = TextEditingController(text: m?.name ?? '');
    _role = m?.role == Role.superAdmin
        ? CreateStaffDtoRole.superAdmin
        : CreateStaffDtoRole.admin;
    _isActive = m?.isActive ?? true;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  bool get _isDeactivating =>
      !widget.isSelf && (widget.member?.isActive ?? false) && !_isActive;

  Map<String, Object?> _editPatch() {
    final m = widget.member;
    if (m == null) return const <String, Object?>{};
    return buildStaffUpdatePatch(
      member: m,
      name: _nameCtrl.text,
      role: _role,
      isActive: _isActive,
      isSelf: widget.isSelf,
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final l10n = context.l10n;
    final member = widget.member;

    String? normalizedPhone;
    String? nextPhoneError;
    if (member == null) {
      normalizedPhone = IndianPhone.normalize(_phoneCtrl.text);
      if (normalizedPhone == null) {
        nextPhoneError = l10n.staffMobileError;
      }
    }

    final trimmedName = _nameCtrl.text.trim();
    final nextNameError = trimmedName.length < 2 ? l10n.staffNameError : null;

    if (nextPhoneError != null || nextNameError != null) {
      setState(() {
        _phoneError = nextPhoneError;
        _nameError = nextNameError;
      });
      return;
    }

    final patch = member != null ? _editPatch() : const <String, Object?>{};
    if (member != null && patch.isEmpty) {
      Navigator.of(context).pop(false);
      return;
    }

    final roleLabel = _role == CreateStaffDtoRole.superAdmin
        ? l10n.roleSuperAdmin
        : l10n.roleAdmin;
    final who = (member?.name?.trim().isNotEmpty ?? false)
        ? member!.name!.trim()
        : trimmedName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          member == null
              ? l10n.staffConfirmAddTitle(trimmedName, roleLabel)
              : l10n.staffConfirmEditTitle(who),
        ),
        content: Text(
          member == null
              ? l10n.staffConfirmAddBody(IndianPhone.display(normalizedPhone!))
              : (_isDeactivating
                    ? l10n.staffDeactivateWarning(who)
                    : l10n.staffConfirmEditBody),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('staff-confirm-save'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              member == null
                  ? l10n.staffSaveAddButton
                  : (_isDeactivating
                        ? l10n.staffSaveDeactivateButton
                        : l10n.staffSaveChangesButton),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      final repo = ref.read(staffRepositoryProvider);
      if (member == null) {
        await repo.createStaff(
          phone: normalizedPhone!,
          name: trimmedName,
          role: _role,
        );
      } else {
        await repo.updateStaff(id: member.id, patch: patch);
      }
      await ref.read(staffListProvider.notifier).refresh();
      if (!mounted) return;
      final snack = member == null
          ? context.l10n.staffAddedSnack
          : context.l10n.staffUpdatedSnack;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(snack)));
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final member = widget.member;
    final displayName = (member?.name?.trim().isNotEmpty ?? false)
        ? member!.name!.trim()
        : l10n.staffUnnamed;
    final hasChanges = member == null || _editPatch().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          member == null ? l10n.staffNewTitle : l10n.staffEditTitle(displayName),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s3,
          IdSpace.s4,
          IdSpace.s8,
        ),
        children: [
          Text(
            member == null
                ? l10n.staffNewSubtitle
                : formatPhone(member.phone, l10n),
            style: t.body.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s4),
          IdCard(
            padding: const EdgeInsets.all(IdSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (member == null) ...[
                  TextField(
                    key: const ValueKey<String>('staff-phone-input'),
                    controller: _phoneCtrl,
                    enabled: !_submitting,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) {
                      if (_phoneError != null) {
                        setState(() => _phoneError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: l10n.staffMobileLabel,
                      hintText: l10n.staffMobileHint,
                      errorText: _phoneError,
                      errorMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                ],
                TextField(
                  key: const ValueKey<String>('staff-name-input'),
                  controller: _nameCtrl,
                  enabled: !_submitting,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    setState(() {
                      if (_nameError != null) _nameError = null;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: l10n.staffNameLabel,
                    hintText: l10n.staffNameHint,
                    errorText: _nameError,
                    errorMaxLines: 2,
                  ),
                ),
                const SizedBox(height: IdSpace.s3),
                Text(l10n.staffRoleHeading, style: t.label),
                const SizedBox(height: IdSpace.s2),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s2,
                    children: [
                      ChoiceChip(
                        key: const ValueKey<String>('staff-role-ADMIN'),
                        label: Text(l10n.roleAdmin),
                        selected: _role == CreateStaffDtoRole.admin,
                        onSelected: (widget.isSelf || _submitting)
                            ? null
                            : (_) => setState(
                                () => _role = CreateStaffDtoRole.admin,
                              ),
                      ),
                      ChoiceChip(
                        key: const ValueKey<String>('staff-role-SUPER_ADMIN'),
                        label: Text(l10n.roleSuperAdmin),
                        selected: _role == CreateStaffDtoRole.superAdmin,
                        onSelected: (widget.isSelf || _submitting)
                            ? null
                            : (_) => setState(
                                () => _role = CreateStaffDtoRole.superAdmin,
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
                Text(
                  l10n.staffSubtitle,
                  style: t.caption.copyWith(color: c.textMuted),
                ),
                if (member != null) ...[
                  const SizedBox(height: IdSpace.s4),
                  Container(
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.surfaceSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                      border: Border.all(color: c.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.staffActiveTitle, style: t.label),
                              const SizedBox(height: 2),
                              Text(
                                l10n.staffActiveSubtitle,
                                style: t.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Switch(
                          key: const ValueKey<String>('staff-active-switch'),
                          value: _isActive,
                          onChanged: (widget.isSelf || _submitting)
                              ? null
                              : (next) => setState(() => _isActive = next),
                        ),
                      ],
                    ),
                  ),
                ],
                if (widget.isSelf) ...[
                  const SizedBox(height: IdSpace.s3),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.surfaceSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, size: 18, color: c.textMuted),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Text(
                            l10n.staffSelfLockNotice,
                            style: t.caption.copyWith(color: c.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_isDeactivating) ...[
                  const SizedBox(height: IdSpace.s3),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.warningSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_outlined,
                          size: 18,
                          color: c.warning,
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Text(
                            l10n.staffDeactivateWarning(displayName),
                            style: t.caption.copyWith(color: c.warning),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: IdSpace.s4),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: IdSpace.s3,
                    runSpacing: IdSpace.s2,
                    alignment: WrapAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: Text(l10n.commonCancel),
                      ),
                      FilledButton(
                        key: const ValueKey<String>('staff-save-button'),
                        onPressed: (_submitting || !hasChanges)
                            ? null
                            : () => unawaited(_submit()),
                        child: Text(
                          member == null
                              ? l10n.staffSaveAddButton
                              : (_isDeactivating
                                    ? l10n.staffSaveDeactivateButton
                                    : l10n.staffSaveChangesButton),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
