import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/address_card.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_sheet.dart';
import '../../design/widgets/id_text_field.dart';
import '../../design/widgets/review_row.dart';
import '../../l10n/l10n.dart';
import '../area_interest/area_interest.dart';
import '../auth/name_screen.dart' show nameStepDoneProvider;
import '../auth/session.dart';
import 'address_args.dart';
import 'addresses_controller.dart';
import 'place.dart';

// The values saved on the address; the chips show them in the app's language.
const _labels = ['Home', 'Work', 'Other']; // l10n-ignore: stored label values
const _other = 'Other'; // l10n-ignore: stored label value

String _labelText(BuildContext context, String label) => switch (label) {
  'Home' => context.l10n.addressFormHome, // l10n-ignore: stored label value
  'Work' => context.l10n.addressFormWork, // l10n-ignore: stored label value
  _ => context.l10n.addressFormOther,
};

/// Details for one address: flat/house, building, landmark, a label and whether it's the default.
/// Used for new addresses (after the pin) and for editing saved ones.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, required this.args});

  final FormArgs args;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  late AddressDraft _draft = widget.args.draft;
  late final _houseNo = TextEditingController(text: _draft.houseNo);
  late final _building = TextEditingController(text: _draft.building);
  late final _landmark = TextEditingController(text: _draft.landmark);
  late final _street = TextEditingController(text: _draft.street ?? '');
  late final _city = TextEditingController(text: _draft.city ?? '');
  late final _state = TextEditingController(text: _draft.state ?? '');
  late final _pincode = TextEditingController(text: _draft.pincode ?? '');
  late final _otherLabel = TextEditingController(
    text: _labels.contains(_draft.label) ? '' : _draft.label,
  );
  late String _choice = _labels.contains(_draft.label) ? _draft.label : _other;
  late bool _primary = _draft.isPrimary;
  final _errors = <String, String>{};
  var _saving = false;

  bool get _editing => widget.args.existingId != null;

  /// The geocoder couldn't read these; ask the customer for them.
  bool get _needsStreet => (_draft.street ?? '').trim().length < 2;
  bool get _needsCity => (_draft.city ?? '').trim().length < 2;
  bool get _needsState => (_draft.state ?? '').trim().length < 2;
  bool get _needsPincode =>
      !RegExp(r'^[1-9]\d{5}$').hasMatch(_draft.pincode ?? '');
  bool get _needsAnything =>
      _needsStreet || _needsCity || _needsState || _needsPincode;

  @override
  void dispose() {
    for (final c in [
      _houseNo,
      _building,
      _landmark,
      _street,
      _city,
      _state,
      _pincode,
      _otherLabel,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _changeLocation() async {
    if (!_editing) {
      context.pop();
      return;
    }
    final lat = _draft.latitude;
    final lng = _draft.longitude;
    final place = await context.push<Place>(
      Routes.addressPin,
      extra: PinArgs(
        initial: lat == null || lng == null
            ? null
            : Place(
                latitude: lat,
                longitude: lng,
                street: _draft.street,
                area: _draft.area,
                city: _draft.city,
                state: _draft.state,
                pincode: _draft.pincode,
              ),
        mode: PinMode.changeLocation,
      ),
    );
    if (place == null || !mounted) return;
    setState(() {
      _draft = _draft.movedTo(place);
      _street.text = _draft.street ?? '';
      _city.text = _draft.city ?? '';
      _state.text = _draft.state ?? '';
      _pincode.text = _draft.pincode ?? '';
    });
  }

  String get _label => _choice == _other ? _otherLabel.text.trim() : _choice;

  bool _validate() {
    _errors.clear();
    if (_houseNo.text.trim().isEmpty) {
      _errors['house'] = context.l10n.addressFormHouseError;
    }
    if (_needsStreet && _street.text.trim().length < 2) {
      _errors['street'] = context.l10n.addressFormStreetError;
    }
    if (_needsCity && _city.text.trim().length < 2) {
      _errors['city'] = context.l10n.addressFormCityError;
    }
    if (_needsState && _state.text.trim().length < 2) {
      _errors['state'] = context.l10n.addressFormStateError;
    }
    if (_needsPincode &&
        !RegExp(r'^[1-9]\d{5}$').hasMatch(_pincode.text.trim())) {
      _errors['pincode'] = context.l10n.addressFormPincodeError;
    }
    if (_choice == _other && _label.isEmpty) {
      _errors['label'] = context.l10n.addressFormLabelError;
    }
    setState(() {});
    return _errors.isEmpty;
  }

  Future<void> _save() async {
    if (!_validate()) return;
    final street = _needsStreet
        ? _street.text.trim()
        : (_draft.street ?? '').trim();
    final city = _needsCity ? _city.text.trim() : (_draft.city ?? '').trim();
    final state = _needsState
        ? _state.text.trim()
        : (_draft.state ?? '').trim();
    final pincode = _needsPincode
        ? _pincode.text.trim()
        : (_draft.pincode ?? '').trim();
    String? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    setState(() => _saving = true);
    // Kept for after the save: with first-run setup the router can leave this screen before the request below is answered.
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final notifier = ref.read(addressesProvider.notifier);
      // Wait for the list: the first address is always the default.
      final firstAddress = (await ref.read(addressesProvider.future)).isEmpty;
      final AddressDto saved;
      if (_editing) {
        saved = await notifier.edit(
          widget.args.existingId!,
          UpdateAddressDto(
            label: _label,
            houseNo: _houseNo.text.trim(),
            building: optional(_building),
            street: street,
            area: _draft.area,
            landmark: optional(_landmark),
            city: city,
            state: state,
            pincode: pincode,
            latitude: _draft.latitude,
            longitude: _draft.longitude,
            isPrimary: _primary,
          ),
        );
      } else {
        saved = await notifier.add(
          CreateAddressDto(
            label: _label,
            houseNo: _houseNo.text.trim(),
            building: optional(_building),
            street: street,
            area: _draft.area,
            landmark: optional(_landmark),
            city: city,
            state: state,
            pincode: pincode,
            latitude: _draft.latitude,
            longitude: _draft.longitude,
            isPrimary: _primary || firstAddress,
          ),
        );
        ref.read(selectedAddressIdProvider.notifier).select(saved.id);
        if (widget.args.tellMe && !saved.serviceable) {
          // The customer asked to be told when we reach this address; the consent was on the map screen and above Save.
          final place = saved.area ?? saved.city;
          final tellMe = container.read(tellMeProvider(saved.id).notifier);
          final asked = await tellMe.send();
          final problem = container.read(tellMeProvider(saved.id)).problem;
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  asked
                      ? l10n.addressFormSavedTellMe(place)
                      : l10n.addressFormSavedTellMeFailed(
                          tellMeProblemText(problem ?? TellMeProblem.failed),
                        ),
                ),
              ),
            );
        }
      }
      if (!mounted) return;
      // First-run setup finishes by itself: with an address saved the router moves on to Home.
      if (!widget.args.onboarding) {
        context.go(widget.args.returnTo ?? Routes.home);
      }
    } catch (e) {
      if (!mounted) return;
      final failure = ApiFailure.from(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure.isConnectivity
                ? context.l10n.accountOffline
                : failure.kind == ApiFailureKind.rejected
                ? context.l10n.addressFormSaveRejected
                : context.l10n.addressFormSomethingWrong,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final c = context.colors;
    final t = context.text;
    final confirmed = await showIdSheet<bool>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(sheet.l10n.addressFormDeleteTitle, style: t.headline),
          const SizedBox(height: IdSpace.s2),
          Text(
            sheet.l10n.addressFormDeleteBody,
            style: t.bodyLg.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s5),
          IdButton.danger(
            label: sheet.l10n.addressFormDelete,
            expand: true,
            onPressed: () => Navigator.pop(sheet, true),
          ),
          const SizedBox(height: IdSpace.s2),
          IdButton.outline(
            label: sheet.l10n.addressFormKeep,
            expand: true,
            onPressed: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(addressesProvider.notifier)
          .remove(widget.args.existingId!);
      if (mounted) context.go(widget.args.returnTo ?? Routes.addresses);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.addressFormDeleteFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final noAddressesYet =
        (ref.watch(addressesProvider).value ?? const <AddressDto>[]).isEmpty;
    final lockedPrimary =
        (noAddressesYet && !_editing) || (_editing && _draft.isPrimary);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: appBarFill(c.bg),
        leading: BackButton(onPressed: context.pop),
        title: Text(
          _editing
              ? context.l10n.addressFormEditTitle
              : context.l10n.addressFormDetailsTitle,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s5,
                IdSpace.s5,
                IdSpace.s5,
                IdSpace.s6,
              ),
              children: [
                // Pin and details are one step in first-run setup: say so, as the map did.
                if (widget.args.onboarding && ref.watch(nameStepDoneProvider)) ...[
                  Text(
                    context.l10n.mapPinStepOnboarding,
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: IdSpace.s3),
                ],
                _Summary(draft: _draft, onChange: _changeLocation),
                if (widget.args.tellMe && !_editing) ...[
                  const SizedBox(height: IdSpace.s4),
                  _TellMeNote(
                    place:
                        _draft.area ??
                        _draft.city ??
                        context.l10n.addressFormThisArea,
                  ),
                ],
                const SizedBox(height: IdSpace.s5),
                IdTextField(
                  label: context.l10n.addressFormHouseNo,
                  controller: _houseNo,
                  error: _errors['house'],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => _errors.remove('house')),
                ),
                const SizedBox(height: IdSpace.s5),
                IdTextField(
                  label: context.l10n.addressFormBuilding,
                  controller: _building,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: IdSpace.s5),
                IdTextField(
                  label: context.l10n.addressFormLandmark,
                  controller: _landmark,
                  help: context.l10n.addressFormLandmarkHelp,
                  textInputAction: TextInputAction.next,
                ),
                if (_needsAnything) ...[
                  const SizedBox(height: IdSpace.s6),
                  Text(
                    context.l10n.addressFormIncomplete,
                    style: t.body.copyWith(color: c.textMuted),
                  ),
                  if (_needsStreet) ...[
                    const SizedBox(height: IdSpace.s4),
                    IdTextField(
                      label: context.l10n.addressFormStreet,
                      controller: _street,
                      error: _errors['street'],
                      textInputAction: TextInputAction.next,
                    ),
                  ],
                  if (_needsCity) ...[
                    const SizedBox(height: IdSpace.s4),
                    IdTextField(
                      label: context.l10n.addressFormCity,
                      controller: _city,
                      error: _errors['city'],
                      textInputAction: TextInputAction.next,
                    ),
                  ],
                  if (_needsState) ...[
                    const SizedBox(height: IdSpace.s4),
                    IdTextField(
                      label: context.l10n.addressFormState,
                      controller: _state,
                      error: _errors['state'],
                      textInputAction: TextInputAction.next,
                    ),
                  ],
                  if (_needsPincode) ...[
                    const SizedBox(height: IdSpace.s4),
                    IdTextField(
                      label: context.l10n.addressFormPincode,
                      controller: _pincode,
                      error: _errors['pincode'],
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: IdSpace.s6),
                Semantics(
                  header: true,
                  child: Text(context.l10n.addressFormSaveAs, style: t.labelSm),
                ),
                const SizedBox(height: IdSpace.s3),
                Wrap(
                  spacing: IdSpace.s2,
                  runSpacing: IdSpace.s2,
                  children: [
                    for (final label in _labels)
                      _LabelChip(
                        label: _labelText(context, label),
                        icon: addressIcon(label),
                        selected: _choice == label,
                        onTap: () => setState(() {
                          _choice = label;
                          _errors.remove('label');
                        }),
                      ),
                  ],
                ),
                if (_choice == _other) ...[
                  const SizedBox(height: IdSpace.s4),
                  IdTextField(
                    label: context.l10n.addressFormNameThis,
                    controller: _otherLabel,
                    error: _errors['label'],
                    hint: context.l10n.addressFormNameHint,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [LengthLimitingTextInputFormatter(30)],
                  ),
                ],
                // A first address is the default anyway: no switch to explain.
                if (!(noAddressesYet && !_editing)) ...[
                  const SizedBox(height: IdSpace.s6),
                  MergeSemantics(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.addressFormDefault,
                            style: t.bodyLg,
                          ),
                        ),
                        Switch(
                          value: _primary || lockedPrimary,
                          onChanged: lockedPrimary
                              ? null
                              : (v) => setState(() => _primary = v),
                        ),
                      ],
                    ),
                  ),
                  if (lockedPrimary) ...[
                    const SizedBox(height: IdSpace.s2),
                    Text(
                      context.l10n.addressFormDefaultLocked,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ],
                if (_editing) ...[
                  const SizedBox(height: IdSpace.s6),
                  IdButton.danger(
                    label: context.l10n.addressFormDelete,
                    icon: LucideIcons.trash,
                    expand: true,
                    onPressed: _saving ? null : _delete,
                  ),
                ],
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  IdSpace.s5,
                  IdSpace.s3,
                  IdSpace.s5,
                  IdSpace.s4,
                ),
                child: IdButton(
                  label: _editing
                      ? context.l10n.editProfileSaveChanges
                      : context.l10n.addressFormSaveAddress,
                  expand: true,
                  loading: _saving,
                  onPressed: _save,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.draft, required this.onChange});

  final AddressDraft draft;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final title = draft.title.isEmpty
        ? context.l10n.addressFormPickupLocation
        : draft.title;
    return ReviewRow(
      label: context.l10n.addressFormPickupLocation,
      value: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.title),
          if (draft.subtitle.isNotEmpty)
            Text(draft.subtitle, style: t.body.copyWith(color: c.textMuted)),
        ],
      ),
      action: IdButton.text(
        label: context.l10n.addressFormChange,
        onPressed: onChange,
      ),
    );
  }
}

/// Above the fields when the customer chose "Tell me when you're here": what saving this address will also do.
class _TellMeNote extends ConsumerWidget {
  const _TellMeNote({required this.place});
  final String place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final session = ref.watch(sessionProvider).value;
    final phone = session is SignedIn && session.profile.phone != null
        ? IndianPhone.display(session.profile.phone!)
        : null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(IdRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.bellRing,
            size: IdSize.iconMd,
            color: c.onPrimarySoft,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.addressFormNotHereYet(
                place,
                tellMeConsent(place: place, phone: phone),
              ),
              style: context.text.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? c.primary : c.borderStrong,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: IdSize.touchTarget - 8,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: IdSize.iconSm,
                      color: selected ? c.onPrimarySoft : c.text,
                    ),
                    const SizedBox(width: IdSpace.s1),
                  ],
                  Text(
                    label,
                    style: context.text.labelSm.copyWith(
                      color: selected ? c.onPrimarySoft : c.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
