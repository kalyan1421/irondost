import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../photos/admin_image_uploader.dart';
import 'campaign_phone_preview.dart';
import 'campaigns_models.dart';
import 'campaigns_providers.dart';
import 'campaigns_repository.dart';

/// Campaigns screen (`/more/campaigns`): compose push with live phone preview, debounced audience count,
/// test send, strong confirm showing audience count, send/schedule, history list, and cancel scheduled.
class CampaignsScreen extends ConsumerStatefulWidget {
  const CampaignsScreen({super.key});

  @override
  ConsumerState<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends ConsumerState<CampaignsScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final TextEditingController _customLinkController = TextEditingController();
  final TextEditingController _pincodesController = TextEditingController();
  final TextEditingController _inactiveDaysController = TextEditingController(
    text: '30',
  );
  late final TextEditingController _scheduleController;
  final TextEditingController _testPhoneController = TextEditingController();

  String _imageUrl = '';
  CampaignLinkPreset _linkPreset = CampaignLinkPreset.catalogue;
  CampaignAudience _audience = CampaignAudience.all;
  bool _sendLater = false;
  bool _submitted = false;
  bool _isUploadingImage = false;
  bool _isSendingTest = false;
  bool _isSendingCampaign = false;
  bool _maybeSent = false;
  String? _tooEarlyError;

  Timer? _audienceDebounce;
  int _audienceRequestSeq = 0;
  AudienceCountDto? _audienceCount;
  bool _isCountingAudience = false;
  bool _audienceCountFailed = false;

  String? _lastAttemptSignature;
  String? _lastAttemptRequestId;
  final Set<String> _cancellingIds = <String>{};

  @override
  void initState() {
    super.initState();
    final nowUtc = ref.read(istClockProvider)();
    _scheduleController = TextEditingController(
      text: formatUtcAsIstInput(nowUtc.add(const Duration(hours: 1))),
    );
    unawaited(_fetchAudienceCountNow());
  }

  @override
  void dispose() {
    _audienceDebounce?.cancel();
    _titleController.dispose();
    _bodyController.dispose();
    _customLinkController.dispose();
    _pincodesController.dispose();
    _inactiveDaysController.dispose();
    _scheduleController.dispose();
    _testPhoneController.dispose();
    super.dispose();
  }

  CampaignAudienceDto? _currentAudienceSpec() {
    switch (_audience) {
      case CampaignAudience.area:
        final pins = parseCampaignPincodes(_pincodesController.text);
        if (pins == null) return null;
        return CampaignAudienceDto(audience: _audience, pincodes: pins);
      case CampaignAudience.inactive:
        final days = parseWholeNumber(_inactiveDaysController.text);
        if (days == null || days < 1) return null;
        return CampaignAudienceDto(audience: _audience, inactiveDays: days);
      case CampaignAudience.all:
      case CampaignAudience.neverOrdered:
      case CampaignAudience.$unknown:
        return CampaignAudienceDto(audience: _audience);
    }
  }

  void _scheduleAudienceCount() {
    _audienceDebounce?.cancel();
    final spec = _currentAudienceSpec();
    if (spec == null) {
      _audienceRequestSeq++;
      setState(() {
        _audienceCount = null;
        _isCountingAudience = false;
        _audienceCountFailed = false;
      });
      return;
    }
    setState(() {
      _isCountingAudience = true;
      _audienceCountFailed = false;
    });
    final delay = ref.read(campaignAudienceDebounceProvider);
    _audienceDebounce = Timer(delay, () {
      if (!mounted) return;
      unawaited(_fetchAudienceCountNow());
    });
  }

  Future<void> _fetchAudienceCountNow() async {
    final spec = _currentAudienceSpec();
    if (spec == null) {
      if (mounted) {
        setState(() {
          _audienceCount = null;
          _isCountingAudience = false;
          _audienceCountFailed = false;
        });
      }
      return;
    }

    final seq = ++_audienceRequestSeq;
    if (mounted) {
      setState(() {
        _isCountingAudience = true;
        _audienceCountFailed = false;
      });
    }

    try {
      final result = await ref
          .read(campaignsRepositoryProvider)
          .countAudience(spec);
      if (!mounted || seq != _audienceRequestSeq) return;
      setState(() {
        _audienceCount = result;
        _isCountingAudience = false;
        _audienceCountFailed = false;
      });
    } on Object {
      if (!mounted || seq != _audienceRequestSeq) return;
      setState(() {
        _isCountingAudience = false;
        _audienceCountFailed = true;
      });
    }
  }

