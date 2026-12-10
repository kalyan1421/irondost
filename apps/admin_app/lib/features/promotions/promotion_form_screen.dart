import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import 'promotions_models.dart';
import 'promotions_repository.dart';

/// Full-screen Add / Edit Promotion form (`/more/promotions`).
class PromotionFormScreen extends ConsumerStatefulWidget {
  const PromotionFormScreen({super.key, this.existing});

  final PromotionDto? existing;

  @override
  ConsumerState<PromotionFormScreen> createState() =>
      _PromotionFormScreenState();
}

class _PromotionFormScreenState extends ConsumerState<PromotionFormScreen> {
  late final TextEditingController _codeController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _valueController;
  late final TextEditingController _minOrderController;
  late final TextEditingController _maxDiscountController;
  late final TextEditingController _perCustomerController;
  late final TextEditingController _maxRedemptionsController;
  late final TextEditingController _validFromController;
  late final TextEditingController _validToController;

  late DiscountType _discountType;
  late String _imageUrl;
  late bool _isActive;

  bool _submitted = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final nowUtc = ref.read(istClockProvider)();
    final defaults = defaultPromotionIstWindow(nowUtc);

    _discountType = existing?.discountType == DiscountType.flat
        ? DiscountType.flat
        : DiscountType.percent;

