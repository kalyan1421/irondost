import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../auth/auth_repository.dart';
import 'check_address_card.dart';
import 'settings_models.dart';
import 'settings_providers.dart';

/// Business settings screen (`/more/settings`).
///
/// Only `SUPER_ADMIN` can edit; `ADMIN` views read-only values and can still test the service area
/// with [CheckAddressCard]. Excludes all partner and dispatch settings by spec.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _adjustmentExpiryCtrl = TextEditingController();
  final TextEditingController _issueResponseCtrl = TextEditingController();
  final TextEditingController _minOrderCtrl = TextEditingController();
  final TextEditingController _deliveryFeeCtrl = TextEditingController();
  final TextEditingController _freeDeliveryCtrl = TextEditingController();
  final TextEditingController _bookingCutoffCtrl = TextEditingController();
  final TextEditingController _maxAdvanceCtrl = TextEditingController();
  final TextEditingController _minTurnaroundCtrl = TextEditingController();
  final TextEditingController _pickupCapacityCtrl = TextEditingController();
  final TextEditingController _expressTurnaroundCtrl = TextEditingController();
  final TextEditingController _expressSurchargeCtrl = TextEditingController();
  final TextEditingController _expressMinFeeCtrl = TextEditingController();
  final TextEditingController _hubLatCtrl = TextEditingController();
  final TextEditingController _hubLngCtrl = TextEditingController();
  final TextEditingController _radiusKmCtrl = TextEditingController();
  final TextEditingController _pincodesCtrl = TextEditingController();
  final TextEditingController _supportPhoneCtrl = TextEditingController();
  final TextEditingController _supportEmailCtrl = TextEditingController();
  final TextEditingController _orderEmailRecipientsCtrl =
      TextEditingController();
  final TextEditingController _orderEmailSubjectCtrl = TextEditingController();

  bool _expressEnabled = false;
  bool _orderEmailEnabled = false;

  BusinessSettingsDto? _hydratedSettings;
  bool _dirty = false;
  bool _saving = false;
  Map<String, String> _errors = const <String, String>{};

  List<TextEditingController> get _allControllers => <TextEditingController>[
    _adjustmentExpiryCtrl,
    _issueResponseCtrl,
    _minOrderCtrl,
    _deliveryFeeCtrl,
    _freeDeliveryCtrl,
    _bookingCutoffCtrl,
    _maxAdvanceCtrl,
    _minTurnaroundCtrl,
    _pickupCapacityCtrl,
    _expressTurnaroundCtrl,
    _expressSurchargeCtrl,
    _expressMinFeeCtrl,
    _hubLatCtrl,
    _hubLngCtrl,
    _radiusKmCtrl,
    _pincodesCtrl,
    _supportPhoneCtrl,
    _supportEmailCtrl,
    _orderEmailRecipientsCtrl,
    _orderEmailSubjectCtrl,
  ];

  @override
  void dispose() {
    for (final ctrl in _allControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _hydrateFromDto(BusinessSettingsDto s, {bool force = false}) {
    if (!force && _hydratedSettings != null && _dirty) {
      return;
    }
    if (!force && identical(_hydratedSettings, s)) {
      return;
    }
    final d = SettingsDraft.fromDto(s);
    _adjustmentExpiryCtrl.text = d.adjustmentExpiryHours;
    _issueResponseCtrl.text = d.issueFirstResponseHours;
    _minOrderCtrl.text = d.minOrderPaise;
    _deliveryFeeCtrl.text = d.deliveryFeePaise;
    _freeDeliveryCtrl.text = d.freeDeliveryAbovePaise;
    _bookingCutoffCtrl.text = d.bookingCutoffMinutes;
    _maxAdvanceCtrl.text = d.maxAdvanceDays;
    _minTurnaroundCtrl.text = d.minTurnaroundHours;
    _pickupCapacityCtrl.text = d.pickupCapacityPerSlot;
    _expressEnabled = d.expressEnabled;
    _expressTurnaroundCtrl.text = d.expressTurnaroundHours;
    _expressSurchargeCtrl.text = d.expressSurchargePercent;
    _expressMinFeeCtrl.text = d.expressMinFeePaise;
    _hubLatCtrl.text = d.serviceCenterLatitude;
    _hubLngCtrl.text = d.serviceCenterLongitude;
    _radiusKmCtrl.text = d.serviceRadiusKm;
    _pincodesCtrl.text = d.servicePincodes;
    _supportPhoneCtrl.text = d.supportPhone;
    _supportEmailCtrl.text = d.supportEmail;
    _orderEmailEnabled = d.orderEmailEnabled;
    _orderEmailRecipientsCtrl.text = d.orderEmailRecipients;
    _orderEmailSubjectCtrl.text = d.orderEmailSubject;
    _hydratedSettings = s;
    _dirty = false;
    _errors = const <String, String>{};
  }

  SettingsDraft _currentDraft() {
    return SettingsDraft(
      adjustmentExpiryHours: _adjustmentExpiryCtrl.text,
      issueFirstResponseHours: _issueResponseCtrl.text,
      minOrderPaise: _minOrderCtrl.text,
      deliveryFeePaise: _deliveryFeeCtrl.text,
      freeDeliveryAbovePaise: _freeDeliveryCtrl.text,
      bookingCutoffMinutes: _bookingCutoffCtrl.text,
      maxAdvanceDays: _maxAdvanceCtrl.text,
      minTurnaroundHours: _minTurnaroundCtrl.text,
      pickupCapacityPerSlot: _pickupCapacityCtrl.text,
      expressEnabled: _expressEnabled,
      expressTurnaroundHours: _expressTurnaroundCtrl.text,
      expressSurchargePercent: _expressSurchargeCtrl.text,
      expressMinFeePaise: _expressMinFeeCtrl.text,
      serviceCenterLatitude: _hubLatCtrl.text,
      serviceCenterLongitude: _hubLngCtrl.text,
      serviceRadiusKm: _radiusKmCtrl.text,
      servicePincodes: _pincodesCtrl.text,
      supportPhone: _supportPhoneCtrl.text,
      supportEmail: _supportEmailCtrl.text,
      orderEmailEnabled: _orderEmailEnabled,
      orderEmailRecipients: _orderEmailRecipientsCtrl.text,
      orderEmailSubject: _orderEmailSubjectCtrl.text,
    );
  }

  void _markEdited([String? fieldKey]) {
    if (!_dirty || (fieldKey != null && _errors.containsKey(fieldKey))) {
      setState(() {
        _dirty = true;
        if (fieldKey != null && _errors.containsKey(fieldKey)) {
          _errors = Map<String, String>.of(_errors)..remove(fieldKey);
        }
      });
    }
  }

  Future<void> _refresh() async {
    try {
      await ref.read(settingsProvider.notifier).refresh();
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _discardChanges(BusinessSettingsDto saved) {
    setState(() {
      _hydrateFromDto(saved, force: true);
    });
  }

  Future<void> _onSavePressed(BusinessSettingsDto saved) async {
    if (_saving) return;
    final l10n = context.l10n;
    final draft = _currentDraft();
    final validationErrors = validateSettingsDraft(draft, l10n);
    if (validationErrors.isNotEmpty) {
      setState(() => _errors = validationErrors);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.campaignFixFieldsHint)));
      return;
    }

    final diff = buildSettingsDiff(draft: draft, saved: saved, l10n: l10n);
    if (diff.patch.isEmpty) {
      setState(() => _hydrateFromDto(saved, force: true));
      return;
    }

    final confirmed = await _showStrongConfirmDialog(diff.changes);
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(settingsProvider.notifier)
          .applyPatch(diff.patch);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _hydrateFromDto(updated, force: true);
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.settingsSavedSnack)));
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<bool?> _showStrongConfirmDialog(List<SettingChangeEntry> changes) {
    final l10n = context.l10n;
    var acknowledged = false;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final c = dialogContext.colors;
        final t = dialogContext.text;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              scrollable: true,
              title: Text(l10n.settingsConfirmTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.warningSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Text(
                      l10n.settingsConfirmWarning,
                      style: t.caption.copyWith(color: c.warning),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  for (final change in changes) ...[
                    Text(change.label, style: t.label),
                    const SizedBox(height: 2),
                    Text(
                      l10n.settingsConfirmChangeRow(
                        change.before,
                        change.after,
                      ),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: IdSpace.s2),
                  ],
                  const Divider(),
                  CheckboxListTile(
                    key: const ValueKey<String>('settings-confirm-ack'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: acknowledged,
                    onChanged: (next) =>
                        setDialogState(() => acknowledged = next ?? false),
                    title: Text(l10n.settingsConfirmAckLabel, style: t.caption),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  key: const ValueKey<String>('settings-confirm-save'),
                  onPressed: () {
                    if (!acknowledged) return;
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: Text(l10n.settingsConfirmApplyButton),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Save and Discard stay pinned above the tab bar once something has changed,
  /// so a change near the top of the long form can be saved without scrolling.
  Widget? _buildSaveBar(
    BuildContext context, {
    required bool canEdit,
    required BusinessSettingsDto? settings,
  }) {
    if (!canEdit || !_dirty || settings == null) return null;
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    return Material(
      color: c.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsUnsavedHint,
                style: t.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s2),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: IdSpace.s3,
                  runSpacing: IdSpace.s2,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton(
                      key: const ValueKey<String>('settings-discard-button'),
                      onPressed: _saving
                          ? null
                          : () => _discardChanges(settings),
                      child: Text(l10n.settingsDiscardChangesButton),
                    ),
                    FilledButton(
                      key: const ValueKey<String>('settings-save-button'),
                      onPressed: _saving
                          ? null
                          : () => unawaited(_onSavePressed(settings)),
                      child: Text(l10n.settingsSaveChangesButton),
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final user = ref.watch(currentAdminUserProvider);
    final canEdit = user?.role == Role.superAdmin;
    final settingsAsync = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(MoreSection.settings.label(l10n)),
        actions: [
          IconButton(
            key: const ValueKey<String>('settings-refresh-button'),
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: _saving ? null : () => unawaited(_refresh()),
          ),
        ],
      ),
      bottomNavigationBar: _buildSaveBar(
        context,
        canEdit: canEdit,
        settings: settingsAsync.asData?.value,
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          title: l10n.errorDefaultTitle,
          body: ApiFailure.from(error).userMessage(l10n),
          onRetry: () => ref.invalidate(settingsProvider),
        ),
        data: (settings) {
          _hydrateFromDto(settings);
          final inputsEnabled = canEdit && !_saving;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s4,
                IdSpace.s3,
                IdSpace.s4,
                IdSpace.s8,
              ),
              children: [
                Text(
                  l10n.settingsSubtitle,
                  style: t.body.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s1),
                Text(
                  l10n.settingsLastUpdatedLine(
                    formatIstDateTime(settings.updatedAt),
                  ),
                  style: t.caption.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s3),
                if (!canEdit) ...[
                  Container(
                    key: const ValueKey<String>('settings-readonly-banner'),
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.surfaceSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                      border: Border.all(color: c.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lock_outline, size: 18, color: c.textMuted),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Text(
                            l10n.settingsReadOnlyBanner,
                            style: t.caption.copyWith(color: c.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                ],
                _SettingsSectionCard(
                  title: l10n.settingsSectionApprovalsTitle,
                  description: l10n.settingsSectionApprovalsDesc,
                  children: [
                    _SettingTextField(
                      fieldKey: 'adjustmentExpiryHours',
                      controller: _adjustmentExpiryCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsAdjustmentExpiryLabel,
                      helper: l10n.settingsAdjustmentExpiryHelper,
                      error: _errors['adjustmentExpiryHours'],
                      suffixText: 'hours',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('adjustmentExpiryHours'),
                    ),
                    _SettingTextField(
                      fieldKey: 'issueFirstResponseHours',
                      controller: _issueResponseCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsIssueResponseLabel,
                      hint: l10n.settingsIssueResponseHint,
                      helper: l10n.settingsIssueResponseHelper,
                      error: _errors['issueFirstResponseHours'],
                      suffixText: 'hours',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('issueFirstResponseHours'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                _SettingsSectionCard(
                  title: l10n.settingsSectionPricingTitle,
                  description: l10n.settingsSectionPricingDesc,
                  children: [
                    _SettingTextField(
                      fieldKey: 'minOrderPaise',
                      controller: _minOrderCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsMinOrderLabel,
                      helper: l10n.settingsMinOrderHelper,
                      error: _errors['minOrderPaise'],
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('minOrderPaise'),
                    ),
                    _SettingTextField(
                      fieldKey: 'deliveryFeePaise',
                      controller: _deliveryFeeCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsDeliveryFeeLabel,
                      helper: l10n.settingsDeliveryFeeHelper,
                      error: _errors['deliveryFeePaise'],
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('deliveryFeePaise'),
                    ),
                    _SettingTextField(
                      fieldKey: 'freeDeliveryAbovePaise',
                      controller: _freeDeliveryCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsFreeDeliveryLabel,
                      hint: l10n.settingsFreeDeliveryHint,
                      helper: l10n.settingsFreeDeliveryHelper,
                      error: _errors['freeDeliveryAbovePaise'],
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('freeDeliveryAbovePaise'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                _SettingsSectionCard(
                  title: l10n.settingsSectionSchedulingTitle,
                  description: l10n.settingsSectionSchedulingDesc,
                  children: [
                    _SettingTextField(
                      fieldKey: 'bookingCutoffMinutes',
                      controller: _bookingCutoffCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsBookingCutoffLabel,
                      helper: l10n.settingsBookingCutoffHelper,
                      error: _errors['bookingCutoffMinutes'],
                      suffixText: 'min',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('bookingCutoffMinutes'),
                    ),
                    _SettingTextField(
                      fieldKey: 'maxAdvanceDays',
                      controller: _maxAdvanceCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsMaxAdvanceLabel,
                      helper: l10n.settingsMaxAdvanceHelper,
                      error: _errors['maxAdvanceDays'],
                      suffixText: 'days',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('maxAdvanceDays'),
                    ),
                    _SettingTextField(
                      fieldKey: 'minTurnaroundHours',
                      controller: _minTurnaroundCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsMinTurnaroundLabel,
                      helper: l10n.settingsMinTurnaroundHelper,
                      error: _errors['minTurnaroundHours'],
                      suffixText: 'hours',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('minTurnaroundHours'),
                    ),
                    _SettingTextField(
                      fieldKey: 'pickupCapacityPerSlot',
                      controller: _pickupCapacityCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsPickupCapacityLabel,
                      hint: l10n.settingsPickupCapacityHint,
                      helper: l10n.settingsPickupCapacityHelper,
                      error: _errors['pickupCapacityPerSlot'],
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('pickupCapacityPerSlot'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                _SettingsSectionCard(
                  title: l10n.settingsSectionExpressTitle,
                  description: l10n.settingsSectionExpressDesc,
                  children: [
                    _SwitchRow(
                      switchKey: 'settings-switch-expressEnabled',
                      title: l10n.settingsExpressEnabledTitle,
                      subtitle: l10n.settingsExpressEnabledSubtitle,
                      value: _expressEnabled,
                      onChanged: inputsEnabled
                          ? (next) {
                              setState(() {
                                _expressEnabled = next;
                                _dirty = true;
                              });
                            }
                          : null,
                    ),
                    _SettingTextField(
                      fieldKey: 'expressTurnaroundHours',
                      controller: _expressTurnaroundCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsExpressTurnaroundLabel,
                      helper: l10n.settingsExpressTurnaroundHelper,
                      error: _errors['expressTurnaroundHours'],
                      suffixText: 'hours',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('expressTurnaroundHours'),
                    ),
                    _SettingTextField(
                      fieldKey: 'expressSurchargePercent',
                      controller: _expressSurchargeCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsExpressSurchargeLabel,
                      helper: l10n.settingsExpressSurchargeHelper,
                      error: _errors['expressSurchargePercent'],
                      suffixText: '%',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _markEdited('expressSurchargePercent'),
                    ),
                    _SettingTextField(
                      fieldKey: 'expressMinFeePaise',
                      controller: _expressMinFeeCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsExpressMinFeeLabel,
                      helper: l10n.settingsExpressMinFeeHelper,
                      error: _errors['expressMinFeePaise'],
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('expressMinFeePaise'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                _SettingsSectionCard(
                  title: l10n.settingsSectionServiceAreaTitle,
                  description: l10n.settingsSectionServiceAreaDesc,
                  children: [
                    _SettingTextField(
                      fieldKey: 'serviceCenterLatitude',
                      controller: _hubLatCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsHubLatLabel,
                      hint: l10n.settingsHubLatHint,
                      helper: l10n.settingsHubLatHelper,
                      error: _errors['serviceCenterLatitude'],
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('serviceCenterLatitude'),
                    ),
                    _SettingTextField(
                      fieldKey: 'serviceCenterLongitude',
                      controller: _hubLngCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsHubLngLabel,
                      hint: l10n.settingsHubLngHint,
                      error: _errors['serviceCenterLongitude'],
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('serviceCenterLongitude'),
                    ),
                    _SettingTextField(
                      fieldKey: 'serviceRadiusKm',
                      controller: _radiusKmCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsRadiusKmLabel,
                      hint: l10n.settingsRadiusKmHint,
                      helper: l10n.settingsRadiusKmHelper,
                      error: _errors['serviceRadiusKm'],
                      suffixText: 'km',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => _markEdited('serviceRadiusKm'),
                    ),
                    _SettingTextField(
                      fieldKey: 'servicePincodes',
                      controller: _pincodesCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsServicePincodesLabel,
                      hint: l10n.settingsServicePincodesHint,
                      helper: l10n.settingsServicePincodesHelper,
                      error: _errors['servicePincodes'],
                      onChanged: (_) => _markEdited('servicePincodes'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                _SettingsSectionCard(
                  title: l10n.settingsSectionSupportTitle,
                  description: l10n.settingsSectionSupportDesc,
                  children: [
                    _SettingTextField(
                      fieldKey: 'supportPhone',
                      controller: _supportPhoneCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsSupportPhoneLabel,
                      hint: l10n.settingsSupportPhoneHint,
                      error: _errors['supportPhone'],
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => _markEdited('supportPhone'),
                    ),
                    _SettingTextField(
                      fieldKey: 'supportEmail',
                      controller: _supportEmailCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsSupportEmailLabel,
                      hint: l10n.settingsSupportEmailHint,
                      error: _errors['supportEmail'],
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => _markEdited('supportEmail'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                _SettingsSectionCard(
                  title: l10n.settingsSectionEmailsTitle,
                  description: l10n.settingsSectionEmailsDesc,
                  children: [
                    if (!settings.orderEmailConfigured)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(IdSpace.s3),
                        decoration: BoxDecoration(
                          color: c.warningSoft,
                          borderRadius: BorderRadius.circular(IdRadius.md),
                        ),
                        child: Text(
                          l10n.settingsEmailsUnconfiguredWarning,
                          style: t.caption.copyWith(color: c.warning),
                        ),
                      ),
                    _SwitchRow(
                      switchKey: 'settings-switch-orderEmailEnabled',
                      title: l10n.settingsOrderEmailEnabledTitle,
                      subtitle: l10n.settingsOrderEmailEnabledSubtitle,
                      value: _orderEmailEnabled,
                      onChanged: inputsEnabled
                          ? (next) {
                              setState(() {
                                _orderEmailEnabled = next;
                                _dirty = true;
                              });
                            }
                          : null,
                    ),
                    _SettingTextField(
                      fieldKey: 'orderEmailRecipients',
                      controller: _orderEmailRecipientsCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsOrderEmailRecipientsLabel,
                      hint: l10n.settingsOrderEmailRecipientsHint,
                      helper: l10n.settingsOrderEmailRecipientsHelper,
                      error: _errors['orderEmailRecipients'],
                      maxLines: 3,
                      keyboardType: TextInputType.multiline,
                      onChanged: (_) => _markEdited('orderEmailRecipients'),
                    ),
                    _SettingTextField(
                      fieldKey: 'orderEmailSubject',
                      controller: _orderEmailSubjectCtrl,
                      enabled: inputsEnabled,
                      label: l10n.settingsOrderEmailSubjectLabel,
                      helper: l10n.settingsOrderEmailSubjectHelper(
                        orderEmailSubjectTokens,
                      ),
                      error: _errors['orderEmailSubject'],
                      onChanged: (_) => _markEdited('orderEmailSubject'),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s5),
                CheckAddressCard(settings: settings),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({
    required this.title,
    required this.description,
    required this.children,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(description, style: t.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s4),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: IdSpace.s3),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _SettingTextField extends StatelessWidget {
  const _SettingTextField({
    required this.fieldKey,
    required this.controller,
    required this.enabled,
    required this.label,
    required this.onChanged,
    this.hint,
    this.helper,
    this.error,
    this.prefixText,
    this.suffixText,
    this.keyboardType,
    this.maxLines = 1,
  });

  final String fieldKey;
  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String? hint;
  final String? helper;
  final String? error;
  final String? prefixText;
  final String? suffixText;
  final TextInputType? keyboardType;
  final int maxLines;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: ValueKey<String>('settings-input-$fieldKey'),
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 3,
        errorText: error,
        errorMaxLines: 3,
        prefixText: prefixText,
        suffixText: suffixText,
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.switchKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String switchKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Container(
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
                Text(title, style: t.label),
                const SizedBox(height: 2),
                Text(subtitle, style: t.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: IdSpace.s2),
          Switch(
            key: ValueKey<String>(switchKey),
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
