import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import 'new_order_models.dart';
import 'new_order_repository.dart';

/// Opens a dialog to create a new customer (`POST /v1/admin/customers`) with `+91` mobile validation.
Future<UserDto?> showAddCustomerDialog(
  BuildContext context, {
  String initialPhoneSeed = '',
}) {
  return showDialog<UserDto?>(
    context: context,
    builder: (_) => _AddCustomerDialog(initialPhoneSeed: initialPhoneSeed),
  );
}

/// Opens a dialog to add a saved address for [customerId] (`POST /v1/admin/customers/{id}/addresses`).
Future<AddressDto?> showAddAddressDialog(
  BuildContext context, {
  required String customerId,
  required bool makePrimary,
}) {
  return showDialog<AddressDto?>(
    context: context,
    builder: (_) =>
        _AddAddressDialog(customerId: customerId, makePrimary: makePrimary),
  );
}

class _DialogErrorBox extends StatelessWidget {
  const _DialogErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(IdSpace.s3),
        decoration: BoxDecoration(
          color: c.dangerSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: IdSize.iconMd, color: c.danger),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Text(
                message,
                style: context.text.caption.copyWith(
                  color: c.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCustomerDialog extends ConsumerStatefulWidget {
  const _AddCustomerDialog({required this.initialPhoneSeed});

  final String initialPhoneSeed;

  @override
  ConsumerState<_AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends ConsumerState<_AddCustomerDialog> {
  late final TextEditingController _phoneController;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final digitsOnly = widget.initialPhoneSeed.replaceAll(RegExp(r'\D'), '');
    final seed = digitsOnly.length >= 6 ? widget.initialPhoneSeed.trim() : '';
    _phoneController = TextEditingController(text: seed);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit(String normalizedPhone) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(newOrderRepositoryProvider)
          .createCustomer(
            normalizedPhone: normalizedPhone,
            name: _nameController.text,
            email: _emailController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final rawPhone = _phoneController.text;
    final normalizedPhone = IndianPhone.normalize(rawPhone);
    final phoneError = rawPhone.trim().isNotEmpty && normalizedPhone == null
        ? l10n.newCustomerPhoneInvalid
        : null;
    final nameValid = isValidCustomerName(_nameController.text);
    final emailValid = isValidOptionalEmail(_emailController.text);

    return AlertDialog(
      title: Text(l10n.newCustomerDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.newCustomerPhoneLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('new-customer-phone-input'),
              controller: _phoneController,
              enabled: !_submitting,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                prefixText: '+91 ',
                hintText: l10n.newCustomerPhoneHint,
                errorText: phoneError,
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.newCustomerNameLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('new-customer-name-input'),
              controller: _nameController,
              enabled: !_submitting,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(hintText: l10n.newCustomerNameHint),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.newCustomerEmailLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('new-customer-email-input'),
              controller: _emailController,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(hintText: l10n.newCustomerEmailHint),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBox(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('new-customer-save-button'),
          onPressed:
              _submitting ||
                  normalizedPhone == null ||
                  !nameValid ||
                  !emailValid
              ? null
              : () => unawaited(_submit(normalizedPhone)),
          child: Text(l10n.newCustomerSaveButton),
        ),
      ],
    );
  }
}

class _AddAddressDialog extends ConsumerStatefulWidget {
  const _AddAddressDialog({
    required this.customerId,
    required this.makePrimary,
  });

  final String customerId;
  final bool makePrimary;

  @override
  ConsumerState<_AddAddressDialog> createState() => _AddAddressDialogState();
}

class _AddAddressDialogState extends ConsumerState<_AddAddressDialog> {
  String _label = 'Home';
  final TextEditingController _houseController = TextEditingController();
  final TextEditingController _buildingController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _landmarkController = TextEditingController();
  final TextEditingController _cityController = TextEditingController(
    text: 'Hyderabad',
  );
  final TextEditingController _stateController = TextEditingController(
    text: 'Telangana',
  );
  final TextEditingController _pincodeController = TextEditingController();
  final TextEditingController _coordsController = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _houseController.dispose();
    _buildingController.dispose();
    _streetController.dispose();
    _areaController.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _coordsController.dispose();
    super.dispose();
  }

  String? _optionalText(TextEditingController controller) {
    final trimmed = controller.text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _submit({double? lat, double? lng}) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(newOrderRepositoryProvider)
          .createAddress(
            customerId: widget.customerId,
            body: CreateAddressDto(
              label: _label,
              houseNo: _houseController.text.trim(),
              building: _optionalText(_buildingController),
              street: _streetController.text.trim(),
              area: _optionalText(_areaController),
              landmark: _optionalText(_landmarkController),
              city: _cityController.text.trim(),
              state: _stateController.text.trim(),
              pincode: _pincodeController.text.trim(),
              latitude: lat,
              longitude: lng,
              isPrimary: widget.makePrimary,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final houseOk = _houseController.text.trim().isNotEmpty;
    final streetOk = _streetController.text.trim().isNotEmpty;
    final cityOk = _cityController.text.trim().isNotEmpty;
    final stateOk = _stateController.text.trim().isNotEmpty;
    final pinOk = isValidPincode(_pincodeController.text);
    final coords = parseOptionalCoords(_coordsController.text);

    final pinError = _pincodeController.text.trim().isNotEmpty && !pinOk
        ? l10n.newAddressPincodeInvalid
        : null;
    final coordsError =
        _coordsController.text.trim().isNotEmpty && !coords.valid
        ? l10n.newAddressCoordsInvalid
        : null;

    final valid =
        houseOk && streetOk && cityOk && stateOk && pinOk && coords.valid;

    final labelChoices = <({String key, String text})>[
      (key: 'Home', text: l10n.newAddressLabelHome),
      (key: 'Work', text: l10n.newAddressLabelWork),
      (key: 'Other', text: l10n.newAddressLabelOther),
    ];

    Widget field({
      required String keyName,
      required String label,
      required TextEditingController controller,
      TextInputType? keyboardType,
      String? hint,
      String? errorText,
      int? maxLength,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: t.labelSm.copyWith(color: c.text)),
          const SizedBox(height: IdSpace.s1),
          TextField(
            key: ValueKey<String>(keyName),
            controller: controller,
            enabled: !_submitting,
            keyboardType: keyboardType,
            maxLength: maxLength,
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(hintText: hint, errorText: errorText),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text(l10n.newAddressDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.newAddressLabelHeading,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s1,
              children: [
                for (final choice in labelChoices)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: IdSize.touchTarget,
                    ),
                    child: ChoiceChip(
                      label: Text(choice.text),
                      selected: _label == choice.key,
                      onSelected: _submitting
                          ? null
                          : (_) => setState(() => _label = choice.key),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-house-input',
              label: l10n.newAddressHouseLabel,
              controller: _houseController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-building-input',
              label: l10n.newAddressBuildingLabel,
              controller: _buildingController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-street-input',
              label: l10n.newAddressStreetLabel,
              controller: _streetController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-area-input',
              label: l10n.newAddressAreaLabel,
              controller: _areaController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-landmark-input',
              label: l10n.newAddressLandmarkLabel,
              controller: _landmarkController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-city-input',
              label: l10n.newAddressCityLabel,
              controller: _cityController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-state-input',
              label: l10n.newAddressStateLabel,
              controller: _stateController,
            ),
            const SizedBox(height: IdSpace.s3),
            field(
              keyName: 'new-address-pincode-input',
              label: l10n.newAddressPincodeLabel,
              controller: _pincodeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              errorText: pinError,
            ),
            const SizedBox(height: IdSpace.s2),
            field(
              keyName: 'new-address-coords-input',
              label: l10n.newAddressCoordsLabel,
              controller: _coordsController,
              hint: l10n.newAddressCoordsHint,
              errorText: coordsError,
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBox(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('new-address-save-button'),
          onPressed: _submitting || !valid
              ? null
              : () => unawaited(_submit(lat: coords.lat, lng: coords.lng)),
          child: Text(l10n.newAddressSaveButton),
        ),
      ],
    );
  }
}
