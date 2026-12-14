import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import 'settings_models.dart';
import 'settings_repository.dart';

/// "Check an address" tool (`POST /v1/admin/settings/check-address`) testing coordinates and/or a 6-digit PIN code
/// against the currently saved service area settings.
class CheckAddressCard extends ConsumerStatefulWidget {
  const CheckAddressCard({super.key, required this.settings});

  final BusinessSettingsDto settings;

  @override
  ConsumerState<CheckAddressCard> createState() => _CheckAddressCardState();
}

class _CheckAddressCardState extends ConsumerState<CheckAddressCard> {
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();

  Map<String, String> _errors = const <String, String>{};
  CheckAddressDto? _asked;
  CheckAddressResultDto? _result;
  String? _apiError;
  bool _checking = false;

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _clearFeedback() {
    if (_errors.isEmpty && _result == null && _apiError == null) return;
    setState(() {
      _errors = const <String, String>{};
      _result = null;
      _apiError = null;
    });
  }

  void _onLatChanged(String raw) {
    final pair = trySplitCoordinatePair(raw);
    if (pair != null) {
      _latController.value = TextEditingValue(
        text: pair.latitude,
        selection: TextSelection.collapsed(offset: pair.latitude.length),
      );
      _lngController.value = TextEditingValue(
        text: pair.longitude,
        selection: TextSelection.collapsed(offset: pair.longitude.length),
      );
    }
    _clearFeedback();
  }

  Future<void> _submit() async {
    if (_checking) return;
    final l10n = context.l10n;
    final validation = validateCheckAddressInput(
      latitude: _latController.text,
      longitude: _lngController.text,
      pincode: _pinController.text,
      l10n: l10n,
    );
    if (validation.body == null) {
      setState(() {
        _errors = validation.errors;
        _result = null;
        _apiError = null;
      });
      return;
    }

    final body = validation.body!;
    setState(() {
      _checking = true;
      _errors = const <String, String>{};
      _result = null;
      _apiError = null;
      _asked = body;
    });

    try {
      final res = await ref.read(settingsRepositoryProvider).checkAddress(body);
      if (!mounted) return;
      setState(() {
        _result = res;
        _checking = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _apiError = ApiFailure.from(error).userMessage(context.l10n);
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final verdict = (_result != null && _asked != null)
        ? describeAddressCheckResult(
            result: _result!,
            asked: _asked!,
            settings: widget.settings,
            l10n: l10n,
          )
        : null;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsCheckAddressTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.settingsCheckAddressDesc,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s4),
          TextField(
            key: const ValueKey<String>('check-address-latitude'),
            controller: _latController,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            onChanged: _onLatChanged,
            decoration: InputDecoration(
              labelText: l10n.settingsCheckLatLabel,
              hintText: l10n.settingsHubLatHint,
              helperText: l10n.settingsCheckLatHelper,
              helperMaxLines: 2,
              errorText: _errors['latitude'],
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          TextField(
            key: const ValueKey<String>('check-address-longitude'),
            controller: _lngController,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            onChanged: (_) => _clearFeedback(),
            decoration: InputDecoration(
              labelText: l10n.settingsCheckLngLabel,
              hintText: l10n.settingsHubLngHint,
              errorText: _errors['longitude'],
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          TextField(
            key: const ValueKey<String>('check-address-pincode'),
            controller: _pinController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: (_) => _clearFeedback(),
            decoration: InputDecoration(
              labelText: l10n.settingsCheckPinLabel,
              hintText: '500034',
              errorText: _errors['pincode'],
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          Text(
            describeSavedServiceArea(widget.settings, l10n),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: IdSpace.s3,
              runSpacing: IdSpace.s2,
              children: [
                FilledButton.icon(
                  key: const ValueKey<String>('check-address-submit'),
                  onPressed: _checking ? null : () => unawaited(_submit()),
                  icon: _checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search, size: 18),
                  label: Text(l10n.settingsCheckButton),
                ),
              ],
            ),
          ),
          if (_errors['form'] != null) ...[
            const SizedBox(height: IdSpace.s3),
            Text(_errors['form']!, style: t.caption.copyWith(color: c.danger)),
          ],
          if (_apiError != null) ...[
            const SizedBox(height: IdSpace.s3),
            Text(_apiError!, style: t.caption.copyWith(color: c.danger)),
          ],
          if (verdict != null) ...[
            const SizedBox(height: IdSpace.s3),
            _VerdictBanner(verdict: verdict),
          ],
        ],
      ),
    );
  }
}

class _VerdictBanner extends StatelessWidget {
  const _VerdictBanner({required this.verdict});

  final AddressCheckVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    final (Color bg, Color fg, IconData icon) = switch (verdict.tone) {
      AddressCheckVerdictTone.ok => (
        c.successSoft,
        c.success,
        Icons.check_circle_outline,
      ),
      AddressCheckVerdictTone.bad => (
        c.warningSoft,
        c.warning,
        Icons.warning_amber_outlined,
      ),
      AddressCheckVerdictTone.note => (
        c.surfaceSoft,
        c.text,
        Icons.info_outline,
      ),
    };

    return Container(
      key: const ValueKey<String>('check-address-result'),
      width: double.infinity,
      padding: const EdgeInsets.all(IdSpace.s3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IdRadius.md),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: IdSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  verdict.title,
                  style: t.label.copyWith(color: fg),
                ),
                const SizedBox(height: IdSpace.s1),
                Text(verdict.detail, style: t.caption.copyWith(color: c.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