    _codeController = TextEditingController(text: existing?.code ?? '');
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _valueController = TextEditingController(
      text: existing == null
          ? ''
          : (_discountType == DiscountType.flat
                ? formatPaiseForInput(existing.discountValue)
                : existing.discountValue.toInt().toString()),
    );
    _minOrderController = TextEditingController(
      text: existing != null && existing.minOrderPaise > 0
          ? formatPaiseForInput(existing.minOrderPaise)
          : '',
    );
    _maxDiscountController = TextEditingController(
      text:
          existing?.maxDiscountPaise != null && existing!.maxDiscountPaise! > 0
          ? formatPaiseForInput(existing.maxDiscountPaise!)
          : '',
    );
    _perCustomerController = TextEditingController(
      text: existing != null
          ? (existing.perCustomerLimit?.toInt().toString() ?? '')
          : '1',
    );
    _maxRedemptionsController = TextEditingController(
      text: existing?.maxRedemptions?.toInt().toString() ?? '',
    );
    _validFromController = TextEditingController(
      text: existing != null
          ? formatUtcAsIstInput(existing.validFrom)
          : defaults.validFromIst,
    );
    _validToController = TextEditingController(
      text: existing != null
          ? formatUtcAsIstInput(existing.validTo)
          : defaults.validToIst,
    );
    _imageUrl = existing?.imageUrl ?? '';
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _valueController.dispose();
    _minOrderController.dispose();
    _maxDiscountController.dispose();
    _perCustomerController.dispose();
    _maxRedemptionsController.dispose();
    _validFromController.dispose();
    _validToController.dispose();
    super.dispose();
  }

  String get _normalizedCode =>
      _codeController.text.toUpperCase().replaceAll(RegExp(r'\s+'), '');

  String? _codeError(AppLocalizations l10n) {
    if (!isValidPromotionCode(_normalizedCode)) {
      return l10n.promoErrorCode;
    }
    return null;
  }

  String? _titleError(AppLocalizations l10n) {
    final len = _titleController.text.trim().length;
    if (len < 3 || len > 80) {
      return l10n.promoErrorTitle;
    }
    return null;
  }

  String? _descriptionError(AppLocalizations l10n) {
    if (_descriptionController.text.trim().length > 500) {
      return l10n.promoErrorDescription;
    }
    return null;
  }

  String? _valueError(AppLocalizations l10n) {
    if (_discountType == DiscountType.percent) {
      final n = parseWholeNumber(_valueController.text);
      if (n == null || n < 1 || n > 100) {
        return l10n.promoErrorPercentValue;
      }
      return null;
    }
    final paise = parseRupeesToPaise(_valueController.text);
    if (paise == null || paise < 1) {
      return l10n.promoErrorFlatValue;
    }
    return null;
  }

  String? _minOrderError(AppLocalizations l10n) {
    final trimmed = _minOrderController.text.trim();
    if (trimmed.isEmpty) return null;
    final paise = parseRupeesToPaise(trimmed);
    if (paise == null || paise < 0) {
      return l10n.promoErrorMinOrder;
    }
    return null;
  }

  String? _maxDiscountError(AppLocalizations l10n) {
    if (_discountType != DiscountType.percent) return null;
    final trimmed = _maxDiscountController.text.trim();
    if (trimmed.isEmpty) return null;
    final paise = parseRupeesToPaise(trimmed);
    if (paise == null || paise < 1) {
      return l10n.promoErrorMaxDiscount;
    }
    return null;
  }

  String? _perCustomerError(AppLocalizations l10n) {
    final trimmed = _perCustomerController.text.trim();
    if (trimmed.isEmpty) return null;
    final n = parseWholeNumber(trimmed);
    if (n == null || n < 1) {
      return l10n.promoErrorPerCustomer;
    }
    return null;
  }

  String? _maxRedemptionsError(AppLocalizations l10n) {
    final trimmed = _maxRedemptionsController.text.trim();
    if (trimmed.isEmpty) return null;
    final n = parseWholeNumber(trimmed);
    if (n == null || n < 1) {
      return l10n.promoErrorMaxRedemptions;
    }
    return null;
  }

  String? _validFromError(AppLocalizations l10n) {
    if (parseIstDateTimeToUtc(_validFromController.text) == null) {
      return l10n.promoErrorValidFrom;
    }
    return null;
  }

  String? _validToError(AppLocalizations l10n) {
    final toUtc = parseIstDateTimeToUtc(_validToController.text);
    if (toUtc == null) {
      return l10n.promoErrorValidTo;
    }
    final fromUtc = parseIstDateTimeToUtc(_validFromController.text);
    if (fromUtc != null && !toUtc.isAfter(fromUtc)) {
      return l10n.promoErrorEndBeforeStart;
    }
    return null;
  }

  String? _imageError(AppLocalizations l10n) {
    final trimmed = _imageUrl.trim();
    if (trimmed.isNotEmpty && !isValidAdminImageUrl(trimmed)) {
      return l10n.storefrontImageInvalidUrlError;
    }
    return null;
  }

  Future<void> _pickDateTime(TextEditingController controller) async {
    final nowUtc = ref.read(istClockProvider)();
    final picked = await pickIstDateTimeInput(
      context: context,
      nowUtc: nowUtc,
      currentInput: controller.text,
    );
    if (picked == null || !mounted) return;
    setState(() => controller.text = picked);
  }

  Future<void> _handleSave() async {
    final l10n = context.l10n;
    setState(() => _submitted = true);

    if (_isUploadingImage ||
        _codeError(l10n) != null ||
        _titleError(l10n) != null ||
        _descriptionError(l10n) != null ||
        _valueError(l10n) != null ||
        _minOrderError(l10n) != null ||
        _maxDiscountError(l10n) != null ||
        _perCustomerError(l10n) != null ||
        _maxRedemptionsError(l10n) != null ||
        _validFromError(l10n) != null ||
        _validToError(l10n) != null ||
        _imageError(l10n) != null) {
      return;
    }

    final code = _normalizedCode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.promoConfirmSaveTitle),
        content: Text(l10n.promoConfirmSaveBody(code)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('promotions-confirm-action-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.promoConfirmActionButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final title = _titleController.text.trim();
    final descText = _descriptionController.text.trim();
    final description = descText.isEmpty ? null : descText;
    final discountValue = _discountType == DiscountType.percent
        ? parseWholeNumber(_valueController.text)!
        : parseRupeesToPaise(_valueController.text)!;
    final minOrderText = _minOrderController.text.trim();
    final minOrderPaise = minOrderText.isEmpty
        ? 0
        : parseRupeesToPaise(minOrderText)!;
    final maxDiscountText = _maxDiscountController.text.trim();
    final maxDiscountPaise =
        (_discountType == DiscountType.percent && maxDiscountText.isNotEmpty)
        ? parseRupeesToPaise(maxDiscountText)
        : null;
    final perCustomerText = _perCustomerController.text.trim();
    final perCustomerLimit = perCustomerText.isEmpty
        ? null
        : parseWholeNumber(perCustomerText);
    final maxRedemptionsText = _maxRedemptionsController.text.trim();
    final maxRedemptions = maxRedemptionsText.isEmpty
        ? null
        : parseWholeNumber(maxRedemptionsText);
    final validFromUtc = parseIstDateTimeToUtc(_validFromController.text)!;
    final validToUtc = parseIstDateTimeToUtc(_validToController.text)!;
    final image = _imageUrl.trim().isEmpty ? null : _imageUrl.trim();

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(promotionsRepositoryProvider);
      if (widget.existing == null) {
        await repo.createPromotion(
          CreatePromotionDto(
            code: code,
            title: title,
            description: description,
            discountType: _discountType,
            discountValue: discountValue,
            minOrderPaise: minOrderPaise,
            maxDiscountPaise: maxDiscountPaise,
            perCustomerLimit: perCustomerLimit,
            maxRedemptions: maxRedemptions,
            validFrom: validFromUtc.toUtc(),
            validTo: validToUtc.toUtc(),
            imageUrl: image,
            isActive: _isActive,
          ),
        );
      } else {
        await repo.updatePromotion(
          id: widget.existing!.id,
          code: code,
          title: title,
          description: description,
          discountType: _discountType,
          discountValue: discountValue,
          minOrderPaise: minOrderPaise,
          maxDiscountPaise: maxDiscountPaise,
          perCustomerLimit: perCustomerLimit,
          maxRedemptions: maxRedemptions,
          validFromUtc: validFromUtc,
          validToUtc: validToUtc,
          imageUrl: image,
          isActive: _isActive,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.text;
    final isEdit = widget.existing != null;
    final isPercent = _discountType == DiscountType.percent;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(isEdit ? l10n.promoEditTitle : l10n.promoNewTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s3,
          IdSpace.s4,
          IdSpace.s8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IdCard(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const ValueKey<String>('promo-code-input'),
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoCodeLabel,
                      hintText: l10n.promoCodeHint,
                      helperText: l10n.promoCodeHelper,
                      errorText: _submitted ? _codeError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-title-input'),
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoTitleLabel,
                      hintText: l10n.promoTitleHint,
                      errorText: _submitted ? _titleError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-description-input'),
                    controller: _descriptionController,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoDescriptionLabel,
                      hintText: l10n.promoDescriptionHint,
                      errorText: _submitted ? _descriptionError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  Text(l10n.promoTypeHeading, style: t.label),
                  const SizedBox(height: IdSpace.s2),
                  Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s2,
                    children: [
                      ChoiceChip(
                        key: const ValueKey<String>('promo-type-PERCENT'),
                        label: Text(l10n.promoTypePercentLabel),
                        selected: isPercent,
                        onSelected: (_) => setState(
                          () => _discountType = DiscountType.percent,
                        ),
                      ),
                      ChoiceChip(
                        key: const ValueKey<String>('promo-type-FLAT'),
                        label: Text(l10n.promoTypeFlatLabel),
                        selected: !isPercent,
                        onSelected: (_) =>
                            setState(() => _discountType = DiscountType.flat),
                      ),
                    ],
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-value-input'),
                    controller: _valueController,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: !isPercent,
                    ),
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: isPercent
                          ? l10n.promoValuePercentLabel
                          : l10n.promoValueFlatLabel,
                      hintText: isPercent
                          ? l10n.promoValuePercentHint
                          : l10n.promoValueFlatHint,
                      prefixText: isPercent ? null : '₹ ',
                      suffixText: isPercent ? '%' : null,
                      errorText: _submitted ? _valueError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-min-order-input'),
                    controller: _minOrderController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoMinOrderLabel,
                      hintText: l10n.promoMinOrderHint,
                      prefixText: '₹ ',
                      errorText: _submitted ? _minOrderError(l10n) : null,
                    ),
                  ),
                  if (isPercent) ...[
                    const SizedBox(height: IdSpace.s4),
                    TextField(
                      key: const ValueKey<String>('promo-max-discount-input'),
                      controller: _maxDiscountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) {
                        if (_submitted) setState(() {});
                      },
                      decoration: InputDecoration(
                        labelText: l10n.promoMaxDiscountLabel,
                        hintText: l10n.promoMaxDiscountHint,
                        prefixText: '₹ ',
                        errorText: _submitted ? _maxDiscountError(l10n) : null,
                      ),
                    ),
                  ],
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-per-customer-input'),
                    controller: _perCustomerController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoPerCustomerLabel,
                      hintText: l10n.promoPerCustomerHint,
                      errorText: _submitted ? _perCustomerError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-max-redemptions-input'),
                    controller: _maxRedemptionsController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoMaxRedemptionsLabel,
                      hintText: l10n.promoMaxRedemptionsHint,
                      errorText: _submitted ? _maxRedemptionsError(l10n) : null,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-valid-from-input'),
                    controller: _validFromController,
                    keyboardType: TextInputType.datetime,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoValidFromLabel,
                      errorText: _submitted ? _validFromError(l10n) : null,
                      suffixIcon: IconButton(
                        key: const ValueKey<String>('promo-valid-from-picker'),
                        tooltip: l10n.promoPickDateTimeTooltip,
                        onPressed: () =>
                            unawaited(_pickDateTime(_validFromController)),
                        icon: const Icon(Icons.calendar_today_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  TextField(
                    key: const ValueKey<String>('promo-valid-to-input'),
                    controller: _validToController,
                    keyboardType: TextInputType.datetime,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: l10n.promoValidToLabel,
                      errorText: _submitted ? _validToError(l10n) : null,
                      suffixIcon: IconButton(
                        key: const ValueKey<String>('promo-valid-to-picker'),
                        tooltip: l10n.promoPickDateTimeTooltip,
                        onPressed: () =>
                            unawaited(_pickDateTime(_validToController)),
                        icon: const Icon(Icons.calendar_today_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s4),
                  AdminImageUploadField(
                    keyPrefix: 'promo-image',
                    purpose: AdminImagePurpose.promotion,
                    label: l10n.promoImageLabel,
                    value: _imageUrl,
                    aspectRatio: 2,
                    errorText: _submitted ? _imageError(l10n) : null,
                    onUploadingChanged: (uploading) =>
                        setState(() => _isUploadingImage = uploading),
                    onChanged: (url) => setState(() => _imageUrl = url),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  SwitchListTile(
                    key: const ValueKey<String>('promo-active-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.promoActiveTitle),
                    subtitle: Text(l10n.promoActiveSubtitle),
                    value: _isActive,
                    onChanged: (next) => setState(() => _isActive = next),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s5),
            FilledButton(
              key: const ValueKey<String>('promo-save-button'),
              onPressed: _isSaving || _isUploadingImage
                  ? null
                  : () => unawaited(_handleSave()),
              child: Text(l10n.promoSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