  String? get _resolvedLink {
    if (_linkPreset == CampaignLinkPreset.custom) {
      final trimmed = _customLinkController.text.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return _linkPreset.fixedLink;
  }

  String? _titleError(AppLocalizations l10n) {
    final trimmed = _titleController.text.trim();
    if (trimmed.isEmpty) return l10n.campaignTitleRequiredError;
    if (trimmed.length > campaignTitleMax) {
      return l10n.campaignTitleTooLongError;
    }
    return null;
  }

  String? _bodyError(AppLocalizations l10n) {
    final trimmed = _bodyController.text.trim();
    if (trimmed.isEmpty) return l10n.campaignBodyRequiredError;
    if (trimmed.length > campaignBodyMax) {
      return l10n.campaignBodyTooLongError;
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

  String? _linkError(AppLocalizations l10n) {
    if (_linkPreset != CampaignLinkPreset.custom) return null;
    final link = _customLinkController.text.trim();
    if (!isValidCampaignLink(link)) {
      return l10n.campaignCustomLinkError;
    }
    return null;
  }

  String? _pincodesError(AppLocalizations l10n) {
    if (_audience != CampaignAudience.area) return null;
    if (parseCampaignPincodes(_pincodesController.text) == null) {
      return l10n.campaignPincodesError;
    }
    return null;
  }

  String? _inactiveDaysError(AppLocalizations l10n) {
    if (_audience != CampaignAudience.inactive) return null;
    final days = parseWholeNumber(_inactiveDaysController.text);
    if (days == null || days < 1) {
      return l10n.campaignInactiveDaysError;
    }
    return null;
  }

  String? _scheduleError(AppLocalizations l10n) {
    if (!_sendLater) return null;
    if (parseIstDateTimeToUtc(_scheduleController.text) == null) {
      return l10n.campaignScheduleInvalidError;
    }
    return _tooEarlyError;
  }

  bool _isFormValid(AppLocalizations l10n) {
    return !_isUploadingImage &&
        _titleError(l10n) == null &&
        _bodyError(l10n) == null &&
        _imageError(l10n) == null &&
        _linkError(l10n) == null &&
        _pincodesError(l10n) == null &&
        _inactiveDaysError(l10n) == null &&
        (!_sendLater ||
            parseIstDateTimeToUtc(_scheduleController.text) != null);
  }

  bool _isScheduledTooEarly(DateTime? scheduledUtc) {
    if (scheduledUtc == null) return false;
    final nowUtc = ref.read(istClockProvider)();
    return scheduledUtc.isBefore(nowUtc.add(const Duration(minutes: 1)));
  }

  String _requestIdFor(String signature) {
    if (_lastAttemptSignature != signature || _lastAttemptRequestId == null) {
      _lastAttemptSignature = signature;
      _lastAttemptRequestId = generateUuidV4();
    }
    return _lastAttemptRequestId!;
  }

  Future<void> _pickScheduleDateTime() async {
    final nowUtc = ref.read(istClockProvider)();
    final picked = await pickIstDateTimeInput(
      context: context,
      nowUtc: nowUtc,
      currentInput: _scheduleController.text,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _scheduleController.text = picked;
      _tooEarlyError = null;
    });
  }

  Future<void> _handleSendTest() async {
    final l10n = context.l10n;
    final phone = _testPhoneController.text.trim();
    if (!_isFormValid(l10n) || phone.length < 10 || _isSendingTest) {
      setState(() => _submitted = true);
      return;
    }

    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    final image = _imageUrl.trim().isEmpty ? null : _imageUrl.trim();
    final pins = _audience == CampaignAudience.area
        ? (parseCampaignPincodes(_pincodesController.text) ?? const <String>[])
        : null;
    final days = _audience == CampaignAudience.inactive
        ? (parseWholeNumber(_inactiveDaysController.text) ?? 30)
        : null;

    setState(() => _isSendingTest = true);
    try {
      final result = await ref
          .read(campaignsRepositoryProvider)
          .sendTest(
            TestCampaignDto(
              audience: _audience,
              title: title,
              body: body,
              phone: phone,
              pincodes: pins,
              inactiveDays: days,
              imageUrl: image,
              link: _resolvedLink,
            ),
          );
      if (!mounted) return;
      final currentL10n = context.l10n;
      final snack = result.delivered
          ? currentL10n.campaignTestDeliveredSnack
          : (result.devices.toInt() == 0
                ? currentL10n.campaignTestNoDevicesSnack
                : currentL10n.campaignTestRefusedSnack);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(snack)));
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _isSendingTest = false);
      }
    }
  }

  Future<void> _handleSubmit() async {
    final l10n = context.l10n;
    setState(() {
      _submitted = true;
      _tooEarlyError = null;
    });

    if (!_isFormValid(l10n)) return;

    final scheduledUtc = _sendLater
        ? parseIstDateTimeToUtc(_scheduleController.text)
        : null;
    if (_sendLater && _isScheduledTooEarly(scheduledUtc)) {
      setState(() => _tooEarlyError = l10n.campaignScheduleTooEarlyError);
      return;
    }

    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    final audienceText = campaignAudienceLabel(_audience, l10n);
    final reach = _audienceCount?.reachable.toInt();
    final totalCustomers = _audienceCount?.customers.toInt();

    final confirmTitle = _sendLater
        ? l10n.campaignConfirmScheduleTitle
        : l10n.campaignConfirmSendNowTitle;
    final confirmBody = _sendLater
        ? (reach != null
              ? l10n.campaignConfirmScheduleBodyWithReach(
                  title,
                  audienceText,
                  '$reach',
                  formatIstDateTime(scheduledUtc!),
                )
              : l10n.campaignConfirmScheduleBodyNoReach(
                  title,
                  audienceText,
                  formatIstDateTime(scheduledUtc!),
                ))
        : (reach != null
              ? l10n.campaignConfirmSendBodyWithReach(
                  title,
                  audienceText,
                  '$reach',
                  '${totalCustomers ?? reach}',
                )
              : l10n.campaignConfirmSendBodyNoReach(title, audienceText));
    final confirmActionLabel = _sendLater
        ? l10n.campaignConfirmScheduleButton
        : (reach != null
              ? l10n.campaignConfirmSendButtonWithCount('$reach')
              : l10n.campaignConfirmSendButtonPlain);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(confirmTitle),
        content: Text(confirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('campaign-confirm-send-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmActionLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    if (_sendLater && _isScheduledTooEarly(scheduledUtc)) {
      setState(
        () => _tooEarlyError = context.l10n.campaignScheduleTooEarlyError,
      );
      return;
    }

    final image = _imageUrl.trim().isEmpty ? null : _imageUrl.trim();
    final pins = _audience == CampaignAudience.area
        ? (parseCampaignPincodes(_pincodesController.text) ?? const <String>[])
        : null;
    final days = _audience == CampaignAudience.inactive
        ? (parseWholeNumber(_inactiveDaysController.text) ?? 30)
        : null;
    final link = _resolvedLink;

    final signature =
        '$title\n$body\n${image ?? ''}\n${link ?? ''}\n${_audience.toJson()}\n${pins?.join(',') ?? ''}\n${days ?? ''}\n${scheduledUtc?.toUtc().toIso8601String() ?? ''}';
    final clientRequestId = _requestIdFor(signature);

    setState(() => _isSendingCampaign = true);
    try {
      final created = await ref
          .read(campaignsRepositoryProvider)
          .createCampaign(
            CreateCampaignDto(
              audience: _audience,
              title: title,
              body: body,
              pincodes: pins,
              inactiveDays: days,
              imageUrl: image,
              link: link,
              scheduledAt: scheduledUtc?.toUtc(),
              clientRequestId: clientRequestId,
            ),
          );
      if (!mounted) return;
      await ref.read(campaignsHistoryProvider.notifier).refresh();
      if (!mounted) return;
      final currentL10n = context.l10n;
      setState(() {
        _titleController.clear();
        _bodyController.clear();
        _imageUrl = '';
        _submitted = false;
        _maybeSent = false;
        _tooEarlyError = null;
        _lastAttemptSignature = null;
        _lastAttemptRequestId = null;
        _isSendingCampaign = false;
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              created.status == CampaignStatus.scheduled
                  ? currentL10n.campaignScheduledSnack
                  : currentL10n.campaignSentNowSnack,
            ),
          ),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final failure = ApiFailure.from(error);
      final currentL10n = context.l10n;
      if (failure.code == 'SCHEDULE_IN_PAST') {
        setState(() {
          _isSendingCampaign = false;
          _tooEarlyError = currentL10n.campaignScheduleTooEarlyError;
        });
        return;
      }
      if (failure.isConnectivity ||
          failure.statusCode == 502 ||
          failure.statusCode == 504) {
        setState(() {
          _isSendingCampaign = false;
          _maybeSent = true;
        });
        unawaited(ref.read(campaignsHistoryProvider.notifier).refresh());
        return;
      }
      setState(() => _isSendingCampaign = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(failure.userMessage(currentL10n))),
        );
    }
  }

  Future<void> _cancelScheduledCampaign(CampaignDto campaign) async {
    if (_cancellingIds.contains(campaign.id)) return;
    final l10n = context.l10n;
    final c = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.campaignCancelDialogTitle),
        content: Text(l10n.campaignCancelDialogBody(campaign.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.campaignCancelKeepButton),
          ),
          FilledButton(
            key: const ValueKey<String>('campaign-cancel-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: c.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.campaignCancelConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancellingIds.add(campaign.id));
    try {
      await ref.read(campaignsRepositoryProvider).cancelCampaign(campaign.id);
      if (!mounted) return;
      await ref.read(campaignsHistoryProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.campaignCancelledSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _cancellingIds.remove(campaign.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncHistory = ref.watch(campaignsHistoryProvider);
    final valid = _isFormValid(l10n);
    final spec = _currentAudienceSpec();
    const audiences = <CampaignAudience>[
      CampaignAudience.all,
      CampaignAudience.area,
      CampaignAudience.inactive,
      CampaignAudience.neverOrdered,
    ];

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(l10n.moreCampaigns)),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait<void>(<Future<void>>[
            ref.read(campaignsHistoryProvider.notifier).refresh(),
            _fetchAudienceCountNow(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                    Text(l10n.campaignComposeHeading, style: t.titleLg),
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      l10n.campaignComposeSubtitle,
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: IdSpace.s4),
                    Text(l10n.campaignPreviewHeading, style: t.label),
                    const SizedBox(height: IdSpace.s2),
                    CampaignPhonePreview(
                      title: _titleController.text,
                      body: _bodyController.text,
                      imageUrl: _imageUrl,
                    ),
                    const SizedBox(height: IdSpace.s4),
                    TextField(
                      key: const ValueKey<String>('campaign-title-input'),
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.campaignTitleLabel,
                        hintText: l10n.campaignTitleHint,
                        helperText: l10n.campaignTitleCounter(
                          '${_titleController.text.trim().length}',
                        ),
                        errorText:
                            (_submitted || _titleController.text.isNotEmpty)
                            ? _titleError(l10n)
                            : null,
                      ),
                    ),
                    const SizedBox(height: IdSpace.s4),
                    TextField(
                      key: const ValueKey<String>('campaign-body-input'),
                      controller: _bodyController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.campaignBodyLabel,
                        hintText: l10n.campaignBodyHint,
                        helperText: l10n.campaignBodyCounter(
                          '${_bodyController.text.trim().length}',
                        ),
                        errorText:
                            (_submitted || _bodyController.text.isNotEmpty)
                            ? _bodyError(l10n)
                            : null,
                      ),
                    ),
                    const SizedBox(height: IdSpace.s4),
                    AdminImageUploadField(
                      keyPrefix: 'campaign-image',
                      purpose: AdminImagePurpose.promotion,
                      label: l10n.campaignImageLabel,
                      helperText: l10n.campaignImageHelper,
                      value: _imageUrl,
                      aspectRatio: 2,
                      errorText: (_submitted || _imageUrl.isNotEmpty)
                          ? _imageError(l10n)
                          : null,
                      onUploadingChanged: (uploading) =>
                          setState(() => _isUploadingImage = uploading),
                      onChanged: (url) => setState(() => _imageUrl = url),
                    ),
                    const SizedBox(height: IdSpace.s4),
                    Text(l10n.campaignLinkHeading, style: t.label),
                    const SizedBox(height: IdSpace.s2),
                    Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s2,
                      children: [
                        for (final preset in CampaignLinkPreset.values)
                          ChoiceChip(
                            key: ValueKey<String>(
                              'campaign-link-preset-${preset.name.toUpperCase()}',
                            ),
                            label: Text(preset.label(l10n)),
                            selected: _linkPreset == preset,
                            onSelected: (_) =>
                                setState(() => _linkPreset = preset),
                          ),
                      ],
                    ),
                    if (_linkPreset == CampaignLinkPreset.custom) ...[
                      const SizedBox(height: IdSpace.s3),
                      TextField(
                        key: const ValueKey<String>('campaign-link-input'),
                        controller: _customLinkController,
                        autocorrect: false,
                        keyboardType: TextInputType.url,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: l10n.campaignCustomLinkLabel,
                          hintText: l10n.campaignCustomLinkHint,
                          errorText:
                              (_submitted ||
                                  _customLinkController.text.isNotEmpty)
                              ? _linkError(l10n)
                              : null,
                        ),
                      ),
                    ],
                    const SizedBox(height: IdSpace.s4),
                    Text(l10n.campaignAudienceHeading, style: t.label),
                    const SizedBox(height: IdSpace.s2),
                    for (final aud in audiences) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: IdSpace.s2),
                        child: InkWell(
                          key: ValueKey<String>(
                            'campaign-audience-${aud.toJson()}',
                          ),
                          borderRadius: BorderRadius.circular(IdRadius.md),
                          onTap: () {
                            if (_audience == aud) return;
                            setState(() => _audience = aud);
                            _scheduleAudienceCount();
                          },
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: IdSize.touchTarget,
                            ),
                            padding: const EdgeInsets.all(IdSpace.s3),
                            decoration: BoxDecoration(
                              color: _audience == aud
                                  ? c.primarySoft
                                  : c.surfaceSoft,
                              borderRadius: BorderRadius.circular(IdRadius.md),
                              border: Border.all(
                                color: _audience == aud ? c.primary : c.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _audience == aud
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: IdSize.iconMd,
                                  color: _audience == aud
                                      ? c.primary
                                      : c.textMuted,
                                ),
                                const SizedBox(width: IdSpace.s3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        campaignAudienceLabel(aud, l10n),
                                        style: t.label,
                                      ),
                                      Text(
                                        campaignAudienceHint(aud, l10n),
                                        style: t.caption.copyWith(
                                          color: c.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (_audience == CampaignAudience.area) ...[
                      const SizedBox(height: IdSpace.s2),
                      TextField(
                        key: const ValueKey<String>('campaign-pincodes-input'),
                        controller: _pincodesController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) {
                          setState(() {});
                          _scheduleAudienceCount();
                        },
                        decoration: InputDecoration(
                          labelText: l10n.campaignPincodesLabel,
                          hintText: l10n.campaignPincodesHint,
                          errorText:
                              (_submitted ||
                                  _pincodesController.text.isNotEmpty)
                              ? _pincodesError(l10n)
                              : null,
                        ),
                      ),
                    ],
                    if (_audience == CampaignAudience.inactive) ...[
                      const SizedBox(height: IdSpace.s2),
                      TextField(
                        key: const ValueKey<String>(
                          'campaign-inactive-days-input',
                        ),
                        controller: _inactiveDaysController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) {
                          setState(() {});
                          _scheduleAudienceCount();
                        },
                        decoration: InputDecoration(
                          labelText: l10n.campaignInactiveDaysLabel,
                          errorText: _inactiveDaysError(l10n),
                        ),
                      ),
                    ],
                    const SizedBox(height: IdSpace.s3),
                    Container(
                      key: const ValueKey<String>('campaign-audience-count'),
                      padding: const EdgeInsets.all(IdSpace.s3),
                      decoration: BoxDecoration(
                        color: c.surfaceSoft,
                        borderRadius: BorderRadius.circular(IdRadius.md),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: IdSize.iconMd,
                            color: c.textMuted,
                          ),
                          const SizedBox(width: IdSpace.s2),
                          Expanded(
                            child: Text(
                              spec == null
                                  ? l10n.campaignAudienceIncomplete
                                  : (_audienceCountFailed
                                        ? l10n.campaignAudienceCountError
                                        : (_isCountingAudience ||
                                                  _audienceCount == null
                                              ? l10n.campaignAudienceCounting
                                              : (_audienceCount!.customers >
                                                        _audienceCount!
                                                            .reachable
                                                    ? '${l10n.campaignAudienceCountSummary('${_audienceCount!.reachable.toInt()}', '${_audienceCount!.customers.toInt()}')} ${l10n.campaignAudienceInboxRestNote}'
                                                    : l10n.campaignAudienceCountSummary(
                                                        '${_audienceCount!.reachable.toInt()}',
                                                        '${_audienceCount!.customers.toInt()}',
                                                      )))),
                              style: t.body.copyWith(
                                color: _audienceCountFailed ? c.danger : c.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: IdSpace.s4),
                    Text(l10n.campaignWhenHeading, style: t.label),
                    const SizedBox(height: IdSpace.s2),
                    Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s2,
                      children: [
                        ChoiceChip(
                          key: const ValueKey<String>('campaign-when-now'),
                          label: Text(l10n.campaignWhenNow),
                          selected: !_sendLater,
                          onSelected: (_) => setState(() {
                            _sendLater = false;
                            _tooEarlyError = null;
                          }),
                        ),
                        ChoiceChip(
                          key: const ValueKey<String>('campaign-when-later'),
                          label: Text(l10n.campaignWhenLater),
                          selected: _sendLater,
                          onSelected: (_) => setState(() => _sendLater = true),
                        ),
                      ],
                    ),
                    if (_sendLater) ...[
                      const SizedBox(height: IdSpace.s3),
                      TextField(
                        key: const ValueKey<String>('campaign-schedule-input'),
                        controller: _scheduleController,
                        keyboardType: TextInputType.datetime,
                        onChanged: (_) => setState(() => _tooEarlyError = null),
                        decoration: InputDecoration(
                          labelText: l10n.campaignScheduleLabel,
                          helperText: l10n.campaignScheduleHelper,
                          errorText: _scheduleError(l10n),
                          suffixIcon: IconButton(
                            key: const ValueKey<String>(
                              'campaign-schedule-picker',
                            ),
                            tooltip: l10n.promoPickDateTimeTooltip,
                            onPressed: () => unawaited(_pickScheduleDateTime()),
                            icon: const Icon(Icons.calendar_today_outlined),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: IdSpace.s4),
                    Container(
                      padding: const EdgeInsets.all(IdSpace.s3),
                      decoration: BoxDecoration(
                        border: Border.all(color: c.borderStrong),
                        borderRadius: BorderRadius.circular(IdRadius.lg),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.campaignTestHeading, style: t.label),
                          const SizedBox(height: IdSpace.s2),
                          TextField(
                            key: const ValueKey<String>(
                              'campaign-test-phone-input',
                            ),
                            controller: _testPhoneController,
                            keyboardType: TextInputType.phone,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: l10n.campaignTestPhoneLabel,
                              hintText: l10n.campaignTestPhoneHint,
                            ),
                          ),
                          const SizedBox(height: IdSpace.s2),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              key: const ValueKey<String>(
                                'campaign-test-send-button',
                              ),
                              onPressed:
                                  _isSendingTest ||
                                      !valid ||
                                      _testPhoneController.text.trim().length <
                                          10
                                  ? null
                                  : () => unawaited(_handleSendTest()),
                              icon: const Icon(
                                Icons.smartphone_outlined,
                                size: IdSize.iconSm,
                              ),
                              label: Text(l10n.campaignTestSendButton),
                            ),
                          ),
                          const SizedBox(height: IdSpace.s1),
                          Text(
                            l10n.campaignTestHelper,
                            style: t.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                    if (_maybeSent) ...[
                      const SizedBox(height: IdSpace.s4),
                      Container(
                        padding: const EdgeInsets.all(IdSpace.s3),
                        decoration: BoxDecoration(
                          color: c.warningSoft,
                          borderRadius: BorderRadius.circular(IdRadius.md),
                        ),
                        child: Text(
                          l10n.campaignMaybeSentWarning,
                          style: t.body.copyWith(color: c.warning),
                        ),
                      ),
                    ],
                    const SizedBox(height: IdSpace.s4),
                    FilledButton.icon(
                      key: const ValueKey<String>('campaign-submit-button'),
                      onPressed: _isSendingCampaign || _isUploadingImage
                          ? null
                          : () => unawaited(_handleSubmit()),
                      icon: const Icon(
                        Icons.send_outlined,
                        size: IdSize.iconSm,
                      ),
                      label: Text(
                        _sendLater
                            ? l10n.campaignSubmitScheduleButton
                            : l10n.campaignSubmitSendButton,
                      ),
                    ),
                    if (_submitted && !valid) ...[
                      const SizedBox(height: IdSpace.s2),
                      Text(
                        l10n.campaignFixFieldsHint,
                        style: t.caption.copyWith(color: c.danger),
                      ),
                    ],
                  ],
                ),
              ),
              SectionHeader(title: l10n.campaignHistoryHeading),
              switch (asyncHistory) {
                AsyncData<List<CampaignDto>>(:final value) =>
                  value.isEmpty
                      ? IdCard(
                          padding: const EdgeInsets.all(IdSpace.s4),
                          child: EmptyState(
                            icon: Icons.campaign_outlined,
                            title: l10n.campaignHistoryEmptyTitle,
                            body: l10n.campaignHistoryEmptyBody,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < value.length; i++) ...[
                              if (i > 0) const SizedBox(height: IdSpace.s2),
                              _CampaignHistoryCard(
                                campaign: value[i],
                                isCancelling: _cancellingIds.contains(
                                  value[i].id,
                                ),
                                onCancel: () => unawaited(
                                  _cancelScheduledCampaign(value[i]),
                                ),
                              ),
                            ],
                          ],
                        ),
                AsyncError<List<CampaignDto>>(:final error) => ErrorState(
                  body: ApiFailure.from(error).userMessage(l10n),
                  onRetry: () => unawaited(
                    ref.read(campaignsHistoryProvider.notifier).retry(),
                  ),
                ),
                _ => Padding(
                  padding: const EdgeInsets.all(IdSpace.s5),
                  child: Center(
                    child: Text(
                      l10n.commonLoading,
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                  ),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignHistoryCard extends StatelessWidget {
  const _CampaignHistoryCard({
    required this.campaign,
    required this.isCancelling,
    required this.onCancel,
  });

  final CampaignDto campaign;
  final bool isCancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final (statusLabel, statusTone) = switch (campaign.status) {
      CampaignStatus.scheduled => (
        l10n.campaignStatusScheduled,
        StatusTone.info,
      ),
      CampaignStatus.sending => (l10n.campaignStatusSending, StatusTone.accent),
      CampaignStatus.sent => (l10n.campaignStatusSent, StatusTone.success),
      CampaignStatus.failed => (l10n.campaignStatusFailed, StatusTone.danger),
      CampaignStatus.cancelled || CampaignStatus.$unknown => (
        l10n.campaignStatusCancelled,
        StatusTone.neutral,
      ),
    };

    final whenText = formatIstDateTime(campaign.sentAt ?? campaign.scheduledAt);
    final createdBy = campaign.createdByName?.trim();

    return IdCard(
      key: ValueKey<String>('campaign-history-${campaign.id}'),
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusChip(label: statusLabel, tone: statusTone),
                        Text(
                          campaignHistoryAudienceSummary(campaign, l10n),
                          style: t.labelSm.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: IdSpace.s2),
                    Text(campaign.title, style: t.title),
                    const SizedBox(height: 2),
                    Text(
                      campaign.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              if (campaign.status == CampaignStatus.scheduled)
                TextButton(
                  key: ValueKey<String>('campaign-cancel-${campaign.id}'),
                  onPressed: isCancelling ? null : onCancel,
                  style: TextButton.styleFrom(
                    foregroundColor: c.danger,
                    padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
                  ),
                  child: Text(l10n.campaignCancelButton),
                ),
            ],
          ),
          if (campaign.link != null && campaign.link!.trim().isNotEmpty) ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              l10n.bannerLinkLine(campaign.link!),
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
          if (campaign.error != null && campaign.error!.trim().isNotEmpty) ...[
            const SizedBox(height: IdSpace.s1),
            Text(campaign.error!, style: t.caption.copyWith(color: c.danger)),
          ],
          const SizedBox(height: IdSpace.s2),
          Text(
            createdBy != null && createdBy.isNotEmpty
                ? '$whenText · ${l10n.campaignCreatedByLine(createdBy)}'
                : whenText,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (campaign.status != CampaignStatus.scheduled) ...[
            const SizedBox(height: 2),
            Text(
              l10n.campaignDeliveryStatsLine(
                '${campaign.deliveredCount.toInt()}',
                '${campaign.recipientCount.toInt()}',
                '${campaign.noDeviceCount.toInt()}',
                '${campaign.failedCount.toInt()}',
              ),
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
