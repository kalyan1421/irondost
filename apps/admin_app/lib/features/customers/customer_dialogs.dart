import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import '../new_order/new_order_models.dart';
import 'customers_repository.dart';

final RegExp _indianPincodePattern = RegExp(r'^[1-9]\d{5}$');

bool isValidIndianPincode(String raw) =>
    _indianPincodePattern.hasMatch(raw.trim());

/// Shared dialog to create a new customer (`POST /v1/admin/customers`) with `+91` mobile validation.
/// Reused across `NewOrderScreen` and `CustomersScreen`.
Future<UserDto?> showAddCustomerDialog(
  BuildContext context, {
  String initialPhoneSeed = '',
  String initialNameSeed = '',
}) {
  return showDialog<UserDto?>(
    context: context,
    builder: (_) => _AddCustomerDialog(
      initialPhoneSeed: initialPhoneSeed,
      initialNameSeed: initialNameSeed,
    ),
  );
}

/// Shared dialog to add a saved address for [customerId] (`POST /v1/admin/customers/{id}/addresses`).
/// Reused across `NewOrderScreen` and `CustomerDetailScreen`.
Future<AddressDto?> showAddAddressDialog(
  BuildContext context, {
  required String customerId,
  required bool makePrimary,
}) {
  return showDialog<AddressDto?>(
    context: context,
    builder: (_) => _CustomerAddressDialog(
      customerId: customerId,
      makePrimary: makePrimary,
    ),
  );
}

/// Dialog to edit an existing saved address (`PATCH /v1/admin/customers/{id}/addresses/{addressId}`).
Future<AddressDto?> showEditAddressDialog(
  BuildContext context, {
  required String customerId,
  required AddressDto existing,
}) {
  return showDialog<AddressDto?>(
    context: context,
    builder: (_) => _CustomerAddressDialog(
      customerId: customerId,
      makePrimary: existing.isPrimary,
      existing: existing,
    ),
  );
}

/// Dialog to edit a customer's profile (`PATCH /v1/admin/customers/{id}`), sending ONLY changed fields.
Future<UserDto?> showEditCustomerDialog(
  BuildContext context, {
  required CustomerDetailDto customer,
}) {
  return showDialog<UserDto?>(
    context: context,
    builder: (_) => _EditCustomerDialog(customer: customer),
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
  const _AddCustomerDialog({
    required this.initialPhoneSeed,
    required this.initialNameSeed,
  });

  final String initialPhoneSeed;
  final String initialNameSeed;

  @override
  ConsumerState<_AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends ConsumerState<_AddCustomerDialog> {
  late final TextEditingController _phoneController;
  late final TextEditingController _nameController;
  final TextEditingController _emailController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final digitsOnly = widget.initialPhoneSeed.replaceAll(RegExp(r'\D'), '');
    final phoneSeed = digitsOnly.length >= 6
        ? widget.initialPhoneSeed.trim()
        : '';
    final nameSeed = widget.initialNameSeed.trim().isNotEmpty
        ? widget.initialNameSeed.trim()
        : (digitsOnly.isEmpty ? widget.initialPhoneSeed.trim() : '');
    _phoneController = TextEditingController(text: phoneSeed);
    _nameController = TextEditingController(text: nameSeed);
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
          .read(customersRepositoryProvider)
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
    final emailError = _emailController.text.trim().isNotEmpty && !emailValid
        ? l10n.customerEditEmailInvalid
        : null;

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
              decoration: InputDecoration(
                hintText: l10n.newCustomerEmailHint,
                errorText: emailError,
              ),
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

class _EditCustomerDialog extends ConsumerStatefulWidget {
  const _EditCustomerDialog({required this.customer});

  final CustomerDetailDto customer;

  @override
  ConsumerState<_EditCustomerDialog> createState() =>
      _EditCustomerDialogState();
}

class _EditCustomerDialogState extends ConsumerState<_EditCustomerDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late bool _isActive;

  late final String _initialName;
  late final String? _initialNormalizedPhone;
  late final String _initialEmail;

  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _initialName = (c.name ?? '').trim();
    final existingPhone = c.phone?.trim();
    _initialNormalizedPhone =
        (existingPhone == null || existingPhone.isEmpty)
        ? null
        : (IndianPhone.normalize(existingPhone) ?? existingPhone);
    _initialEmail = (c.email ?? '').trim();

    final localPhoneSeed = _initialNormalizedPhone == null
        ? ''
        : (_initialNormalizedPhone.startsWith('+91')
              ? _initialNormalizedPhone.substring(3)
              : _initialNormalizedPhone);

    _nameController = TextEditingController(text: _initialName);
    _phoneController = TextEditingController(text: localPhoneSeed);
    _emailController = TextEditingController(text: _initialEmail);
    _isActive = c.isActive;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  UpdateCustomerDto _buildDiffDto({
    required String nextName,
    required String? nextNormalizedPhone,
    required String nextEmail,
  }) {
    final nameChanged = nextName != _initialName;
    final phoneChanged = nextNormalizedPhone != _initialNormalizedPhone;
    final emailChanged = nextEmail != _initialEmail;
    final activeChanged = _isActive != widget.customer.isActive;

    return UpdateCustomerDto(
      name: nameChanged ? nextName : null,
      phone: phoneChanged ? nextNormalizedPhone : null,
      email: emailChanged ? nextEmail : null,
      isActive: activeChanged ? _isActive : null,
    );
  }

  Future<void> _submit(UpdateCustomerDto diffBody) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(customersRepositoryProvider)
          .updateCustomer(id: widget.customer.id, body: diffBody);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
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

    final nextName = _nameController.text.trim();
    final nameChanged = nextName != _initialName;
    final nameValid = !nameChanged
        ? true
        : isValidCustomerName(_nameController.text);

    final rawPhone = _phoneController.text.trim();
    final String? nextNormalizedPhone;
    final bool phoneValid;
    if (rawPhone.isEmpty && _initialNormalizedPhone == null) {
      nextNormalizedPhone = null;
      phoneValid = true;
    } else {
      nextNormalizedPhone = IndianPhone.normalize(rawPhone);
      phoneValid = nextNormalizedPhone != null;
    }
    final phoneChanged =
        phoneValid && nextNormalizedPhone != _initialNormalizedPhone;

    final nextEmail = _emailController.text.trim();
    final emailValid = isValidOptionalEmail(nextEmail);
    final emailChanged = nextEmail != _initialEmail;

    final activeChanged = _isActive != widget.customer.isActive;
    final hasChanges =
        nameChanged || phoneChanged || emailChanged || activeChanged;
    final allValid = nameValid && phoneValid && emailValid;

    return AlertDialog(
      title: Text(l10n.customerEditDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.newCustomerNameLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('edit-customer-name-input'),
              controller: _nameController,
              enabled: !_submitting,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(hintText: l10n.newCustomerNameHint),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.newCustomerPhoneLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('edit-customer-phone-input'),
              controller: _phoneController,
              enabled: !_submitting,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                prefixText: '+91 ',
                hintText: l10n.newCustomerPhoneHint,
                errorText: !phoneValid ? l10n.newCustomerPhoneInvalid : null,
              ),
            ),
            if (phoneChanged && widget.customer.phoneVerified) ...[
              const SizedBox(height: IdSpace.s2),
              Text(
                l10n.customerEditPhoneChangedWarning,
                style: t.caption.copyWith(color: c.warning),
              ),
            ],
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.newCustomerEmailLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('edit-customer-email-input'),
              controller: _emailController,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.newCustomerEmailHint,
                errorText: !emailValid ? l10n.customerEditEmailInvalid : null,
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            SwitchListTile.adaptive(
              key: const ValueKey<String>('edit-customer-active-switch'),
              contentPadding: EdgeInsets.zero,
              value: _isActive,
              title: Text(l10n.customerEditActiveTitle, style: t.body),
              subtitle: Text(
                l10n.customerEditActiveSubtitle,
                style: t.caption.copyWith(color: c.textMuted),
              ),
              onChanged: _submitting
                  ? null
                  : (val) => setState(() {
                      _isActive = val;
                      _error = null;
                    }),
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
          key: const ValueKey<String>('edit-customer-save-button'),
          onPressed: _submitting || !hasChanges || !allValid
              ? null
              : () => unawaited(
                  _submit(
                    _buildDiffDto(
                      nextName: nextName,
                      nextNormalizedPhone: nextNormalizedPhone,
                      nextEmail: nextEmail,
                    ),
                  ),
                ),
          child: Text(l10n.customerEditSaveButton),
        ),
      ],
    );
  }
}

class _CustomerAddressDialog extends ConsumerStatefulWidget {
  const _CustomerAddressDialog({
    required this.customerId,
    required this.makePrimary,
    this.existing,
  });

  final String customerId;
  final bool makePrimary;
  final AddressDto? existing;

  @override
  ConsumerState<_CustomerAddressDialog> createState() =>
      _CustomerAddressDialogState();
}

class _CustomerAddressDialogState
    extends ConsumerState<_CustomerAddressDialog> {
  late String _label;
  late final TextEditingController _houseController;
  late final TextEditingController _buildingController;
  late final TextEditingController _streetController;
  late final TextEditingController _areaController;
  late final TextEditingController _landmarkController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _pincodeController;
  late final TextEditingController _coordsController;
  late bool _isPrimary;

  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _label = e?.label ?? 'Home';
    _houseController = TextEditingController(text: e?.houseNo ?? '');
    _buildingController = TextEditingController(text: e?.building ?? '');
    _streetController = TextEditingController(text: e?.street ?? '');
    _areaController = TextEditingController(text: e?.area ?? '');
    _landmarkController = TextEditingController(text: e?.landmark ?? '');
    _cityController = TextEditingController(text: e?.city ?? 'Hyderabad');
    _stateController = TextEditingController(text: e?.state ?? 'Telangana');
    _pincodeController = TextEditingController(text: e?.pincode ?? '');
    final coordsSeed = (e?.latitude != null && e?.longitude != null)
        ? '${e!.latitude}, ${e.longitude}'
        : '';
    _coordsController = TextEditingController(text: coordsSeed);
    _isPrimary = e?.isPrimary ?? widget.makePrimary;
  }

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

  String? _optionalForCreate(TextEditingController controller) {
    final trimmed = controller.text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _optionalForUpdate(
    TextEditingController controller,
    String? previous,
  ) {
    final trimmed = controller.text.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final hadPrevious = previous != null && previous.trim().isNotEmpty;
    return hadPrevious ? '' : null;
  }

  Future<void> _submit({double? lat, double? lng}) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final repo = ref.read(customersRepositoryProvider);
    final existing = widget.existing;
    try {
      final AddressDto saved;
      if (existing == null) {
        saved = await repo.createAddress(
          customerId: widget.customerId,
          body: CreateAddressDto(
            label: _label,
            houseNo: _houseController.text.trim(),
            building: _optionalForCreate(_buildingController),
            street: _streetController.text.trim(),
            area: _optionalForCreate(_areaController),
            landmark: _optionalForCreate(_landmarkController),
            city: _cityController.text.trim(),
            state: _stateController.text.trim(),
            pincode: _pincodeController.text.trim(),
            latitude: lat,
            longitude: lng,
            isPrimary: _isPrimary,
          ),
        );
      } else {
        saved = await repo.updateAddress(
          customerId: widget.customerId,
          addressId: existing.id,
          body: UpdateAddressDto(
            label: _label,
            houseNo: _houseController.text.trim(),
            building: _optionalForUpdate(_buildingController, existing.building),
            street: _streetController.text.trim(),
            area: _optionalForUpdate(_areaController, existing.area),
            landmark: _optionalForUpdate(_landmarkController, existing.landmark),
            city: _cityController.text.trim(),
            state: _stateController.text.trim(),
            pincode: _pincodeController.text.trim(),
            latitude: lat,
            longitude: lng,
            isPrimary: _isPrimary,
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(saved);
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
    final pinOk = isValidIndianPincode(_pincodeController.text);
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
      title: Text(
        widget.existing == null
            ? l10n.newAddressDialogTitle
            : l10n.customerEditAddressTitle,
      ),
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
            const SizedBox(height: IdSpace.s2),
            SwitchListTile.adaptive(
              key: const ValueKey<String>('new-address-primary-switch'),
              contentPadding: EdgeInsets.zero,
              value: _isPrimary,
              title: Text(l10n.customerAddressMakePrimaryLabel, style: t.body),
              onChanged: _submitting
                  ? null
                  : (val) => setState(() => _isPrimary = val),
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
